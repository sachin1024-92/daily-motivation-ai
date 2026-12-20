import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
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
}
