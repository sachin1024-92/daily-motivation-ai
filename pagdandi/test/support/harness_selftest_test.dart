import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/nav.dart';
import 'package:pagdandi/features/shell/app_shell.dart';

import 'app_harness.dart';
import 'full_app.dart';

void main() {
  testScreen('the app frame opens on the shell', (tester, v) async {
    await pumpApp(tester, theme: v.theme);
    await settle(tester, 300);
    expect(find.byType(AppShell), findsOneWidget);
    await shot(tester, 'selftest_${v.name}');
  });

  testShot('a deep link opens its page above the shell', (tester) async {
    await pumpApp(tester, route: Routes.settings);
    await settle(tester, 400);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isTrue);
  });

  testShot('a single screen opens stub pages and records them', (tester) async {
    final state = await pumpScreen(
      tester,
      Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => context.open(Routes.tour('kalsubai')),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
      theme: ThemeMode.dark,
    );
    expect(state.themeMode, ThemeMode.dark);
    await tester.tap(find.text('Open'));
    await settle(tester, 400);
    expect(openedRoutes, <String>['/tour/kalsubai']);
    expect(find.byType(StubPage), findsOneWidget);
    await tester.pageBack();
    await settle(tester, 400);
    expect(find.text('Open'), findsOneWidget);
  });
}
