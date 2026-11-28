import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daily_motivation_ai/main.dart';
import 'package:daily_motivation_ai/providers/reminders_provider.dart';
import 'package:daily_motivation_ai/screens/settings_screen.dart';
import 'package:daily_motivation_ai/services/reminder_planner.dart';

import 'support/fake_reminder_scheduler.dart';

void main() {
  // Habit ticks use the real date, so plan against today at 07:00.
  final today = DateTime.now();
  final now = DateTime(today.year, today.month, today.day, 7);

  /// Starts the app with [scheduler] in place of the plugin and opens
  /// Settings from the gear icon on Home.
  Future<void> openSettings(
    WidgetTester tester,
    FakeReminderScheduler scheduler, {
    Map<String, Object> saved = const {},
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderClockProvider.overrideWithValue(() => now),
      ],
      child: const DailyMotivationApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  Finder switchTile(String title) => find.widgetWithText(SwitchListTile, title);

  bool isOn(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(switchTile(title)).value;

  Iterable<PlannedReminder> scheduledOf(
          FakeReminderScheduler scheduler, ReminderKind kind) =>
      scheduler.scheduled.where((r) => r.kind == kind);

  testWidgets('gear icon opens Settings with both reminders off',
      (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler);

    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
    expect(isOn(tester, 'Daily quote'), isFalse);
    expect(isOn(tester, 'Habit check-in'), isFalse);
    expect(find.text('8:00 AM'), findsOneWidget);
    expect(find.text('8:00 PM'), findsOneWidget);
    expect(switchTile('Dark mode'), findsOneWidget);
    expect(scheduler.permissionRequests, 0);
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('turning on the daily quote asks permission and schedules it',
      (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler);

    await tester.tap(switchTile('Daily quote'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(isOn(tester, 'Daily quote'), isTrue);
    expect(scheduledOf(scheduler, ReminderKind.quote), hasLength(14));
    expect(scheduledOf(scheduler, ReminderKind.habit), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('reminderQuoteEnabled'), isTrue);
  });

  testWidgets('turning on the habit check-in schedules habit reminders',
      (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler);

    await tester.tap(switchTile('Habit check-in'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(isOn(tester, 'Habit check-in'), isTrue);
    final checkIns = scheduledOf(scheduler, ReminderKind.habit).toList();
    expect(checkIns, hasLength(14));
    expect(checkIns.first.when, DateTime(now.year, now.month, now.day, 20));
    expect(checkIns.first.body, startsWith('3 habits left today'));
  });

  testWidgets('a denied permission keeps the reminder off and explains why',
      (tester) async {
    final scheduler = FakeReminderScheduler(grantPermission: false);
    await openSettings(tester, scheduler);

    await tester.tap(switchTile('Daily quote'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(isOn(tester, 'Daily quote'), isFalse);
    expect(find.text(permissionDeniedMessage), findsOneWidget);
    expect(scheduler.scheduled, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('reminderQuoteEnabled'), isNull);
  });

  testWidgets('where notifications are unavailable the switch stays off',
      (tester) async {
    final scheduler = FakeReminderScheduler(isAvailable: false);
    await openSettings(tester, scheduler);

    await tester.tap(switchTile('Habit check-in'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 0);
    expect(isOn(tester, 'Habit check-in'), isFalse);
    expect(find.text(remindersUnavailableMessage), findsOneWidget);
  });

  testWidgets('turning a reminder off cancels it without asking',
      (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler,
        saved: {'reminderQuoteEnabled': true});
    expect(isOn(tester, 'Daily quote'), isTrue);
    expect(scheduledOf(scheduler, ReminderKind.quote), hasLength(14));

    await tester.tap(switchTile('Daily quote'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 0);
    expect(isOn(tester, 'Daily quote'), isFalse);
    expect(scheduler.scheduled, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('reminderQuoteEnabled'), isFalse);
  });

  testWidgets('picking a new time saves it and reschedules', (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler,
        saved: {'reminderQuoteEnabled': true});

    await tester.tap(find.text('Quote time'));
    await tester.pumpAndSettle();
    expect(find.text('Daily quote time'), findsOneWidget);

    // Type the time instead of using the dial.
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '6');
    await tester.enterText(fields.at(1), '45');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('6:45 AM'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('reminderQuoteHour'), 6);
    expect(prefs.getInt('reminderQuoteMinute'), 45);
    final quotes = scheduledOf(scheduler, ReminderKind.quote).toList();
    expect(quotes, hasLength(13)); // 06:45 today is already past at 07:00
    expect(
        quotes.every((r) => r.when.hour == 6 && r.when.minute == 45), isTrue);
  });

  testWidgets('cancelling the time picker changes nothing', (tester) async {
    final scheduler = FakeReminderScheduler();
    await openSettings(tester, scheduler);

    await tester.tap(find.text('Check-in time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('8:00 PM'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('reminderHabitHour'), isNull);
  });

  group('notifications blocked after they were allowed', () {
    Future<void> resumeApp(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    testWidgets('a reminder that is on shows a warning, and stays on',
        (tester) async {
      final scheduler = FakeReminderScheduler(enabled: false);
      await openSettings(tester, scheduler,
          saved: {'reminderQuoteEnabled': true});

      expect(scheduler.enabledChecks, greaterThan(0));
      expect(scheduler.permissionRequests, 0);
      expect(find.text(permissionDeniedMessage), findsOneWidget);
      // Kept on, so reminders come back once notifications are allowed.
      expect(isOn(tester, 'Daily quote'), isTrue);
      expect(scheduledOf(scheduler, ReminderKind.quote), hasLength(14));
    });

    testWidgets('no warning while every reminder is off', (tester) async {
      final scheduler = FakeReminderScheduler(enabled: false);
      await openSettings(tester, scheduler);

      expect(find.text(permissionDeniedMessage), findsNothing);
    });

    testWidgets('is noticed when the app comes back to the foreground',
        (tester) async {
      final scheduler = FakeReminderScheduler();
      await openSettings(tester, scheduler,
          saved: {'reminderHabitEnabled': true});
      expect(find.text(permissionDeniedMessage), findsNothing);

      // Off to system settings, blocks notifications, comes back.
      scheduler.enabled = false;
      await resumeApp(tester);
      expect(find.text(permissionDeniedMessage), findsOneWidget);

      // And allows them again.
      scheduler.enabled = true;
      await resumeApp(tester);
      expect(find.text(permissionDeniedMessage), findsNothing);
    });

    testWidgets('granting permission for another reminder clears the warning',
        (tester) async {
      final scheduler = FakeReminderScheduler(enabled: false);
      await openSettings(tester, scheduler,
          saved: {'reminderQuoteEnabled': true});
      expect(find.text(permissionDeniedMessage), findsOneWidget);

      await tester.tap(switchTile('Habit check-in'));
      await tester.pumpAndSettle();

      expect(scheduler.permissionRequests, 1);
      expect(isOn(tester, 'Habit check-in'), isTrue);
      expect(find.text(permissionDeniedMessage), findsNothing);
    });
  });

  testWidgets('reminders saved on where notifications are unavailable warn',
      (tester) async {
    final scheduler = FakeReminderScheduler(isAvailable: false);
    await openSettings(tester, scheduler,
        saved: {'reminderQuoteEnabled': true});

    expect(find.text(remindersUnavailableMessage), findsOneWidget);
    expect(scheduler.enabledChecks, 0);
  });

  testWidgets('dark mode switch changes the theme', (tester) async {
    await openSettings(tester, FakeReminderScheduler());
    expect(isOn(tester, 'Dark mode'), isFalse);

    await tester.tap(switchTile('Dark mode'));
    await tester.pumpAndSettle();

    expect(isOn(tester, 'Dark mode'), isTrue);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('isDarkMode'), isTrue);
  });
}
