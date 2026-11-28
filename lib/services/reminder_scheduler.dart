import 'package:daily_motivation_ai/services/reminder_planner.dart';

/// Hands planned reminders to the operating system.
abstract class ReminderScheduler {
  /// False where notifications cannot be shown at all (for example when the
  /// notifications plugin failed to start).
  bool get isAvailable;

  /// Asks for permission to show notifications (Android 13+ shows a prompt).
  /// True if notifications may be shown.
  Future<bool> requestPermission();

  /// Replaces every pending reminder this app scheduled with [reminders].
  Future<void> reschedule(List<PlannedReminder> reminders);
}

/// Used where notifications are unavailable: widget tests, unsupported
/// platforms, or when the plugin could not be initialised.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  bool get isAvailable => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {}
}
