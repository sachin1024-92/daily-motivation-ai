import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/theme/app_theme.dart';

import 'demo_state.dart';
import 'shots.dart';

export 'demo_state.dart';
export 'shots.dart';

/// Helpers for testing one screen at a time.
///
/// The screen under test gets the real state and themes, but pages it opens
/// are replaced by stubs and recorded in [openedRoutes]. That keeps a test
/// from compiling (and depending on) every other screen in the app. Tests of
/// the whole app, with real navigation, use `full_app.dart` instead.

/// One way of looking at a screen.
class ScreenVariant {
  const ScreenVariant(this.name, this.theme, this.size, this.textScale);

  /// Suffix for screenshot names: "light", "dark" or "small".
  final String name;
  final ThemeMode theme;
  final Size size;
  final double textScale;
}

/// The three looks every screen must survive: light and dark on a current
/// phone, and a small phone with enlarged text (which is where overflows
/// show up).
const List<ScreenVariant> kScreenVariants = <ScreenVariant>[
  ScreenVariant('light', ThemeMode.light, kPhone, 1.0),
  ScreenVariant('dark', ThemeMode.dark, kPhone, 1.0),
  ScreenVariant('small', ThemeMode.light, kSmallPhone, 1.3),
];

/// Declares [body] once per entry of [kScreenVariants].
///
/// A layout overflow or any other exception fails the test. Inside [body]
/// call [pumpScreen] with `theme: v.theme`, then
/// `shot(tester, 'name_${v.name}')`.
void testScreen(
  String description,
  Future<void> Function(WidgetTester tester, ScreenVariant v) body, {
  List<ScreenVariant> variants = kScreenVariants,
}) {
  for (final ScreenVariant v in variants) {
    testShot(
      '$description (${v.name})',
      (WidgetTester tester) => body(tester, v),
      size: v.size,
      textScale: v.textScale,
    );
  }
}

/// Names of the routes the screen under test has opened since the last
/// [pumpScreen], in order (see `Routes` in `lib/core/nav.dart`).
final List<String> openedRoutes = <String>[];

/// Pumps a single [screen] with live state and themes. Returns the state so
/// the test can inspect or change it.
///
/// `context.open(route)` pushes a stub page showing the route name and adds
/// the name to [openedRoutes]; `tester.pageBack()` returns from it.
Future<AppState> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  AppState? state,
  ThemeMode theme = ThemeMode.light,
}) async {
  final appState = state ?? newDemoState();
  appState.themeMode = theme;
  openedRoutes.clear();
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotBoundaryKey,
      child: AppScope(
        state: appState,
        child: ListenableBuilder(
          listenable: appState,
          builder: (BuildContext context, Widget? child) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PgTheme.light(),
              darkTheme: PgTheme.dark(),
              themeMode: appState.themeMode,
              home: screen,
              onGenerateRoute: _stubRoute,
            );
          },
        ),
      ),
    ),
  );
  await tester.pump();
  return appState;
}

Route<dynamic> _stubRoute(RouteSettings settings) {
  final name = settings.name ?? '';
  openedRoutes.add(name);
  return MaterialPageRoute<void>(
    settings: settings,
    builder: (BuildContext context) => StubPage(name),
  );
}

/// Stands in for a page the screen under test navigated to.
class StubPage extends StatelessWidget {
  const StubPage(this.route, {super.key});

  final String route;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('Opened $route')),
    );
  }
}
