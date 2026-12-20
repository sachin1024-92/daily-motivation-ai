import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/map/ground_layer.dart';
import 'package:pagdandi/widgets/map/map_pins.dart';
import 'package:pagdandi/widgets/topo_map.dart';

/// Forested hills with a small lake.
const TerrainSpec hills = TerrainSpec(
  seed: 31,
  roughness: 0.3,
  forest: 0.6,
  waterLevel: 0.12,
  landforms: <Landform>[Landform(0.5, 0.45, radius: 0.22, height: 0.25)],
);

const RouteSpec walk = RouteSpec(
  terrain: hills,
  points: <Offset>[
    Offset(0.22, 0.7),
    Offset(0.3, 0.58),
    Offset(0.38, 0.52),
    Offset(0.47, 0.42),
    Offset(0.58, 0.38),
    Offset(0.7, 0.3),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 8.5,
  minAlt: 400,
  maxAlt: 780,
);

final RouteGeometry route = RouteGeometry.of(walk);

/// A second route on the same hills, somewhere else.
final RouteGeometry elsewhere = RouteGeometry.of(
  const RouteSpec(
    terrain: hills,
    points: <Offset>[Offset(0.6, 0.75), Offset(0.75, 0.8), Offset(0.9, 0.65)],
    kind: RouteKind.pointToPoint,
    distanceKm: 5,
    minAlt: 300,
    maxAlt: 500,
  ),
);

/// Rugged ground without water.
const TerrainSpec ridges = TerrainSpec(seed: 77, roughness: 0.7, forest: 0.3);

final GlobalKey boundaryKey = GlobalKey();

/// [map] inside a repaint boundary that [capture] can read back.
Widget captured(Widget map) => RepaintBoundary(key: boundaryKey, child: map);

/// The RGBA pixels of what [captured] shows.
Future<Uint8List> capture(WidgetTester tester) async {
  final RenderRepaintBoundary boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(boundaryKey),
  );
  late Uint8List bytes;
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage();
    final ByteData? data = await image.toByteData();
    image.dispose();
    bytes = data!.buffer.asUint8List();
  });
  return bytes;
}

/// How many pixels are exactly [color]: bare ground, where no layer drew.
int pixelsOf(Uint8List rgba, Color color) {
  final int r = (color.r * 255).round();
  final int g = (color.g * 255).round();
  final int b = (color.b * 255).round();
  int n = 0;
  for (int i = 0; i < rgba.length; i += 4) {
    if (rgba[i] == r && rgba[i + 1] == g && rgba[i + 2] == b) n++;
  }
  return n;
}

/// Which of the map's painters must paint in the coming frame.
List<String> dirtyPainters(WidgetTester tester) => <String>[
  for (final RenderCustomPaint r in tester.renderObjectList<RenderCustomPaint>(
    find.descendant(of: find.byType(TopoMap), matching: find.byType(CustomPaint)),
  ))
    if (r.debugNeedsPaint) '${r.painter.runtimeType}',
];

MapPin startPin() =>
    MapPin(id: 'start', position: route.points.first, kind: MapPinKind.start);

MapPin lookout() => MapPin(
  id: 'lookout',
  position: route.pointAt(0.55),
  icon: HighlightKind.viewpoint.icon,
  label: 'Lookout',
);

/// Pumps [child] in a box of [size] at the top-left of the screen, so the
/// map's local pixels are also global ones.
Future<void> pumpMap(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(400, 560),
  bool dark = false,
  UnitSystem units = UnitSystem.metric,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? PgTheme.dark() : PgTheme.light(),
      home: AppScope(
        state: AppState()..units = units,
        child: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(size: size, child: child),
          ),
        ),
      ),
    ),
  );
}

