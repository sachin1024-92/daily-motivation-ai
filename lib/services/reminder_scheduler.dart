import 'package:momentum/services/reminder_planner.dart';

/// Hands planned reminders to the operating system.
abstract class ReminderScheduler {
  /// False where notifications cannot be shown at all (for example when the
  /// notifications plugin failed to start).
  bool get isAvailable;

  /// Asks for permission to show notifications (Android 13+ shows a prompt).
  /// True if notifications may be shown.
  Future<bool> requestPermission();

  /// Whether notifications may be shown right now, without asking: the user
  /// can block them in system settings at any time after granting. True when
  /// the platform cannot tell, so the app only warns when it knows.
  Future<bool> notificationsEnabled();

  /// Replaces every pending reminder this app scheduled with [reminders].
  Future<void> reschedule(List<PlannedReminder> reminders);

  /// Takes the reminder with this [id] down if it is on show.
  Future<void> dismiss(int id);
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
  Future<bool> notificationsEnabled() async => false;

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {}

  @override
  Future<void> dismiss(int id) async {}
}
