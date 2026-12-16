import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/locale_provider.dart';
import 'package:momentum/providers/reminder_settings_provider.dart';
import 'package:momentum/services/reminder_planner.dart';
import 'package:momentum/services/reminder_scheduler.dart';

/// Where reminders go. main() overrides this with the notifications plugin
/// once it has started; everywhere else (tests, unsupported platforms) it
/// does nothing, so the plugin is never touched.
final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  return const NoopReminderScheduler();
});

/// The clock reminders are planned against; overridable in tests.
final reminderClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

/// Keeps scheduled reminders in step with the settings and habits: re-plans
/// once both have loaded, whenever settings or habits change, and when the
/// app comes back to the foreground (so the rolling window moves on).
final reminderSyncProvider = Provider<ReminderSync>((ref) {
  final sync = ReminderSync(
    scheduler: ref.watch(reminderSchedulerProvider),
    clock: ref.watch(reminderClockProvider),
    readSettings: () => ref.read(reminderSettingsProvider),
    readHabits: () => ref.read(habitsProvider),
    // Read on every pass, so a change of phone language is picked up too.
    readText: () => reminderTextFor(languageFor(ref.read(localeProvider))),
  );
  ref.listen(reminderSettingsProvider, (_, _) => sync.resync());
  ref.listen(habitsProvider, (_, _) => sync.resync());
  ref.listen(localeProvider, (_, _) => sync.resync());
  final lifecycle = AppLifecycleListener(onResume: sync.resync);
  ref.onDispose(() {
    lifecycle.dispose();
    sync.dispose();
  });
  // Not before the saved habits have been read: until then the list is
  // empty, and planning from it would drop every check-in.
  Future.wait([
    ref.read(reminderSettingsProvider.notifier).ready,
    ref.read(habitsProvider.notifier).ready,
  ]).then((_) => sync.start());
  return sync;
});

/// Turns the current settings and habits into a plan and hands it to the
/// scheduler, one plan at a time. Requests that arrive while a plan is being
/// scheduled are folded into a single follow-up pass using the latest state.
class ReminderSync {
  ReminderSync({
    required this.scheduler,
    required this.readSettings,
    required this.readHabits,
    this.readText,
    DateTime Function()? clock,
    List<Quote>? quotes,
  })  : clock = clock ?? DateTime.now,
        // The same quotes the Home screen shows.
        quotes = quotes ?? defaultQuotes;

  final ReminderScheduler scheduler;
  final ReminderSettings Function() readSettings;
  final List<Habit> Function() readHabits;

  /// The notification wording to plan with; English when not given.
  final ReminderText Function()? readText;
  final DateTime Function() clock;
  final List<Quote> quotes;

  bool _started = false;
  bool _disposed = false;
  bool _dirty = false;
  bool _running = false;
  Future<void> _pass = Future.value();
  List<PlannedReminder>? _applied;
  int? _dismissed;

  /// Begins scheduling. Requests made before this are remembered, not lost.
  Future<void> start() {
    _started = true;
    return resync();
  }

  void dispose() => _disposed = true;

  /// Re-plans with the latest state. The future completes once the
  /// scheduler is up to date; errors are logged, never thrown.
  Future<void> resync() {
    _dirty = true;
    if (!_started || _disposed) return Future.value();
    if (!_running) {
      _running = true;
      _pass = _drain();
    }
    return _pass;
  }

  Future<void> _drain() async {
    try {
      while (_dirty && !_disposed) {
        _dirty = false;
        try {
          final now = clock();
          final habits = readHabits();
          final plan = planReminders(
            settings: readSettings(),
            now: now,
            habits: habits,
            quotes: quotes,
            text: readText?.call() ?? const ReminderText(),
          );
          // Today's check-in may be on show already. With the last habit
          // ticked, "1 habit left today" is no longer so.
          final finished = finishedCheckIn(habits, now);
          final planned = _applied != null && listEquals(plan, _applied);
          if (planned && finished == _dismissed) continue;
          if (!planned) await scheduler.reschedule(plan);
          _applied = plan;
          if (finished != null && finished != _dismissed) {
            await scheduler.dismiss(finished);
          }
          _dismissed = finished;
        } catch (e) {
          // Try again from scratch on the next change or app resume.
          _applied = null;
          _dismissed = null;
          debugPrint('Could not schedule reminders: $e');
        }
      }
    } finally {
      _running = false;
    }
  }
}