/// Lets flights, flings and the settle timer run their course.
Future<void> wait(WidgetTester tester, [int milliseconds = 800]) async {
  for (int t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('TopoMap', () {
    for (final bool dark in <bool>[false, true]) {
      for (final MapDetail detail in MapDetail.values) {
        testWidgets(
          'builds in ${dark ? 'dark' : 'light'} with ${detail.name} detail',
          (WidgetTester tester) async {
            await pumpMap(
              tester,
              TopoMap(
                terrain: hills,
                routes: <MapRoute>[MapRoute(route, progress: 0.3)],
                pins: <MapPin>[startPin(), lookout()],
                marker: 0.6,
                detail: detail,
                showScale: true,
              ),
              dark: dark,
            );
            await wait(tester, 300);
            expect(tester.takeException(), isNull);
            expect(
              find.text('Illustrative map · not for navigation'),
              findsOneWidget,
            );
            expect(find.byType(CustomPaint), findsWidgets);
          },
        );
      }
    }

    testWidgets('frames the route inside the padding on the first frame', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      const Size size = Size(360, 580);
      const EdgeInsets pad = EdgeInsets.fromLTRB(20, 96, 28, 170);
      final Rect inner = pad.deflateRect(Offset.zero & size);
      for (final bool furniture in <bool>[false, true]) {
        await pumpMap(
          tester,
          TopoMap(
            key: ValueKey<bool>(furniture),
            terrain: hills,
            routes: <MapRoute>[MapRoute(route)],
            padding: pad,
            controller: controller,
            showAttribution: furniture,
            showScale: furniture,
          ),
          size: size,
        );
        for (final Offset p in route.points) {
          final Offset at = controller.toScreen(p)!;
          expect(inner.inflate(0.5).contains(at), isTrue, reason: '$p at $at');
        }
        if (!furniture) {
          // Centred in the padded area and filling it along one side.
          final Offset centre = controller.toScreen(route.bounds.center)!;
          expect((centre - inner.center).distance, lessThan(1));
          final Rect drawn = Rect.fromPoints(
            controller.toScreen(route.bounds.topLeft)!,
            controller.toScreen(route.bounds.bottomRight)!,
          );
          expect(
            drawn.width > inner.width * 0.85 ||
                drawn.height > inner.height * 0.85,
            isTrue,
          );
        }
      }
    });

    for (final bool interactive in <bool>[false, true]) {
      testWidgets(
        'taps reach the pin or the map (${interactive ? '' : 'non-'}interactive)',
        (WidgetTester tester) async {
          final TopoMapController controller = TopoMapController();
          addTearDown(controller.dispose);
          final List<MapPin> pins = <MapPin>[];
          final List<Offset> points = <Offset>[];
          final MapPin target = lookout();
          await pumpMap(
            tester,
            TopoMap(
              terrain: hills,
              routes: <MapRoute>[MapRoute(route)],
              pins: <MapPin>[startPin(), target],
              controller: controller,
              interactive: interactive,
              onTapPin: pins.add,
              onTapMap: points.add,
            ),
          );
          await wait(tester, 300);
          // A tap on the edge of the pin, not its centre, still counts.
          await tester.tapAt(controller.toScreen(target.position)! + const Offset(7, -6));
          await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
          expect(pins.map((MapPin p) => p.id), <String>['lookout']);
          expect(points, isEmpty);

          // A spot well away from every pin.
          final List<Offset> pinSpots = <Offset>[
            controller.toScreen(route.points.first)!,
            controller.toScreen(target.position)!,
          ];
          final Offset empty = <Offset>[
            const Offset(40, 40),
            const Offset(360, 40),
            const Offset(40, 520),
            const Offset(360, 520),
            const Offset(200, 280),
          ].firstWhere(
            (Offset o) => pinSpots.every((Offset p) => (p - o).distance > 80),
          );
          final Offset expected = controller.toMap(empty)!;
          await tester.tapAt(empty);
          await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
          expect(pins, hasLength(1));
          expect(points, hasLength(1));
          expect((points.single - expected).distance, lessThan(1e-3));
        },
      );
    }

    testWidgets('zoomIn and zoomOut stay within the limits', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          controller: controller,
          interactive: true,
        ),
      );
      await wait(tester, 300);
      expect(controller.zoom, closeTo(1, 1e-9));
      expect(controller.canZoomIn, isTrue);
      for (int i = 0; i < 5; i++) {
        controller.zoomIn();
        await wait(tester, 500);
        expect(controller.zoom, lessThanOrEqualTo(TopoMapController.maxZoom + 1e-9));
      }
      expect(controller.zoom, closeTo(TopoMapController.maxZoom, 1e-6));
      expect(controller.canZoomIn, isFalse);
      for (int i = 0; i < 6; i++) {
        controller.zoomOut();
        await wait(tester, 500);
        expect(controller.zoom, greaterThanOrEqualTo(TopoMapController.minZoom - 1e-9));
      }
      expect(controller.zoom, closeTo(TopoMapController.minZoom, 1e-6));
      expect(controller.canZoomOut, isFalse);
      controller.reset();
      await wait(tester, 800);
      expect(controller.zoom, closeTo(1, 1e-6));
      expect(tester.takeException(), isNull);
    });

    testWidgets('panning moves the camera and stays within bounds', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          controller: controller,
          interactive: true,
        ),
      );
      await wait(tester, 300);
      final Offset before = controller.center!;
      await tester.timedDragFrom(
        const Offset(300, 280),
        const Offset(-120, 0),
        const Duration(milliseconds: 600),
      );
      await wait(tester);
      final Offset after = controller.center!;
      expect(after.dx, greaterThan(before.dx));
      expect((after.dy - before.dy).abs(), lessThan(0.01));

      // Fling far past the edge of the world, again and again.
      for (int i = 0; i < 12; i++) {
        await tester.flingFrom(
          const Offset(380, 520),
          const Offset(-340, -480),
          4000,
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await wait(tester, 1500);
      final Offset far = controller.center!;
      expect(far.dx, closeTo(1.3, 1e-6));
      expect(far.dy, closeTo(1.3, 1e-6));
      expect(tester.takeException(), isNull);
    });

    for (final bool taps in <bool>[false, true]) {
      testWidgets(
        'a non-interactive map ${taps ? 'with taps ' : ''}lets a list scroll',
        (WidgetTester tester) async {
          final ScrollController scroll = ScrollController();
          addTearDown(scroll.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: PgTheme.light(),
              home: Material(
                child: ListView(
                  controller: scroll,
                  children: <Widget>[
                    SizedBox(
                      height: 260,
                      child: TopoMap(
                        terrain: hills,
                        routes: <MapRoute>[MapRoute(route)],
                        pins: <MapPin>[startPin(), lookout()],
                        onTapPin: taps ? (MapPin _) {} : null,
                      ),
                    ),
                    for (int i = 0; i < 6; i++) const SizedBox(height: 200),
                  ],
                ),
              ),
            ),
          );
          await wait(tester, 300);
          await tester.drag(find.byType(TopoMap), const Offset(0, -180));
          await tester.pump();
          expect(scroll.offset, greaterThan(100));
        },
      );
    }

    testWidgets('marker, progress and follow do not redraw the ground', (
      WidgetTester tester,
    ) async {
      Widget map(double t) => TopoMap(
        terrain: hills,
        routes: <MapRoute>[MapRoute(route, progress: t)],
        pins: <MapPin>[
          startPin(),
          lookout(),
          MapPin(
            id: 'me',
            position: route.pointAt(t),
            kind: MapPinKind.user,
            heading: route.bearingAt(t),
          ),
        ],
        marker: 1 - t,
        follow: route.pointAt(t),
        interactive: true,
        showScale: true,
      );
      await pumpMap(tester, map(0.4));
      await wait(tester, 1200);
      final int builds = TopoMap.debugLayerBuilds;
      for (int i = 1; i <= 8; i++) {
        await pumpMap(tester, map(0.4 + i * 0.003));
        await wait(tester, 300);
      }
      expect(TopoMap.debugLayerBuilds, builds);
      expect(tester.takeException(), isNull);
    });

    testWidgets('new routes on a still map are drawn at once, with no bare ground', (
      WidgetTester tester,
    ) async {
      Widget map(RouteGeometry g) => captured(
        TopoMap(terrain: hills, routes: <MapRoute>[MapRoute(g)], showAttribution: false),
      );
      await pumpMap(tester, map(route));
      await wait(tester);
      final int builds = TopoMap.debugLayerBuilds;
      await pumpMap(tester, map(elsewhere));
      // Redrawn in the very frame that jumps to the new route, rather than
      // after the camera settles with the old picture half off screen.
      expect(TopoMap.debugLayerBuilds, builds + 1);
      expect(pixelsOf(await capture(tester), PgColors.light.mapLand), 0);
      await wait(tester);
      expect(TopoMap.debugLayerBuilds, builds + 1);
    });

    testWidgets('the marker follows the main route, not a muted one listed first', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        captured(
          TopoMap(
            terrain: hills,
            routes: <MapRoute>[MapRoute(elsewhere, muted: true), MapRoute(route)],
            marker: 0.8,
            controller: controller,
            showAttribution: false,
          ),
        ),
      );
      await wait(tester, 300);
      final Uint8List rgba = await capture(tester);
      Color pixel(Offset at) {
        final int i = (at.dy.floor() * 400 + at.dx.floor()) * 4;
        return Color.fromARGB(255, rgba[i], rgba[i + 1], rgba[i + 2]);
      }

      // The heart of the marker is solid ink.
      final Color ink = PgColors.light.ink.withValues(alpha: 1);
      expect(pixel(controller.toScreen(route.pointAt(0.8))!), ink);
      expect(pixel(controller.toScreen(elsewhere.pointAt(0.8))!), isNot(ink));
    });

    testWidgets('a marker or progress update repaints only its own layer', (
      WidgetTester tester,
    ) async {
      // One state and one theme throughout, so only the map's inputs change.
      final AppState state = AppState();
      final ThemeData theme = PgTheme.light();
      Widget app(double progress, double marker) => MaterialApp(
        theme: theme,
        home: AppScope(
          state: state,
          child: Material(
            child: TopoMap(
              terrain: hills,
              routes: <MapRoute>[MapRoute(route, progress: progress)],
              pins: <MapPin>[startPin(), lookout()],
              marker: marker,
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(0.2, 0.2));
      await wait(tester);
      Future<List<String>> after(Widget next) async {
        await tester.pumpWidget(next, phase: EnginePhase.layout);
        final List<String> dirty = dirtyPainters(tester);
        // Finish the frame, painting what the layout pass left dirty.
        tester.binding.scheduleFrame();
        await tester.pump();
        return dirty;
      }

      expect(await after(app(0.2, 0.5)), <String>['_MarkerPainter']);
      expect(await after(app(0.35, 0.5)), <String>['_RoutePainter']);
      expect(await after(app(0.35, 0.5)), isEmpty);
    });

    testWidgets('pins are found under the finger after zooming and panning', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      final List<String> hits = <String>[];
      final MapPin pin = lookout();
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          pins: <MapPin>[startPin(), pin],
          controller: controller,
          interactive: true,
          onTapPin: (MapPin p) => hits.add(p.id),
          onTapMap: (Offset _) => hits.add('map'),
        ),
      );
      await wait(tester, 300);
      final Offset before = controller.toScreen(pin.position)!;
      controller.zoomIn();
      await wait(tester, 600);
      await tester.timedDragFrom(
        const Offset(200, 300),
        const Offset(-60, 40),
        const Duration(milliseconds: 400),
      );
      await wait(tester, 1500);
      final Offset at = controller.toScreen(pin.position)!;
      expect((at - before).distance, greaterThan(40));
      await tester.tapAt(at + const Offset(9, 6));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      expect(hits, <String>['lookout']);
      // Where the pin used to be is now plain map.
      await tester.tapAt(before);
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      expect(hits, <String>['lookout', 'map']);
    });

    testWidgets('a pin without a usable position takes no taps', (WidgetTester tester) async {
      final List<String> hits = <String>[];
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          pins: <MapPin>[
            const MapPin(id: 'lost', position: Offset(double.nan, 0.4), label: 'Lost'),
            lookout(),
          ],
          onTapPin: (MapPin p) => hits.add(p.id),
          onTapMap: (Offset _) => hits.add('map'),
        ),
      );
      await wait(tester, 600);
      // Nor does it keep the ground being redrawn.
      final int builds = TopoMap.debugLayerBuilds;
      await wait(tester, 1000);
      expect(TopoMap.debugLayerBuilds, builds);
      await tester.tapAt(const Offset(40, 60));
      await tester.pump();
      expect(hits, <String>['map']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a controller can be swapped, let go and attached again', (
      WidgetTester tester,
    ) async {
      final TopoMapController a = TopoMapController();
      final TopoMapController b = TopoMapController();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      Widget map(TopoMapController c) => TopoMap(
        terrain: hills,
        routes: <MapRoute>[MapRoute(route)],
        controller: c,
        interactive: true,
      );
      await pumpMap(tester, map(a));
      await wait(tester, 300);
      expect(a.center, isNotNull);
      await pumpMap(tester, map(b));
      await wait(tester, 300);
      expect(a.center, isNull);
      expect(b.center, isNotNull);
      a.zoomIn();
      await wait(tester, 500);
      expect(b.zoom, closeTo(1, 1e-9));
      b.zoomIn();
      await wait(tester, 500);
      expect(b.zoom, closeTo(2, 1e-6));
      await pumpMap(tester, const SizedBox());
      expect(b.center, isNull);
      expect(b.zoom, 1);
      b.zoomIn();
      b.reset();
      await pumpMap(tester, map(a));
      await wait(tester, 300);
      expect(a.center, isNotNull);
      expect(a.zoom, closeTo(1, 1e-9));
      expect(tester.takeException(), isNull);
    });

    testWidgets('turning interaction off in mid-gesture leaves the controller working', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      Widget map({required bool interactive}) => TopoMap(
        terrain: hills,
        routes: <MapRoute>[MapRoute(route)],
        controller: controller,
        interactive: interactive,
      );
      await pumpMap(tester, map(interactive: true));
      await wait(tester, 300);
      final TestGesture finger = await tester.startGesture(const Offset(200, 280));
      for (int i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await pumpMap(tester, map(interactive: false));
      await finger.up();
      await wait(tester, 300);
      controller.zoomIn();
      await wait(tester, 600);
      expect(controller.zoom, closeTo(2, 1e-6));
      controller.reset();
      await wait(tester, 800);
      expect(controller.zoom, closeTo(1, 1e-6));
    });

    testWidgets('the mouse wheel zooms about the pointer and stops at the limit', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          controller: controller,
          interactive: true,
        ),
      );
      await wait(tester, 300);
      const Offset at = Offset(140, 200);
      final TestPointer mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(at));
      final Offset under = controller.toMap(at)!;
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -120)));
      await tester.pump();
      expect(controller.zoom, greaterThan(1.5));
      expect((controller.toMap(at)! - under).distance, lessThan(1e-9));
      for (int i = 0; i < 6; i++) {
        await tester.sendEventToBinding(mouse.scroll(const Offset(0, -240)));
        await tester.pump();
      }
      expect(controller.zoom, closeTo(TopoMapController.maxZoom, 1e-6));
      final Offset centre = controller.center!;
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -240)));
      await tester.pump();
      expect(controller.center, centre);
      await wait(tester, 400);
    });

    testWidgets('zooming redraws the ground once, after the camera settles', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        TopoMap(terrain: ridges, controller: controller, interactive: true),
      );
      await wait(tester, 600);
      final int start = TopoMap.debugLayerBuilds;
      controller.zoomIn();
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(TopoMap.debugLayerBuilds, start, reason: 'frame $i of the flight');
      }
      await wait(tester, 800);
      expect(TopoMap.debugLayerBuilds, start + 1);
      // A nudge stays within the picture; a long pan outruns it and is
      // redrawn once it has come to rest.
      await tester.timedDragFrom(
        const Offset(200, 300),
        const Offset(-12, 0),
        const Duration(milliseconds: 300),
      );
      await wait(tester, 800);
      expect(TopoMap.debugLayerBuilds, start + 1);
      await tester.timedDragFrom(
        const Offset(360, 300),
        const Offset(-300, 0),
        const Duration(milliseconds: 600),
      );
      await wait(tester, 2500);
      expect(TopoMap.debugLayerBuilds, start + 2);
    });

    testWidgets('following a moving point keeps it centred without redrawing every frame', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      const EdgeInsets pad = EdgeInsets.fromLTRB(16, 80, 16, 200);
      Widget map(double t) => TopoMap(
        terrain: hills,
        routes: <MapRoute>[MapRoute(route, progress: t)],
        pins: <MapPin>[
          MapPin(
            id: 'me',
            position: route.pointAt(t),
            kind: MapPinKind.user,
            heading: route.bearingAt(t),
          ),
        ],
        follow: route.pointAt(t),
        focus: Rect.fromCenter(center: route.pointAt(0), width: 0.12, height: 0.12),
        padding: pad,
        controller: controller,
        interactive: true,
        showScale: true,
      );
      await pumpMap(tester, map(0));
      await wait(tester, 600);
      final int start = TopoMap.debugLayerBuilds;
      const int frames = 300;
      for (int i = 1; i <= frames; i++) {
        await pumpMap(tester, map(i / frames));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final int builds = TopoMap.debugLayerBuilds - start;
      expect(builds, greaterThan(0));
      expect(builds, lessThan(frames ~/ 10));
      await wait(tester, 1500);
      // At rest the point sits under the camera centre: the middle of the
      // padded area, raised a little because the attribution and the scale
      // bar deepen the bottom padding.
      final Offset anchor = controller.toScreen(controller.center!)!;
      final Offset end = controller.toScreen(route.pointAt(1))!;
      final Rect open = pad.deflateRect(Offset.zero & const Size(400, 560));
      expect((end - anchor).distance, lessThan(1));
      expect((anchor - open.center).distance, lessThan(16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a theme switch redraws the ground in the new palette', (
      WidgetTester tester,
    ) async {
      Widget map() => captured(
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          pins: <MapPin>[lookout()],
          showAttribution: false,
        ),
      );
      await pumpMap(tester, map(), dark: true);
      await wait(tester);
      final Uint8List direct = await capture(tester);
      await pumpMap(tester, const SizedBox());
      await pumpMap(tester, map());
      await wait(tester);
      // MaterialApp animates the change of theme.
      await pumpMap(tester, map(), dark: true);
      await wait(tester);
      final Uint8List switched = await capture(tester);
      int differing = 0;
      for (int i = 0; i < direct.length; i += 4) {
        if (direct[i] != switched[i] ||
            direct[i + 1] != switched[i + 1] ||
            direct[i + 2] != switched[i + 2]) {
          differing++;
        }
      }
      expect(differing, 0);
    });

    testWidgets('a new terrain is drawn at once and the old one let go', (
      WidgetTester tester,
    ) async {
      await pumpMap(tester, const TopoMap(terrain: hills));
      await wait(tester);
      final int builds = TopoMap.debugLayerBuilds;
      await pumpMap(tester, const TopoMap(terrain: ridges));
      expect(TopoMap.debugLayerBuilds, builds + 1);
      await wait(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pictures are given back and the caches stay bounded', (
      WidgetTester tester,
    ) async {
      final int live = GroundLayer.debugLive;
      // Many maps, each over a different patch of ground, one after another.
      for (int i = 0; i < 40; i++) {
        final double x = (i % 8) / 10;
        final double y = (i ~/ 8) / 10;
        await pumpMap(
          tester,
          TopoMap(
            terrain: hills,
            focus: Rect.fromLTWH(x, y, 0.2, 0.2),
            interactive: i.isEven,
          ),
          size: const Size(200, 150),
        );
        await wait(tester, 300);
      }
      await pumpMap(tester, const SizedBox());
      // What is left is the shared cache, which holds a bounded number.
      expect(GroundLayer.debugLive - live, lessThanOrEqualTo(28));
      for (int i = 0; i < 60; i++) {
        await pumpMap(
          tester,
          RouteThumb(geometry: route),
          size: Size(40 + i.toDouble(), 40 + i.toDouble()),
        );
      }
      expect(RouteThumb.debugCachedThumbs, lessThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with no routes and no pins the whole terrain is framed and taps work', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      final List<Offset> taps = <Offset>[];
      await pumpMap(
        tester,
        TopoMap(
          terrain: ridges,
          controller: controller,
          onTapMap: taps.add,
          showScale: true,
          showAttribution: false,
        ),
      );
      await wait(tester, 300);
      final Rect open = const EdgeInsets.all(24).deflateRect(Offset.zero & const Size(400, 560));
      final Rect drawn = Rect.fromPoints(
        controller.toScreen(Terrain.unit.topLeft)!,
        controller.toScreen(Terrain.unit.bottomRight)!,
      );
      expect(open.inflate(0.5).contains(drawn.topLeft), isTrue);
      expect(open.inflate(0.5).contains(drawn.bottomRight), isTrue);
      await tester.tapAt(open.center);
      await tester.pump();
      expect(taps, hasLength(1));
      expect((taps.single - const Offset(0.5, 0.5)).distance, lessThan(1e-6));
      // Nothing gives a scale, so no scale bar is drawn.
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('removing a map in mid-flight leaves nothing running', (
      WidgetTester tester,
    ) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          controller: controller,
          interactive: true,
          follow: const Offset(0.5, 0.5),
          pins: const <MapPin>[
            MapPin(id: 'me', position: Offset(0.5, 0.5), kind: MapPinKind.user),
          ],
        ),
      );
      await wait(tester, 300);
      controller.zoomIn();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.timedDragFrom(
        const Offset(200, 300),
        const Offset(-60, 40),
        const Duration(milliseconds: 100),
      );
      await pumpMap(tester, const SizedBox());
      expect(controller.center, isNull);
      controller.zoomIn();
      controller.fit(Terrain.unit);
      await wait(tester, 3000);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an interactive map in a vertical list pans sideways and lets the list scroll', (
      WidgetTester tester,
    ) async {
      final ScrollController scroll = ScrollController();
      addTearDown(scroll.dispose);
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: PgTheme.light(),
          home: Material(
            child: ListView(
              controller: scroll,
              children: <Widget>[
                SizedBox(
                  height: 300,
                  child: TopoMap(
                    terrain: hills,
                    routes: <MapRoute>[MapRoute(route)],
                    interactive: true,
                    controller: controller,
                  ),
                ),
                for (int i = 0; i < 6; i++) const SizedBox(height: 200),
              ],
            ),
          ),
        ),
      );
      await wait(tester, 300);
      final Offset start = controller.center!;
      await tester.drag(find.byType(TopoMap), const Offset(0, -120));
      await wait(tester, 300);
      expect(scroll.offset, greaterThan(60));
      expect(controller.center, start);
      scroll.jumpTo(0);
      await wait(tester, 300);
      await tester.drag(find.byType(TopoMap), const Offset(-120, 0));
      await wait(tester, 1500);
      expect(scroll.offset, 0);
      expect(controller.center!.dx, greaterThan(start.dx));
    });

    testWidgets('tiny and very wide boxes do not throw', (
      WidgetTester tester,
    ) async {
      for (final Size size in const <Size>[Size(40, 40), Size(800, 120)]) {
        await pumpMap(
          tester,
          TopoMap(
            terrain: hills,
            routes: <MapRoute>[MapRoute(route, progress: 0.5)],
            pins: <MapPin>[startPin(), lookout()],
            interactive: true,
            showScale: true,
          ),
          size: size,
        );
        await wait(tester, 300);
        expect(tester.takeException(), isNull);
        await pumpMap(tester, RouteThumb(geometry: route), size: size);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the position pulse stops when animations are off', (
      WidgetTester tester,
    ) async {
      final Widget map = TopoMap(
        terrain: hills,
        routes: <MapRoute>[MapRoute(route)],
        pins: <MapPin>[
          MapPin(id: 'me', position: route.pointAt(0.5), kind: MapPinKind.user),
        ],
      );
      await pumpMap(tester, map);
      await wait(tester, 400);
      expect(tester.binding.hasScheduledFrame, isTrue);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpMap(tester, map);
      await wait(tester, 400);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('the map and its pins are described to screen readers', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final List<MapPin> tapped = <MapPin>[];
      await pumpMap(
        tester,
        TopoMap(
          terrain: hills,
          routes: <MapRoute>[MapRoute(route)],
          pins: <MapPin>[startPin(), lookout()],
          onTapPin: tapped.add,
          showScale: true,
        ),
      );
      await wait(tester, 300);
      expect(find.semantics.byLabel(RegExp('^Route map, ')), findsOne);
      expect(find.semantics.byLabel('Lookout'), findsOne);
      expect(find.semantics.byLabel('Start'), findsOne);
      expect(find.semantics.byLabel(RegExp('^Scale bar, ')), findsOne);
      tester.semantics.tap(find.semantics.byLabel('Lookout'));
      await tester.pump();
      expect(tapped.map((MapPin p) => p.id), <String>['lookout']);
      semantics.dispose();
    });

    testWidgets('the scale bar follows the unit setting', (
      WidgetTester tester,
    ) async {
      for (final UnitSystem units in UnitSystem.values) {
        await pumpMap(
          tester,
          TopoMap(
            terrain: hills,
            routes: <MapRoute>[MapRoute(route)],
            showScale: true,
          ),
          units: units,
        );
        await wait(tester, 300);
        final Iterable<String> texts = tester
            .widgetList<Text>(find.byType(Text))
            .map((Text t) => t.data ?? '');
        final RegExp scale = units == UnitSystem.metric
            ? RegExp(r'^\d[\d,]* (m|km)$')
            : RegExp(r'^[\d.,]+ (ft|mi)$');
        expect(texts.where(scale.hasMatch), hasLength(1), reason: '$texts');
      }
    });
  });

  group('RouteThumb', () {
    for (final bool dark in <bool>[false, true]) {
      testWidgets('builds at list sizes in ${dark ? 'dark' : 'light'}', (
        WidgetTester tester,
      ) async {
        for (final double side in <double>[56, 72, 96]) {
          await pumpMap(
            tester,
            RouteThumb(
              geometry: route,
              borderRadius: BorderRadius.circular(side / 6),
            ),
            size: Size.square(side),
            dark: dark,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.bySemanticsLabel('Route map'), findsOneWidget);
        }
      });
    }
  });

  group('PinArtist', () {
    const Offset at = Offset(300, 150);
    // A plain place dot draws no text of its own, so every paragraph on the
    // canvas is its label (halo and fill, at the same spot).
    const MapPin fort = MapPin(
      id: 'fort',
      position: Offset(0.5, 0.5),
      kind: MapPinKind.place,
      label: 'Fort',
    );

    List<Offset> labelSpots({
      List<List<Offset>> routes = const <List<Offset>>[],
      List<List<Offset>> trails = const <List<Offset>>[],
    }) {
      final PinArtist artist = PinArtist();
      final TestRecordingCanvas canvas = TestRecordingCanvas();
      artist.paint(
        canvas,
        const Size(600, 300),
        const <PlacedPin>[(pin: fort, at: at)],
        PgColors.light,
        avoid: () => routes,
        avoidSoftly: () => trails,
      );
      artist.dispose();
      return <Offset>[
        for (final RecordedInvocation r in canvas.invocations)
          if (r.invocation.memberName == #drawParagraph)
            r.invocation.positionalArguments[1] as Offset,
      ];
    }

    // A line through every place a label could go around the pin.
    final List<Offset> ring = <Offset>[
      for (int k = 0; k <= 48; k++)
        at + Offset.fromDirection(k * math.pi / 24, 20),
    ];
    // A line through the place to the right of the pin, where a label goes
    // first.
    const List<Offset> eastward = <Offset>[Offset(306, 150), Offset(590, 150)];

    test('labels keep clear of routes, then of trails, and are never lost', () {
      final List<Offset> free = labelSpots();
      expect(free, isNotEmpty);
      expect(free.every((Offset o) => o.dx > at.dx), isTrue, reason: '$free');

      final List<Offset> offTrail = labelSpots(trails: <List<Offset>>[eastward]);
      expect(offTrail, isNotEmpty);
      expect(
        offTrail.every((Offset o) => o.dx < at.dx),
        isTrue,
        reason: 'moved off the trail: $offTrail',
      );

      // Hemmed in by trails all round, the label still keeps off the route.
      final List<Offset> offRoute = labelSpots(
        routes: <List<Offset>>[eastward],
        trails: <List<Offset>>[ring],
      );
      expect(offRoute, isNotEmpty);
      expect(
        offRoute.every((Offset o) => o.dx < at.dx),
        isTrue,
        reason: 'over a trail but off the route: $offRoute',
      );

      // With nowhere clear, a label is still better than none.
      expect(labelSpots(trails: <List<Offset>>[ring]), isNotEmpty);
      expect(labelSpots(routes: <List<Offset>>[ring]), isNotEmpty);
    });
  });
}
