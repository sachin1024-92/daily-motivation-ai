import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/main.dart';
import 'package:momentum/providers/app_info_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/screens/settings_screen.dart';
import 'package:momentum/services/reminder_planner.dart';

import 'support/fake_reminder_scheduler.dart';

// The tests run in English.
final _en = lookupAppLocalizations(const Locale('en'));
final permissionDeniedMessage = _en.permissionDenied(Brand.appName);
final remindersUnavailableMessage = _en.remindersUnavailable;
String linkFailedMessage(String url) => _en.linkFailed(url);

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
    List<Override> overrides = const [],
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderClockProvider.overrideWithValue(() => now),
        ...overrides,
      ],
      child: const MomentumApp(),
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

  group('on a phone set to dark', () {
    void darkPhone(WidgetTester tester) {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }

    ThemeMode? themeMode(WidgetTester tester) =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;

    testWidgets('the app is dark until the user chooses otherwise',
        (tester) async {
      darkPhone(tester);
      await openSettings(tester, FakeReminderScheduler());

      expect(themeMode(tester), ThemeMode.system);
      expect(Theme.of(tester.element(find.text('Dark mode'))).brightness,
          Brightness.dark);
      expect(isOn(tester, 'Dark mode'), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('isDarkMode'), isFalse);
    });

    testWidgets('turning the switch off chooses light', (tester) async {
      darkPhone(tester);
      await openSettings(tester, FakeReminderScheduler());

      await tester.tap(switchTile('Dark mode'));
      await tester.pumpAndSettle();

      expect(isOn(tester, 'Dark mode'), isFalse);
      expect(themeMode(tester), ThemeMode.light);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('isDarkMode'), isFalse);
    });

    testWidgets('the shortcut on Home switches from what is on screen',
        (tester) async {
      darkPhone(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const ProviderScope(child: MomentumApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Dark mode'));
      await tester.pumpAndSettle();

      expect(themeMode(tester), ThemeMode.light);
    });

    testWidgets('a saved choice of light is kept', (tester) async {
      darkPhone(tester);
      await openSettings(tester, FakeReminderScheduler(),
          saved: {'isDarkMode': false});

      expect(themeMode(tester), ThemeMode.light);
      expect(isOn(tester, 'Dark mode'), isFalse);
    });
  });

  group('About', () {
    late List<Uri> opened;
    late bool browserOpens;

    setUp(() {
      opened = [];
      browserOpens = true;
      PackageInfo.setMockInitialValues(
        appName: Brand.appName,
        packageName: Brand.applicationId,
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
    });

    /// Opens Settings with links recorded instead of opened, and scrolls
    /// down to the About section.
    Future<void> openAbout(WidgetTester tester) async {
      await openSettings(tester, FakeReminderScheduler(), overrides: [
        linkOpenerProvider.overrideWithValue((url) async {
          opened.add(url);
          return browserOpens;
        }),
      ]);
      await tester.scrollUntilVisible(
        find.text('Terms of use'),
        100,
        scrollable: find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the app name, version and policy links',
        (tester) async {
      await openAbout(tester);

      expect(find.text('About'), findsOneWidget);
      expect(find.widgetWithText(ListTile, Brand.appName), findsOneWidget);
      expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Privacy policy'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Terms of use'), findsOneWidget);
      expect(opened, isEmpty);
    });

    testWidgets('privacy policy and terms open the website pages',
        (tester) async {
      await openAbout(tester);

      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terms of use'));
      await tester.pumpAndSettle();

      expect(opened, [
        Uri.parse('https://sachin1024-92.github.io/momentum/privacy.html'),
        Uri.parse('https://sachin1024-92.github.io/momentum/terms.html'),
      ]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says where the page is when no browser opens it',
        (tester) async {
      browserOpens = false;
      await openAbout(tester);

      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();

      expect(opened, [Uri.parse(Brand.privacyUrl)]);
      expect(find.text(linkFailedMessage(Brand.privacyUrl)), findsOneWidget);
    });
  });
}
