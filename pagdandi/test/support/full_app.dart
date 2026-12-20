import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/app.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/nav.dart';

import 'demo_state.dart';
import 'shots.dart';

export 'demo_state.dart';
export 'shots.dart';

/// Pumps the whole app, with every real screen and real navigation, opened on
/// the page named [route] (see `Routes`). Returns the state.
///
/// Only end-to-end tests use this. A test of a single screen should use
/// `pumpScreen` from `app_harness.dart`, which does not pull in the rest of
/// the app.
Future<AppState> pumpApp(
  WidgetTester tester, {
  String route = Routes.shell,
  AppState? state,
  ThemeMode theme = ThemeMode.light,
}) async {
  final appState = state ?? newDemoState();
  appState.themeMode = theme;
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotBoundaryKey,
      child: PagdandiApp(state: appState, initialRoute: route),
    ),
  );
  await tester.pump();
  return appState;
}
