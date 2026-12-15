import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/services/focus_notifications.dart';

/// Session lengths offered on the Focus screen, in minutes.
const focusLengths = [15, 25, 50];
const defaultFocusMinutes = 25;

class FocusState {
  const FocusState({
    this.minutes = defaultFocusMinutes,
    this.endsAt,
    this.pausedRemaining,
    this.doneDay,
    this.doneCount = 0,
    this.justCompleted = false,
  });

  /// The chosen session length.
  final int minutes;

  /// When the running session ends; null when not running.
  final DateTime? endsAt;

  /// Time left on a paused session; null when not paused.
  final Duration? pausedRemaining;

  /// The day [doneCount] belongs to, as `yyyy-MM-dd`.
  final String? doneDay;
  final int doneCount;

  /// True from the end of a session until the next start or reset.
  final bool justCompleted;

  bool get isRunning => endsAt != null;
  bool get isPaused => pausedRemaining != null;

  /// Sessions completed on the calendar day of [now].
  int completedOn(DateTime now) => doneDay == dayKey(now) ? doneCount : 0;

  /// Time left at [now]: counting down, paused, or the full length.
  Duration remainingAt(DateTime now) {
    final end = endsAt;
    if (end != null) {
      final left = end.difference(now);
      return left.isNegative ? Duration.zero : left;
    }
    return pausedRemaining ?? Duration(minutes: minutes);
  }

  FocusState copyWith({
    int? minutes,
    DateTime? endsAt,
    Duration? pausedRemaining,
    String? doneDay,
    int? doneCount,
    bool? justCompleted,
    bool clearSession = false,
  }) {
    return FocusState(
      minutes: minutes ?? this.minutes,
      endsAt: clearSession ? null : (endsAt ?? this.endsAt),
      pausedRemaining:
          clearSession ? null : (pausedRemaining ?? this.pausedRemaining),
      doneDay: doneDay ?? this.doneDay,
      doneCount: doneCount ?? this.doneCount,
      justCompleted: justCompleted ?? this.justCompleted,
    );
  }
}

/// The clock the focus timer runs against; overridable in tests.
final focusClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

/// The timer's notifications. main() overrides this on Android.
final focusNotificationsProvider = Provider<FocusNotifications>((ref) {
  return const NoFocusNotifications();
});

final focusProvider = StateNotifierProvider<FocusNotifier, FocusState>((ref) {
  return FocusNotifier(
    clock: ref.watch(focusClockProvider),
    notifications: ref.watch(focusNotificationsProvider),
  );
});

/// Catches the timer up whenever the app comes back to the front, whatever
/// screen is showing: its own timers do not run while the phone sleeps.
/// MomentumApp watches this for as long as the app runs.
final focusSyncProvider = Provider<void>((ref) {
  final notifier = ref.watch(focusProvider.notifier);
  final lifecycle = AppLifecycleListener(onResume: notifier.resync);
  ref.onDispose(lifecycle.dispose);
});

/// The focus timer. A session is stored as the moment it ends, not as a
/// count of seconds, so it stays right when the app is in the background,
/// the phone sleeps or the app is restarted.
class FocusNotifier extends StateNotifier<FocusState> {
  FocusNotifier({
    DateTime Function()? clock,
    this.notifications = const NoFocusNotifications(),
  })  : _clock = clock ?? DateTime.now,
        super(const FocusState()) {
    ready = _load();
  }

  static const _minutesKey = 'focusMinutes';
  static const _endsAtKey = 'focusEndsAt';
  static const _pausedKey = 'focusPausedSeconds';
  static const _doneDayKey = 'focusDoneDay';
  static const _doneCountKey = 'focusDoneCount';
  static const _noteKey = 'focusNote';

  final DateTime Function() _clock;
  final FocusNotifications notifications;
  Timer? _timer;

  /// The wording of the running session's notifications, kept so they can
  /// be shown again after a restart.
  FocusNotificationText? _text;

