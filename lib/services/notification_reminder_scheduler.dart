import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:momentum/services/reminder_planner.dart';
import 'package:momentum/services/reminder_scheduler.dart';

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
/// Falls back to UTC if the zone cannot be read or is unknown. Reminders do
/// not depend on this: they are scheduled by instant in UTC (see
/// [NotificationReminderScheduler.reschedule]).
Future<void> configureLocalTimeZone() async {
  tz_data.initializeTimeZones();
  String? name;
  try {
    name = (await FlutterTimezone.getLocalTimezone()).identifier;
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

/// The time handed to the plugin for a reminder due at [when].
///
/// The planner works in device-local [DateTime]s, whose instants come from
/// the phone's own, kept-up-to-date zone rules. Android does not use that
/// instant: it rebuilds the alarm from the wall-clock time and zone name the
/// plugin sends, again with the phone's rules. A wall-clock time worked out
/// in the device's zone would come from the tz database bundled with the app
/// instead, which is older, so wherever a zone's rules have changed since,
/// the reminder would move by the difference. UTC has no rules to disagree
/// on, so sending the instant in UTC fires exactly when the planner meant.
tz.TZDateTime _scheduleTime(DateTime when) => tz.TZDateTime.from(when, tz.UTC);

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
    final ready = await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(androidReminderIcon),
        iOS: _darwinSettings,
        macOS: _darwinSettings,
      ),
    );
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
  Future<bool> notificationsEnabled() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        // False when the app's notifications are blocked, and on Android 13+
        // also when the notification permission was revoked.
        return await android.areNotificationsEnabled() ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return _allowed(await ios.checkPermissions());
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      if (macos != null) return _allowed(await macos.checkPermissions());
      return true;
    } catch (e) {
      debugPrint('Could not check whether notifications are allowed: $e');
      return true;
    }
  }

  static bool _allowed(NotificationsEnabledOptions? options) =>
      options == null || options.isEnabled || options.isProvisionalEnabled;

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {
    final planned = {for (final reminder in reminders) reminder.id};
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (isReminderPayload(request.payload) && !planned.contains(request.id)) {
        await _plugin.cancel(id: request.id);
      }
    }

    // The plugin rejects times in the past; a reminder due within seconds is
    // left as already scheduled rather than risk that.
    final cutoff = _now().add(const Duration(seconds: 5));
    for (final reminder in reminders) {
      if (!reminder.when.isAfter(cutoff)) continue;
      // Same id replaces the earlier notification for that day and kind.
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: _scheduleTime(reminder.when),
        notificationDetails: _detailsFor(reminder),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.payload,
      );
    }
  }

  @override
  Future<void> dismiss(int id) => _plugin.cancel(id: id);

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
    // Android takes the notification down by itself after this long, so
    // yesterday's quote does not sit under today's, and a check-in does not
    // go on saying "left today" about a day that is over.
    final onShow = reminder.expires.difference(reminder.when);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        category: AndroidNotificationCategory.reminder,
        timeoutAfter: onShow > Duration.zero ? onShow.inMilliseconds : null,
        styleInformation: BigTextStyleInformation(reminder.body),
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }
}
