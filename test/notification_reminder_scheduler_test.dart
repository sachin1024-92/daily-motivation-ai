import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:momentum/services/notification_reminder_scheduler.dart';
import 'package:momentum/services/reminder_planner.dart';

/// Drives the real plugin code (Android side, as flutter test reports
/// Android) against fake platform channels.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // In the app the plugin registrant does this; tests have to do it
  // themselves since flutter_local_notifications 18.
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  const notifications =
      MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late List<Map<String, Object?>> pending;
  late Object? permissionResult;
  late Object? enabledResult;
  late Object? deviceZone;

  setUp(() {
    calls = [];
    pending = [];
    permissionResult = true;
    enabledResult = true;
    deviceZone = 'Asia/Kolkata';
    messenger.setMockMethodCallHandler(notifications, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'pendingNotificationRequests':
          return pending;
        case 'requestNotificationsPermission':
          final result = permissionResult;
          if (result is Exception) throw result;
          return result;
        case 'areNotificationsEnabled':
          final result = enabledResult;
          if (result is Exception) throw result;
          return result;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(timezone, (call) async {
      final zone = deviceZone;
      if (zone is Exception) throw zone;
      return zone;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(notifications, null);
    messenger.setMockMethodCallHandler(timezone, null);
  });

  List<MethodCall> callsTo(String method) =>
      calls.where((c) => c.method == method).toList();

  /// The instant Android fires a zonedSchedule call at. It ignores
  /// scheduledDateTimeISO8601 and rebuilds the time from scheduledDateTime
  /// (a wall-clock time) and timeZoneName using the phone's own zone rules.
  /// Only for UTC can those rules not differ from the app's bundled tz
  /// database, so anything else could fire at another moment than planned.
  /// Since timezone 0.11.1, tz.UTC is named by its canonical IANA id,
  /// Etc/UTC, which Android's ZoneId.of reads as the same rule-free zone.
  DateTime androidFireTime(MethodCall call) {
    final args = call.arguments as Map;
    expect(args['timeZoneName'], 'Etc/UTC');
    final wallClock = args['scheduledDateTime'] as String;
    expect(wallClock, isNot(contains('Z')));
    return DateTime.parse('${wallClock}Z');
  }

  PlannedReminder reminder(ReminderKind kind, DateTime when) => PlannedReminder(
        id: reminderId(kind, when),
        kind: kind,
        when: when,
        expires: kind == ReminderKind.quote
            ? when.add(const Duration(days: 1))
            : DateTime(when.year, when.month, when.day + 1),
        title: kind == ReminderKind.quote
            ? quoteReminderTitle
            : habitReminderTitle,
        body: 'Body for $when',
      );

  group('create', () {
    test('uses the device time zone and the reminder icon', () async {
      await NotificationReminderScheduler.create();
      expect(tz.local.name, 'Asia/Kolkata');
      final init = callsTo('initialize').single;
      expect((init.arguments as Map)['defaultIcon'], androidReminderIcon);
      // Permission is only asked for when a reminder is switched on.
      expect(callsTo('requestNotificationsPermission'), isEmpty);
    });

    test('falls back to UTC when the device zone cannot be read', () async {
      deviceZone = PlatformException(code: 'boom');
      await NotificationReminderScheduler.create();
      expect(tz.local, tz.UTC);
    });

    test('falls back to UTC for a zone the database does not know', () async {
      deviceZone = 'Mars/Olympus_Mons';
      await NotificationReminderScheduler.create();
      expect(tz.local, tz.UTC);
    });
  });

  test('timeZoneOrUtc', () {
    tz_data.initializeTimeZones();
    expect(timeZoneOrUtc('Europe/Berlin').name, 'Europe/Berlin');
    // Older Android versions report legacy names.
    expect(timeZoneOrUtc('Asia/Calcutta').name, 'Asia/Calcutta');
    expect(timeZoneOrUtc(null), tz.UTC);
    expect(timeZoneOrUtc(''), tz.UTC);
    expect(timeZoneOrUtc('Not/AZone'), tz.UTC);
  });

  group('reschedule', () {
    final now = DateTime(2030, 1, 1, 7);
    late NotificationReminderScheduler scheduler;

    setUp(() async {
      await NotificationReminderScheduler.create();
      calls.clear();
      scheduler = NotificationReminderScheduler(
          FlutterLocalNotificationsPlugin(),
          now: () => now);
    });

    test('schedules each reminder once, inexact, at the planned instant',
        () async {
      final plan = [
        reminder(ReminderKind.quote, DateTime(2030, 1, 1, 8)),
        reminder(ReminderKind.habit, DateTime(2030, 1, 1, 20, 30)),
      ];
      await scheduler.reschedule(plan);

      final scheduled = callsTo('zonedSchedule');
      expect(scheduled, hasLength(2));
      for (var i = 0; i < plan.length; i++) {
        final args = scheduled[i].arguments as Map;
        final specifics = args['platformSpecifics'] as Map;
        expect(args['id'], plan[i].id);
        expect(args['title'], plan[i].title);
        expect(args['body'], plan[i].body);
        expect(args['payload'], plan[i].payload);
        expect(androidFireTime(scheduled[i]).isAtSameMomentAs(plan[i].when),
            isTrue);
        expect(args.containsKey('matchDateTimeComponents'), isFalse);
        expect(specifics['scheduleMode'], 'inexactAllowWhileIdle');
        expect(specifics['category'], 'reminder');
      }
      expect(
          ((scheduled[0].arguments as Map)['platformSpecifics']
              as Map)['channelId'],
          'daily_quote');
      expect(
          ((scheduled[1].arguments as Map)['platformSpecifics']
              as Map)['channelId'],
          'habit_check_in');
    });

    // Vancouver and Asuncion changed their rules after the tz database the
    // app bundles; a wall-clock time sent in the device zone fired an hour
    // off there.
    for (final zone in ['America/Vancouver', 'America/Asuncion', 'UTC']) {
      test('fires at the planned instant with the device zone $zone', () async {
        deviceZone = zone;
        await NotificationReminderScheduler.create();
        expect(tz.local.name, zone);
        final plan = [
          for (final month in [1, 4, 6, 10, 11, 12])
            reminder(ReminderKind.quote, DateTime(2030, month, 15, 8)),
          reminder(ReminderKind.habit, DateTime(2030, 3, 10, 20)),
        ];
        await scheduler.reschedule(plan);

        final scheduled = callsTo('zonedSchedule');
        expect(scheduled, hasLength(plan.length));
        for (var i = 0; i < plan.length; i++) {
          expect(androidFireTime(scheduled[i]), plan[i].when.toUtc());
        }
      });
    }

    test('cancels only our pending reminders that are no longer planned',
        () async {
      final keep = reminder(ReminderKind.quote, DateTime(2030, 1, 2, 8));
      pending = [
        {'id': 11, 'title': 't', 'body': 'b', 'payload': 'reminder:quote'},
        {'id': 12, 'title': 't', 'body': 'b', 'payload': 'reminder:habit'},
        {'id': 13, 'title': 't', 'body': 'b', 'payload': 'something else'},
        {'id': keep.id, 'title': 't', 'body': 'b', 'payload': keep.payload},
      ];
      await scheduler.reschedule([keep]);

      expect(
          callsTo('cancel').map((c) => (c.arguments as Map)['id']), [11, 12]);
      expect(callsTo('cancelAll'), isEmpty);
      expect(callsTo('zonedSchedule').single.arguments['id'], keep.id);
    });

    test('an empty plan cancels all our reminders', () async {
      pending = [
        {'id': 21, 'title': 't', 'body': 'b', 'payload': 'reminder:quote'},
      ];
      await scheduler.reschedule(const []);
      expect(callsTo('cancel').map((c) => (c.arguments as Map)['id']), [21]);
      expect(callsTo('zonedSchedule'), isEmpty);
    });

    test('each reminder is taken down by Android once it no longer holds',
        () async {
      await scheduler.reschedule([
        // Until the next day's quote.
        PlannedReminder(
          id: 1,
          kind: ReminderKind.quote,
          when: DateTime(2030, 1, 1, 8),
          expires: DateTime(2030, 1, 2, 8),
          title: quoteReminderTitle,
          body: 'A quote',
        ),
        // Until midnight.
        PlannedReminder(
          id: 2,
          kind: ReminderKind.habit,
          when: DateTime(2030, 1, 1, 20, 30),
          expires: DateTime(2030, 1, 2),
          title: habitReminderTitle,
          body: '1 habit left today',
        ),
      ]);

      final timeouts = [
        for (final call in callsTo('zonedSchedule'))
          ((call.arguments as Map)['platformSpecifics'] as Map)['timeoutAfter'],
      ];
      expect(timeouts, [
        const Duration(hours: 24).inMilliseconds,
        const Duration(hours: 3, minutes: 30).inMilliseconds,
      ]);
    });

    test('dismiss takes down that reminder and no other', () async {
      await scheduler.dismiss(20302);
      expect(callsTo('cancel').map((c) => (c.arguments as Map)['id']), [20302]);
      expect(callsTo('cancelAll'), isEmpty);
    });

    test('skips reminders that are already due', () async {
      await scheduler.reschedule([
        reminder(ReminderKind.quote, DateTime(2029, 12, 31, 8)),
        reminder(ReminderKind.habit, now.add(const Duration(seconds: 1))),
        reminder(ReminderKind.quote, DateTime(2030, 1, 2, 8)),
      ]);
      expect(callsTo('zonedSchedule').map((c) => (c.arguments as Map)['id']),
          [reminderId(ReminderKind.quote, DateTime(2030, 1, 2))]);
    });
  });

  group('requestPermission', () {
    late NotificationReminderScheduler scheduler;

    setUp(() async {
      scheduler = await NotificationReminderScheduler.create();
    });

    test('is available', () {
      expect(scheduler.isAvailable, isTrue);
    });

    test('returns what Android answers', () async {
      permissionResult = true;
      expect(await scheduler.requestPermission(), isTrue);
      permissionResult = false;
      expect(await scheduler.requestPermission(), isFalse);
      permissionResult = null;
      expect(await scheduler.requestPermission(), isFalse);
      expect(callsTo('requestNotificationsPermission'), hasLength(3));
    });

    test('a failed request counts as denied', () async {
      permissionResult = PlatformException(code: 'permissionRequestInProgress');
      expect(await scheduler.requestPermission(), isFalse);
    });
  });

  group('notificationsEnabled', () {
    late NotificationReminderScheduler scheduler;

    setUp(() async {
      scheduler = await NotificationReminderScheduler.create();
      calls.clear();
    });

    test('returns what Android answers, without asking', () async {
      enabledResult = true;
      expect(await scheduler.notificationsEnabled(), isTrue);
      enabledResult = false;
      expect(await scheduler.notificationsEnabled(), isFalse);
      expect(callsTo('areNotificationsEnabled'), hasLength(2));
      expect(callsTo('requestNotificationsPermission'), isEmpty);
    });

    test('counts as enabled when Android cannot tell', () async {
      enabledResult = null;
      expect(await scheduler.notificationsEnabled(), isTrue);
      enabledResult = PlatformException(code: 'boom');
      expect(await scheduler.notificationsEnabled(), isTrue);
    });
  });
}
