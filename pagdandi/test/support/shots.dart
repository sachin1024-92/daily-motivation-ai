import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Screenshot support for widget tests.
///
/// Tests written with [testShot] always run as smoke tests: they pump the
/// widget and fail on exceptions or overflow. When the environment variable
/// `PG_SHOTS=1` is set they also write PNGs to `build/shots/`, rendered with
/// the app's real fonts and icons:
///
///     PG_SHOTS=1 flutter test test/shots
///
/// Nothing is compared against stored images, so the tests cannot go stale.

/// A current mid-size Android phone, in logical pixels.
const Size kPhone = Size(412, 892);

/// A small, old phone. Layouts must not overflow here.
const Size kSmallPhone = Size(360, 640);

/// Pixel ratio of the written PNGs.
const double kShotPixelRatio = 2.0;

/// Whether this run writes PNG files.
final bool shotsEnabled = Platform.environment['PG_SHOTS'] == '1';

/// Key of the repaint boundary that [shot] captures. [pumpBare] installs it.
final GlobalKey shotBoundaryKey = GlobalKey(debugLabel: 'shot-boundary');

bool _fontsLoaded = false;

/// Loads every font in the asset bundle (the app fonts and Material Icons) so
/// tests draw real glyphs instead of the placeholder test font.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final dynamic entry in manifest) {
    final loader = FontLoader(entry['family'] as String);
    for (final dynamic font in entry['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// Declares a widget test that renders at [size] with real fonts and real
/// shadows, ready for [shot].
void testShot(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  Size size = kPhone,
  double textScale = 1.0,
}) {
  testWidgets(description, (WidgetTester tester) async {
    await tester.runAsync(loadAppFonts);
    tester.view.devicePixelRatio = kShotPixelRatio;
    tester.view.physicalSize = size * kShotPixelRatio;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    // Tests replace shadows with flat outlines by default; draw the real thing.
    debugDisableShadows = false;
    try {
      await body(tester);
    } finally {
      debugDisableShadows = true;
    }
  });
}

/// Pumps [child] on its own, without the app shell, inside the boundary that
/// [shot] captures. Use this for painters and single components.
Future<void> pumpBare(
  WidgetTester tester,
  Widget child, {
  Color background = const Color(0xFFFAF6EE),
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotBoundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Material(color: background, child: child),
      ),
    ),
  );
  await tester.pump();
}

/// Advances time in a few steps so entrance animations finish. Unlike
/// `pumpAndSettle` this returns even when something animates forever.
Future<void> settle(WidgetTester tester, [int milliseconds = 900]) async {
  const step = 100;
  for (var elapsed = 0; elapsed < milliseconds; elapsed += step) {
    await tester.pump(const Duration(milliseconds: step));
  }
}

/// Writes what is on screen to `build/shots/<name>.png` when `PG_SHOTS=1`.
/// Does nothing otherwise.
Future<void> shot(WidgetTester tester, String name) async {
  if (!shotsEnabled) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(shotBoundaryKey),
  );
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: kShotPixelRatio);
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    final file = File('build/shots/$name.png');
    file.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}
