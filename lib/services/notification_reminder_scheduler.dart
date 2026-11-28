import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:daily_motivation_ai/services/reminder_planner.dart';
import 'package:daily_motivation_ai/services/reminder_scheduler.dart';

/// Monochrome status-bar icon in android/app/src/main/res/drawable. It is
/// only referenced from Dart, so res/raw/keep.xml stops release builds from
/// shrinking it away.
const androidReminderIcon = 'ic_stat_reminder';

const _supportedPlatforms = {
  TargetPlatform.android,
  TargetPlatform.iOS,
  TargetPlatform.macOS,
};

// Permissions are asked for when a reminder is switched on, not at start-up.
const _darwinSettings = DarwinInitializationSettings(
  requestAlertPermission: false,
  requestBadgePermission: false,
  requestSoundPermission: false,
);

/// Loads the time zone database and points [tz.local] at the device's zone.
/// Falls back to UTC if the zone cannot be read or is unknown; reminders
/// still fire at the right moment then, because they are converted from local
/// [DateTime]s by instant (see [NotificationReminderScheduler.reschedule]).
Future<void> configureLocalTimeZone() async {
  tz_data.initializeTimeZones();
  String? name;
  try {
    name = await FlutterTimezone.getLocalTimezone();
  } catch (e) {
    debugPrint('Could not read the device time zone, using UTC: $e');
  }
  tz.setLocalLocation(timeZoneOrUtc(name));
}

/// The tz database location called [name], or UTC if there is none.
tz.Location timeZoneOrUtc(String? name) {
  if (name == null || name.isEmpty) return tz.UTC;
  try {
    return tz.getLocation(name);
  } catch (_) {
    return tz.UTC;
  }
}

/// Schedules reminders as local notifications through
/// flutter_local_notifications. Android alarms are inexact, so no exact-alarm
/// permission is needed; a reminder may arrive a little late to save battery.
class NotificationReminderScheduler implements ReminderScheduler {
  NotificationReminderScheduler(this._plugin, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _now;

  /// Sets up time zones and the plugin. Throws where notifications are not
  /// supported, so the caller can fall back to [NoopReminderScheduler].
  static Future<NotificationReminderScheduler> create() async {
    if (kIsWeb || !_supportedPlatforms.contains(defaultTargetPlatform)) {
      throw UnsupportedError('Reminders are not supported on this platform');
    }
    await configureLocalTimeZone();
    final plugin = FlutterLocalNotificationsPlugin();
    // No tap handler: tapping a reminder simply opens the app.
    final ready = await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings(androidReminderIcon),
      iOS: _darwinSettings,
      macOS: _darwinSettings,
    ));
    if (ready != true) {
      throw StateError('The notifications plugin did not initialise');
    }
    return NotificationReminderScheduler(plugin);
  }

  @override
  bool get isAvailable => true;

  @override
  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      if (macos != null) {
        return await macos.requestPermissions(alert: true, sound: true) ??
            false;
      }
      return false;
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
      return false;
    }
  }

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {
    final planned = {for (final reminder in reminders) reminder.id};
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (isReminderPayload(request.payload) && !planned.contains(request.id)) {
        await _plugin.cancel(request.id);
      }
    }

    // The plugin rejects times in the past; a reminder due within seconds is
    // left as already scheduled rather than risk that.
    final cutoff = _now().add(const Duration(seconds: 5));
    for (final reminder in reminders) {
      if (!reminder.when.isAfter(cutoff)) continue;
      // Same id replaces the earlier notification for that day and kind.
      await _plugin.zonedSchedule(
        reminder.id,
        reminder.title,
        reminder.body,
        tz.TZDateTime.from(reminder.when, tz.local),
        _detailsFor(reminder),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: reminder.payload,
      );
    }
  }

  NotificationDetails _detailsFor(PlannedReminder reminder) {
    final (channelId, channelName, channelDescription) =
        switch (reminder.kind) {
      ReminderKind.quote => (
          'daily_quote',
          'Daily quote',
          'A motivational quote every day',
        ),
      ReminderKind.habit => (
          'habit_check_in',
          'Habit check-in',
          'An evening nudge while habits are still unticked',
        ),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(reminder.body),
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }
}