  /// Completes once the saved timer has been read.
  late final Future<void> ready;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final minutes = prefs.get(_minutesKey);
      final endsAt = prefs.get(_endsAtKey);
      final paused = prefs.get(_pausedKey);
      final doneDay = prefs.get(_doneDayKey);
      final doneCount = prefs.get(_doneCountKey);
      if (!mounted) return;
      final length = minutes is int && focusLengths.contains(minutes)
          ? minutes
          : defaultFocusMinutes;
      state = FocusState(
        minutes: length,
        endsAt: endsAt is int
            ? DateTime.fromMillisecondsSinceEpoch(endsAt)
            : null,
        pausedRemaining:
            endsAt is! int && paused is int && paused > 0
                ? _atMost(Duration(seconds: paused), length)
                : null,
        doneDay: doneDay is String ? doneDay : null,
        doneCount: doneCount is int && doneCount > 0 ? doneCount : 0,
      );
      final note = prefs.get(_noteKey);
      if (note is List && note.length == 4 && note.every((e) => e is String)) {
        _text = FocusNotificationText(
          title: note[0] as String,
          text: note[1] as String,
          doneTitle: note[2] as String,
          doneText: note[3] as String,
        );
      }
      // A session that ended while the app was closed still counts.
      final saved = state.endsAt;
      _arm();
      // A reboot or a force stop removes the countdown notification and the
      // alarm for the end; put them back for a session still under way.
      // (When the end time had to be corrected, that already did it.)
      if (state.endsAt == saved) _showRunning();
    } catch (_) {
      // Start from a fresh timer.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_minutesKey, state.minutes);
      final endsAt = state.endsAt;
      if (endsAt == null) {
        await prefs.remove(_endsAtKey);
      } else {
        await prefs.setInt(_endsAtKey, endsAt.millisecondsSinceEpoch);
      }
      final paused = state.pausedRemaining;
      if (paused == null) {
        await prefs.remove(_pausedKey);
      } else {
        await prefs.setInt(_pausedKey, paused.inSeconds);
      }
      final doneDay = state.doneDay;
      if (doneDay != null) await prefs.setString(_doneDayKey, doneDay);
      await prefs.setInt(_doneCountKey, state.doneCount);
    } catch (_) {
      // The timer still works for this run of the app.
    }
  }

  Future<void> _saveText(FocusNotificationText text) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          _noteKey, [text.title, text.text, text.doneTitle, text.doneText]);
    } catch (_) {
      // The notification is then simply not restored after a restart.
    }
  }

  /// Shows the countdown notification for the running session, if any.
  void _showRunning() {
    final endsAt = state.endsAt;
    final text = _text;
    if (endsAt == null || text == null) return;
    unawaited(notifications.showRunning(endsAt, text));
  }

  /// Completes the session now if its end has passed; otherwise sets a
  /// timer for the end.
  void _arm() {
    _timer?.cancel();
    var endsAt = state.endsAt;
    if (endsAt == null) return;
    final now = _clock();
    final longest = Duration(minutes: state.minutes);
    if (endsAt.difference(now) > longest) {
      // The phone's clock was put back. Count down from the session's
      // length rather than for hours.
      endsAt = now.add(longest);
      state = state.copyWith(endsAt: endsAt);
      _save();
      _showRunning();
    }
    final end = endsAt;
    final left = end.difference(now);
    if (left <= Duration.zero) {
      // Found out late, with the app in front of the person: nothing to
      // announce, and an alarm still waiting would only ring later.
      if (_complete(end)) unawaited(notifications.cancel());
    } else {
      _timer = Timer(left, () {
        // The app saw the end itself: say so now, not when the alarm does.
        final text = _text;
        if (_complete(end) && text != null) {
          unawaited(notifications.showDone(end, text));
        }
      });
    }
  }

  /// Counts the session that ended at [endedAt]. False if that session is
  /// no longer the one under way.
  bool _complete(DateTime endedAt) {
    if (!mounted || state.endsAt != endedAt) return false;
    // Counted on the day the session ended.
    final day = dayKey(endedAt);
    state = state.copyWith(
      clearSession: true,
      doneDay: day,
      doneCount: (state.doneDay == day ? state.doneCount : 0) + 1,
      justCompleted: true,
    );
    _save();
    return true;
  }

  /// No session has more time left than its length, whatever the phone's
  /// clock says: that only happens when the clock has been put back.
  static Duration _atMost(Duration left, int minutes) {
    final longest = Duration(minutes: minutes);
    return left > longest ? longest : left;
  }

  /// Picks the session length. Ignored while a session is under way.
  Future<void> setMinutes(int minutes) async {
    if (state.isRunning || state.isPaused) return;
    if (!focusLengths.contains(minutes)) return;
    state = state.copyWith(minutes: minutes, justCompleted: false);
    await _save();
  }

  /// Starts a session, or carries on a paused one.
  Future<void> start(FocusNotificationText text) async {
    if (state.isRunning) return;
    final length = state.pausedRemaining ?? Duration(minutes: state.minutes);
    final endsAt = _clock().add(length);
    state = FocusState(
      minutes: state.minutes,
      endsAt: endsAt,
      doneDay: state.doneDay,
      doneCount: state.doneCount,
    );
    _text = text;
    _arm();
    await _save();
    await _saveText(text);
    // Not if it was paused or reset in the meantime: that has already
    // cleared the notification, and this would put it back.
    if (mounted && state.endsAt == endsAt) {
      await notifications.showRunning(endsAt, text);
    }
  }

  Future<void> pause() async {
    final endsAt = state.endsAt;
    if (endsAt == null) return;
    _timer?.cancel();
    final left = endsAt.difference(_clock());
    if (left <= Duration.zero) {
      if (_complete(endsAt)) await notifications.cancel();
      return;
    }
    state = FocusState(
      minutes: state.minutes,
      pausedRemaining: _atMost(left, state.minutes),
      doneDay: state.doneDay,
      doneCount: state.doneCount,
    );
    await _save();
    await notifications.cancel();
  }

  Future<void> reset() async {
    _timer?.cancel();
    // A session whose time is already up was done in full; it counts.
    final endsAt = state.endsAt;
    if (endsAt != null && !endsAt.isAfter(_clock())) _complete(endsAt);
    state = state.copyWith(clearSession: true, justCompleted: false);
    await _save();
    await notifications.cancel();
  }

  /// Catches up after the app was in the background, where timers may not
  /// have fired.
  void resync() {
    if (mounted) _arm();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
