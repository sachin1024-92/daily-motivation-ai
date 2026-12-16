import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/providers/locale_provider.dart';

/// The clock habits are dated against; overridable in tests.
final habitsClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

final habitsProvider = StateNotifierProvider<HabitsNotifier, List<Habit>>((ref) {
  return HabitsNotifier(clock: ref.watch(habitsClockProvider));
});

const _afterTheHour = Duration(seconds: 1);

/// Starts a new day for the habits when the date changes while the app is
/// running: at midnight, and when the app comes back to the foreground.
/// Without it, yesterday's ticks stay on screen until the app is restarted.
final habitsDaySyncProvider = Provider<void>((ref) {
  final notifier = ref.watch(habitsProvider.notifier);
  final clock = ref.watch(habitsClockProvider);
  Timer? atMidnight;
  void arm() {
    atMidnight?.cancel();
    final now = clock();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    // A second late rather than a moment early: a timer that fired just
    // before midnight would find the day unchanged.
    atMidnight = Timer(tomorrow.difference(now) + _afterTheHour, () {
      notifier.rollover();
      arm();
    });
  }

  // Timers may not fire in the background; catch up on return.
  final lifecycle = AppLifecycleListener(onResume: () {
    notifier.rollover();
    arm();
  });
  arm();
  ref.onDispose(() {
    atMidnight?.cancel();
    lifecycle.dispose();
  });
});

class HabitsNotifier extends StateNotifier<List<Habit>> {
  HabitsNotifier({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super([]) {
    ready = _loadHabits();
  }

  /// Where saved habits go when some or all of them cannot be read.
  static const _unreadableKey = 'habitsUnreadable';

  final DateTime Function() _clock;
  bool _loaded = false;

  /// Completes once the saved habits have been read. A change made before
  /// then waits for it, so the load cannot overwrite the change.
  late final Future<void> ready;

  Future<void> _loadHabits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final habitsJson = prefs.getString('habits');
      List<Habit>? saved;
      if (habitsJson != null) {
        // Saved data that cannot be read must not crash the app on every
        // launch, and one damaged habit must not cost the others.
        final decoded = decodeSavedHabits(habitsJson);
        final unreadable = decoded == null || decoded.unreadable > 0;
        if (unreadable) {
          // The next save writes only what could be read. What was there is
          // kept aside, so nothing the user entered is destroyed by it.
          await prefs.setString(_unreadableKey, habitsJson);
          debugPrint('Some saved habits could not be read; '
              'a copy is kept under "$_unreadableKey".');
        }
        if (decoded != null && (decoded.habits.isNotEmpty || !unreadable)) {
          final today = _clock();
          saved = [
            for (final habit in decoded.habits) rolloverHabit(habit, today),
          ];
        }
      }
      if (!mounted) return;
      if (saved != null) {
        state = saved;
      } else {
        // Starter habits, in the language the app opens in.
        final l10n = messagesFor(languageFor(languageSettingFrom(prefs)));
        state = [
          Habit(
              id: '1',
              title: l10n.defaultHabit1Title,
              description: l10n.defaultHabit1Description),
          Habit(
              id: '2',
              title: l10n.defaultHabit2Title,
              description: l10n.defaultHabit2Description),
          Habit(
              id: '3',
              title: l10n.defaultHabit3Title,
              description: l10n.defaultHabit3Description),
        ];
      }
      await _saveHabits();
    } catch (e) {
      // Without storage the app still runs; habits last until it is closed.
      debugPrint('Could not load habits: $e');
    } finally {
      _loaded = true;
    }
  }

  Future<void> _saveHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = state.map((h) => h.toJson()).toList();
    await prefs.setString('habits', jsonEncode(jsonList));
  }

  /// Starts a new day if the date has moved on since the habits were last
  /// brought up to date: ticks from an earlier day are cleared, and a streak
  /// that missed a day ends. Does nothing while the day is the same.
  Future<void> rollover() async {
    if (!_loaded) await ready;
    if (!mounted) return;
    final today = _clock();
    final current = [for (final habit in state) rolloverHabit(habit, today)];
    var changed = false;
    for (var i = 0; i < current.length; i++) {
      if (!identical(current[i], state[i])) changed = true;
    }
    if (!changed) return;
    state = current;
    await _saveHabits();
  }

  Future<void> toggleHabit(String id) async {
    if (!_loaded) await ready;
    if (!mounted) return;
    final today = _clock();
    state = [
      for (final habit in state)
        // Brought up to today first: a tick left over from yesterday must
        // count as "not done yet", not turn this tap into an untick.
        if (habit.id == id)
          toggleHabitFor(rolloverHabit(habit, today), today)
        else
          rolloverHabit(habit, today),
    ];
    await _saveHabits();
  }

  Future<void> removeHabit(String id) async {
    if (!_loaded) await ready;
    if (!mounted) return;
    state = state.where((habit) => habit.id != id).toList();
    await _saveHabits();
  }

  /// Puts back a habit that was just removed, where it was in the list and
  /// with its streak. Does nothing if a habit with its id is there already.
  Future<void> restoreHabit(Habit habit, int index) async {
    if (!_loaded) await ready;
    if (!mounted) return;
    if (state.any((other) => other.id == habit.id)) return;
    final at = index.clamp(0, state.length);
    // Brought up to today like the others: the day may have changed since.
    final restored = rolloverHabit(habit, _clock());
    state = [...state.take(at), restored, ...state.skip(at)];
    await _saveHabits();
  }

  Future<void> addHabit(String title, String description) async {
    if (!_loaded) await ready;
    if (!mounted) return;
    // The time of creation, moved on if another habit already has that id.
    var id = _clock().millisecondsSinceEpoch;
    while (state.any((habit) => habit.id == '$id')) {
      id++;
    }
    final newHabit = Habit(
      id: '$id',
      title: title,
      description: description,
    );
    state = [...state, newHabit];
    await _saveHabits();
  }
}
