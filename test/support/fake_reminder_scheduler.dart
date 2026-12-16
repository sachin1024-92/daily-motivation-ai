import 'dart:async';

import 'package:momentum/services/reminder_planner.dart';
import 'package:momentum/services/reminder_scheduler.dart';

/// Records what the app asks of the scheduler instead of calling the plugin.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({
    this.grantPermission = true,
    this.isAvailable = true,
    this.enabled = true,
  });

  bool grantPermission;

  @override
  bool isAvailable;

  /// What [notificationsEnabled] answers: false as if the user blocked
  /// notifications in system settings.
  bool enabled;

  int permissionRequests = 0;
  int enabledChecks = 0;

  /// Every plan handed over, oldest first.
  final List<List<PlannedReminder>> reschedules = [];

  /// The ids of the reminders taken off the screen, oldest first.
  final List<int> dismissed = [];

  /// When set, [reschedule] fails with this error.
  Object? failWith;

  /// When set, [reschedule] waits for it, to hold a pass "in flight".
  Completer<void>? gate;

  /// What would be scheduled now: the latest plan handed over.
  List<PlannedReminder> get scheduled =>
      reschedules.isEmpty ? const [] : reschedules.last;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grantPermission;
  }

  @override
  Future<bool> notificationsEnabled() async {
    enabledChecks++;
    return enabled;
  }

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {
    final pending = gate;
    if (pending != null) await pending.future;
    final error = failWith;
    if (error != null) throw error;
    reschedules.add(List.unmodifiable(reminders));
  }

  @override
  Future<void> dismiss(int id) async {
    final error = failWith;
    if (error != null) throw error;
    dismissed.add(id);
  }
}
