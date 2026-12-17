import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/main.dart';
import 'package:momentum/providers/focus_provider.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/screens/ai_chat_screen.dart';
import 'package:momentum/services/home_widget_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('App starts and shows navigation', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: MomentumApp(),
      ),
    );

    // Verify that the bottom navigation is present
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    // Verify the four tabs exist by their labels
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('AI Chat'), findsOneWidget);
  });

  testWidgets('a chat is still there after a visit to another tab',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: MomentumApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AI Chat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'help with my habit');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'half a thought');
    expect(find.text('help with my habit'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    // Only the tab in front is on screen.
    expect(find.text('help with my habit'), findsNothing);

    await tester.tap(find.text('AI Chat'));
    await tester.pumpAndSettle();
    expect(find.text('help with my habit'), findsOneWidget);
    expect(find.textContaining('Amazing work on your habits'), findsOneWidget);
    expect(find.text('half a thought'), findsOneWidget);
  });

  testWidgets('a focus session from before a restart is counted on return, '
      'without the Focus tab being opened', (WidgetTester tester) async {
    final started = DateTime(2026, 12, 12, 10);
    SharedPreferences.setMockInitialValues({
      'focusMinutes': 25,
      'focusEndsAt':
          started.add(const Duration(minutes: 25)).millisecondsSinceEpoch,
    });
    var now = started.add(const Duration(minutes: 5));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        focusClockProvider.overrideWithValue(() => now),
        habitsClockProvider.overrideWithValue(() => now),
      ],
      child: const MomentumApp(),
    ));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(MainNavigation)));
    expect(container.read(focusProvider).isRunning, isTrue);

    // The phone sleeps past the end: the clock moves, the app's timer
    // does not. Then the person comes back, to the Home tab.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = started.add(const Duration(minutes: 45));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(container.read(focusProvider).isRunning, isFalse);
    expect(container.read(focusProvider).completedOn(now), 1);
  });

  testWidgets('Momentum Pro is checked again on return to the app',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FakeProStore(owned: true);
    await tester.pumpWidget(ProviderScope(
      overrides: [proStoreProvider.overrideWithValue(store)],
      child: const MomentumApp(),
    ));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(MainNavigation)));
    expect(container.read(proProvider), isTrue);
    final asked = store.restores;

    // The subscription ends while the app waits in the background.
    store.owned = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(store.restores, asked + 1);
    expect(container.read(proProvider), isFalse);
  });

  testWidgets('the home screen widget follows the habits',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2030, 1, 1, 9);
    final bridge = FakeHomeWidgetBridge();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        homeWidgetBridgeProvider.overrideWithValue(bridge),
        habitsClockProvider.overrideWithValue(() => now),
      ],
      child: const MomentumApp(),
    ));
    await tester.pumpAndSettle();
    expect(bridge.snapshots.last.day, '2030-01-01');
    expect(bridge.snapshots.last.habitsLine, '0/3 habits today');

    final container =
        ProviderScope.containerOf(tester.element(find.byType(MainNavigation)));
    await container.read(habitsProvider.notifier).toggleHabit('1');
    await tester.pumpAndSettle();
    expect(bridge.snapshots.last.habitsLine, '1/3 habits today');
    expect(bridge.snapshots.last.streakLine, 'Best streak: 1 day 🔥');
  });

  testWidgets(
      'the home screen widget is brought up to date on return to the app',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    var now = DateTime(2030, 1, 1, 9);
    final bridge = FakeHomeWidgetBridge();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        homeWidgetBridgeProvider.overrideWithValue(bridge),
        habitsClockProvider.overrideWithValue(() => now),
      ],
      child: const MomentumApp(),
    ));
    await tester.pumpAndSettle();
    expect(bridge.snapshots.last.day, '2030-01-01');
    expect(bridge.snapshots.last.quotes.keys.last, '2030-01-14');
    final given = bridge.snapshots.length;

    // The next morning. Nothing was ticked, so no habit has changed.
    now = DateTime(2030, 1, 2, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(bridge.snapshots.length, given + 1);
    expect(bridge.snapshots.last.day, '2030-01-02');
    expect(bridge.snapshots.last.quotes.keys.last, '2030-01-15');
  });

  testWidgets('a tab is not built until it is first opened',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: MomentumApp()));
    await tester.pumpAndSettle();
    expect(find.byType(AIChatScreen, skipOffstage: false), findsNothing);

    await tester.tap(find.text('AI Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(AIChatScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(AIChatScreen), findsNothing);
  });
}
