import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/config/brand_colors.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_delegates.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/on_device_ai_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/screens/focus_screen.dart';
import 'package:momentum/screens/habits_screen.dart';
import 'package:momentum/screens/home_screen.dart';
import 'package:momentum/screens/pro_screen.dart';
import 'package:momentum/services/pro_store.dart';
import 'package:momentum/services/reminder_planner.dart';
import 'package:momentum/services/reminder_scheduler.dart';
import 'package:momentum/services/share_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

Widget app(Widget home, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

/// A phone that asks before allowing notifications. Like the real plugin,
/// it refuses a second request made while the question is still open.
class _AskingScheduler implements ReminderScheduler {
  bool granted = false;
  int questions = 0;
  Completer<bool>? _question;

  @override
  bool get isAvailable => true;

  @override
  Future<bool> notificationsEnabled() async => granted;

  @override
  Future<bool> requestPermission() {
    if (_question != null) return Future.value(false);
    questions++;
    return (_question = Completer<bool>()).future;
  }

  void answer(bool allow) {
    granted = allow;
    _question!.complete(allow);
    _question = null;
  }

  @override
  Future<void> reschedule(List<PlannedReminder> reminders) async {}

  @override
  Future<void> dismiss(int id) async {}
}

String _today() {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${now.year}-${two(now.month)}-${two(now.day)}';
}

void main() {
  group('Home', () {
    testWidgets('shows real progress, not made-up numbers', (tester) async {
      final today = _today();
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Run","description":"","streak":6,'
            '"completedToday":true,"lastCompleted":"$today"},'
            '{"id":"2","title":"Read","description":"","streak":0,'
            '"completedToday":false,"lastCompleted":null}]',
        'focusDoneDay': today,
        'focusDoneCount': 2,
      });
      await tester.pumpWidget(app(const HomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('6 🔥'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Next: Read'), findsOneWidget);
      expect(find.text('87%'), findsNothing);

      final quote = quoteForDay(defaultQuotes, DateTime.now());
      expect(find.text(quote.text), findsOneWidget);
      expect(find.text('— ${quote.author}'), findsOneWidget);
    });

    testWidgets('the greeting moves on at noon while Home stays open',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 12, 14, 11, 59, 30);
      await tester.pumpWidget(app(const HomeScreen(),
          overrides: [habitsClockProvider.overrideWithValue(() => now)]));
      await tester.pumpAndSettle();
      expect(find.text('Good morning'), findsOneWidget);

      now = DateTime(2026, 12, 14, 12, 0, 2);
      await tester.pump(const Duration(seconds: 32));
      expect(find.text('Good afternoon'), findsOneWidget);

      // And again at 17:00, without anything else changing.
      now = DateTime(2026, 12, 14, 17, 0, 2);
      await tester.pump(const Duration(hours: 5));
      expect(find.text('Good evening'), findsOneWidget);
    });

    testWidgets('back in the app the next day, Home shows the new day',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 12, 14, 21);
      await tester.pumpWidget(app(const HomeScreen(),
          overrides: [habitsClockProvider.overrideWithValue(() => now)]));
      await tester.pumpAndSettle();
      final monday = quoteForDay(defaultQuotes, now);
      expect(find.text(monday.text), findsOneWidget);
      expect(find.text('Good evening'), findsOneWidget);

      now = DateTime(2026, 12, 15, 8);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      final tuesday = quoteForDay(defaultQuotes, now);
      expect(tuesday.text, isNot(monday.text));
      expect(find.text(tuesday.text), findsOneWidget);
      expect(find.text('Good morning'), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
          'every line of the quote card is readable in the ${brightness.name} '
          'theme', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(MaterialApp(
          // The app's own colours, as in MomentumApp.
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
                seedColor: brandSeed, brightness: brightness),
            useMaterial3: true,
          ),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: QuoteCard(
                label: 'Quote of the day',
                text: 'Everywhere means nowhere.',
                author: 'Seneca',
                source: 'Letters to Lucilius, Letter 2',
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();

        // The small print too: the label on top and the source line.
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }

    testWidgets('sharing sends the quote with the store link', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final share = FakeShareService();
      await tester.pumpWidget(app(const HomeScreen(),
          overrides: [shareServiceProvider.overrideWithValue(share)]));
      await tester.pumpAndSettle();

      // Drawing the picture needs real time, which widget tests fake.
      await tester.runAsync(() async {
        await tester.tap(find.text('Share quote'));
        for (var i = 0; i < 50 && share.texts.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();

      final quote = quoteForDay(defaultQuotes, DateTime.now());
      expect(share.texts.single, contains(quote.text));
      expect(share.texts.single, contains(quote.author));
      expect(share.texts.single, endsWith(Brand.playStoreUrl));
      // PNG files start with these bytes.
      expect(share.images.single?.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    testWidgets('the shared picture has no see-through corners',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final share = FakeShareService();
      await tester.pumpWidget(app(const HomeScreen(),
          overrides: [shareServiceProvider.overrideWithValue(share)]));
      await tester.pumpAndSettle();

      late int width;
      late int height;
      late List<int> pixels;
      await tester.runAsync(() async {
        await tester.tap(find.text('Share quote'));
        for (var i = 0; i < 50 && share.texts.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        final codec = await ui.instantiateImageCodec(share.images.single!);
        final image = (await codec.getNextFrame()).image;
        width = image.width;
        height = image.height;
        pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
            .buffer
            .asUint8List();
        image.dispose();
      });
      await tester.pumpAndSettle();

      // How solid the picture is at a point: 255 is fully solid.
      int solid(int x, int y) => pixels[(y * width + x) * 4 + 3];
      expect(solid(0, 0), 255);
      expect(solid(width - 1, 0), 255);
      expect(solid(0, height - 1), 255);
      expect(solid(width - 1, height - 1), 255);
      expect(solid(width ~/ 2, height ~/ 2), 255);
    });

    testWidgets('says so when the share sheet cannot open', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final share = FakeShareService()..succeeds = false;
      await tester.pumpWidget(app(const HomeScreen(),
          overrides: [shareServiceProvider.overrideWithValue(share)]));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Share quote'));
        for (var i = 0; i < 50 && share.texts.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      expect(find.text("Couldn't open sharing."), findsOneWidget);
    });
  });

  group('Habits', () {
    testWidgets('a streak of two or more can be shared', (tester) async {
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Run","description":"","streak":6,'
            '"completedToday":true,"lastCompleted":"${_today()}"},'
            '{"id":"2","title":"Read","description":"","streak":1,'
            '"completedToday":true,"lastCompleted":"${_today()}"}]',
      });
      final share = FakeShareService();
      await tester.pumpWidget(app(const HabitsScreen(),
          overrides: [shareServiceProvider.overrideWithValue(share)]));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Share streak'), findsOneWidget);
      await tester.tap(find.byTooltip('Share streak'));
      await tester.pumpAndSettle();
      expect(share.texts.single, contains('6-day streak with "Run"'));
      expect(share.texts.single, endsWith(Brand.playStoreUrl));
      expect(share.images.single, isNull);
    });

    testWidgets('a habit swiped away by accident can be brought back',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Run","description":"","streak":2,'
            '"completedToday":true,"lastCompleted":"${_today()}"},'
            '{"id":"2","title":"Read","description":"","streak":60,'
            '"completedToday":true,"lastCompleted":"${_today()}"},'
            '{"id":"3","title":"Walk","description":"","streak":0,'
            '"completedToday":false,"lastCompleted":null}]',
      });
      await tester.pumpWidget(app(const HabitsScreen()));
      await tester.pumpAndSettle();
      Future<String> saved() async =>
          (await SharedPreferences.getInstance()).getString('habits')!;

      // A short, quick flick to the left: far less than half the row.
      await tester.fling(find.text('Read'), const Offset(-60, 0), 1200);
      await tester.pumpAndSettle();
      expect(find.text('Read'), findsNothing);
      expect(await saved(), isNot(contains('Read')));
      expect(find.text('"Read" deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('60 🔥'), findsOneWidget);
      // Back between the other two, on screen and in what is saved.
      final rows = [
        for (final title in ['Run', 'Read', 'Walk'])
          tester.getTopLeft(find.text(title)).dy,
      ];
      expect(rows, orderedEquals([...rows]..sort()));
      expect(await saved(), matches(RegExp('Run.*Read.*"streak":60.*Walk')));
    });

    testWidgets('the offer to bring a habit back goes away by itself',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Run","description":"","streak":2,'
            '"completedToday":true,"lastCompleted":"${_today()}"}]',
      });
      await tester.pumpWidget(app(const HabitsScreen()));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Run'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      expect(find.text('Run'), findsNothing);
      expect(find.text('No habits yet. Tap + to add one.'), findsOneWidget);
    });

    for (final phone in [
      // Screen, keyboard height, text size setting.
      (const Size(360, 640), 280.0, 1.3),
      (const Size(360, 800), 300.0, 2.0),
      // On its side.
      (const Size(800, 360), 200.0, 1.0),
    ]) {
      testWidgets(
          'a habit can be added with the keyboard open on a '
          '${phone.$1.width.round()} x ${phone.$1.height.round()} screen at '
          'text size ${phone.$3}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = phone.$1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({'habits': '[]'});
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(phone.$3)),
              child: child!,
            ),
            home: const HabitsScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        // The keyboard comes up. Anything that no longer fits fails the
        // test as a layout overflow.
        tester.view.viewInsets = FakeViewPadding(bottom: phone.$2);
        await tester.pumpAndSettle();
        final keyboardTop = phone.$1.height - phone.$2;
        expect(tester.getRect(find.text('Add')).bottom,
            lessThanOrEqualTo(keyboardTop));

        await tester.enterText(find.byType(TextField).first, 'Stretch');
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();
        expect(find.text('Stretch'), findsOneWidget);
      });
    }

    testWidgets('everything that can be tapped has a name for screen readers',
        (tester) async {
      final semantics = tester.ensureSemantics();
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Run","description":"","streak":6,'
            '"completedToday":true,"lastCompleted":"${_today()}"},'
            '{"id":"2","title":"Read","description":"A chapter","streak":0,'
            '"completedToday":false,"lastCompleted":null}]',
      });
      await tester.pumpWidget(app(const HabitsScreen()));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // The tick box of a habit carries the habit's name.
      expect(
          tester.getSemantics(find.byType(Checkbox).first),
          isSemantics(
              label: 'Run', hasCheckedState: true, isChecked: true));
      semantics.dispose();
    });

    testWidgets('an empty list explains how to add a habit', (tester) async {
      SharedPreferences.setMockInitialValues({'habits': '[]'});
      await tester.pumpWidget(app(const HabitsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('No habits yet. Tap + to add one.'), findsOneWidget);
    });
  });

  group('Focus', () {
    testWidgets('start, pause, resume and reset', (tester) async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 12, 12, 10);
      final notifications = FakeFocusNotifications();
      await tester.pumpWidget(app(const FocusScreen(), overrides: [
        focusClockProvider.overrideWithValue(() => now),
        focusNotificationsProvider.overrideWithValue(notifications),
      ]));
      await tester.pumpAndSettle();
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('Ready to begin?'), findsOneWidget);

      await tester.tap(find.text('Start 25 min'));
      await tester.pump();
      expect(find.text('Stay focused...'), findsOneWidget);
      expect(notifications.shown, hasLength(1));
      expect(notifications.texts.single.title, 'Focus session');

      now = now.add(const Duration(minutes: 1, seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('23:30'), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      now = now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('23:30'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('Sessions today: 0'), findsOneWidget);
    });

    testWidgets('"Sessions today" starts again on return the next morning',
        (tester) async {
      SharedPreferences.setMockInitialValues(
          {'focusDoneDay': '2026-12-12', 'focusDoneCount': 3});
      var now = DateTime(2026, 12, 12, 22);
      await tester.pumpWidget(app(const FocusScreen(),
          overrides: [focusClockProvider.overrideWithValue(() => now)]));
      await tester.pumpAndSettle();
      expect(find.text('Sessions today: 3'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      now = DateTime(2026, 12, 13, 8);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(find.text('Sessions today: 0'), findsOneWidget);
    });

    testWidgets('"Sessions today" starts again at midnight on an open screen',
        (tester) async {
      SharedPreferences.setMockInitialValues(
          {'focusDoneDay': '2026-12-12', 'focusDoneCount': 3});
      var now = DateTime(2026, 12, 12, 23, 59, 30);
      await tester.pumpWidget(app(const FocusScreen(),
          overrides: [focusClockProvider.overrideWithValue(() => now)]));
      await tester.pumpAndSettle();
      expect(find.text('Sessions today: 3'), findsOneWidget);

      now = DateTime(2026, 12, 13, 0, 0, 2);
      await tester.pump(const Duration(seconds: 32));
      expect(find.text('Sessions today: 0'), findsOneWidget);
    });

    testWidgets('a session that ran out while the phone slept is counted '
        'on return', (tester) async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 12, 12, 10);
      final notifications = FakeFocusNotifications();
      await tester.pumpWidget(app(const FocusScreen(), overrides: [
        focusClockProvider.overrideWithValue(() => now),
        focusNotificationsProvider.overrideWithValue(notifications),
      ]));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start 25 min'));
      await tester.pump();

      // Asleep: the clock moves on, the app's own timers do not.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 40));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(find.text('Sessions today: 1'), findsOneWidget);
      expect(find.text('Start 25 min'), findsOneWidget);
      expect(notifications.done, isEmpty);
    });

    testWidgets('a second tap on Start while the permission question is open '
        'does not start the session early', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 12, 12, 10);
      final scheduler = _AskingScheduler();
      final notifications = FakeFocusNotifications();
      await tester.pumpWidget(app(const FocusScreen(), overrides: [
        focusClockProvider.overrideWithValue(() => now),
        focusNotificationsProvider.overrideWithValue(notifications),
        reminderSchedulerProvider.overrideWithValue(scheduler),
      ]));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start 25 min'));
      await tester.tap(find.text('Start 25 min'));
      await tester.pump();
      // Still waiting for the answer: started without it, the session
      // would have no notification.
      expect(scheduler.questions, 1);
      expect(find.text('Ready to begin?'), findsOneWidget);
      expect(notifications.shown, isEmpty);

      scheduler.answer(true);
      await tester.pump();
      await tester.pump();
      expect(find.text('Stay focused...'), findsOneWidget);
      expect(notifications.shown, hasLength(1));

      // The guard is released: after a reset, Start works again.
      await tester.tap(find.text('Reset'));
      await tester.pump();
      await tester.tap(find.text('Start 25 min'));
      await tester.pump();
      expect(notifications.shown, hasLength(2));
    });

    testWidgets('a shorter session can be chosen', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(const FocusScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15 min'));
      await tester.pumpAndSettle();
      expect(find.text('15:00'), findsOneWidget);
      expect(find.text('Start 15 min'), findsOneWidget);
    });
  });

  group('Chat', () {
    testWidgets('labels on-device replies and keeps them on the phone',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final model = FakeOnDeviceAi(answer: 'One small step: open the book.');
      await tester.pumpWidget(app(const AIChatScreen(),
          overrides: [onDeviceAiProvider.overrideWithValue(model)]));
      await tester.pumpAndSettle();
      expect(find.text('On-device AI'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'I keep skipping reading');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(find.text('One small step: open the book.'), findsOneWidget);
      expect(model.prompts.single, contains('I keep skipping reading'));
    });

    testWidgets('a crisis message gets the support message', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final model = FakeOnDeviceAi(answer: 'model words');
      await tester.pumpWidget(app(const AIChatScreen(),
          overrides: [onDeviceAiProvider.overrideWithValue(model)]));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'i want to die');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('14416'), findsOneWidget);
      expect(model.prompts, isEmpty);
    });

    testWidgets('says AI replies can be wrong', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(const AIChatScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('AI replies can be wrong'), findsOneWidget);
    });
  });

  group('Momentum Pro', () {
    const plans = [
      ProOffer(id: 'momentum_pro#0', price: '₹99.00', billingPeriod: 'P1M'),
      ProOffer(id: 'momentum_pro#1', price: '₹799.00', billingPeriod: 'P1Y'),
    ];

    testWidgets('lists the plans, with the renewal terms, and buys one',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: false, plans: plans);
      await tester.pumpWidget(app(const ProScreen(),
          overrides: [proStoreProvider.overrideWithValue(store)]));
      await tester.pumpAndSettle();

      expect(find.text('₹99.00 / month'), findsOneWidget);
      expect(find.text('₹799.00 / year'), findsOneWidget);
      expect(find.textContaining('renews automatically'), findsOneWidget);

      await tester.tap(find.text('₹799.00 / year'));
      await tester.pumpAndSettle();
      expect(store.bought, ['momentum_pro#1']);

      store.emit(true);
      await tester.pumpAndSettle();
      expect(find.text("You're on Momentum Pro. Thank you!"), findsOneWidget);
      expect(find.text('Manage subscription'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);
    });

    testWidgets('plans that could not be loaded are asked for again the '
        'next time the screen is opened', (tester) async {
      SharedPreferences.setMockInitialValues({});
      // No network, or Google Play busy: no plans come back.
      final store = FakeProStore(owned: false);
      await tester.pumpWidget(app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProScreen())),
            child: const Text('open'),
          ),
        ),
        overrides: [proStoreProvider.overrideWithValue(store)],
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text("Momentum Pro isn't available on this device yet."),
          findsOneWidget);

      // Later the plans can be loaded; the person opens the screen again.
      store.plans = plans;
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('₹99.00 / month'), findsOneWidget);
      expect(find.text('₹799.00 / year'), findsOneWidget);
    });

    testWidgets('says so where nothing is on sale', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(const ProScreen()));
      await tester.pumpAndSettle();
      expect(find.text("Momentum Pro isn't available on this device yet."),
          findsOneWidget);
    });

    testWidgets('restore reports when there is nothing to restore',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: false, plans: plans);
      await tester.pumpWidget(app(const ProScreen(),
          overrides: [proStoreProvider.overrideWithValue(store)]));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore purchase'));
      await tester.pumpAndSettle();
      expect(
          find.text('No active subscription found for this Google account.'),
          findsOneWidget);
    });
  });
}
