import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/elevation_chart.dart';
import 'package:pagdandi/widgets/topo_map.dart';

import '../support/shots.dart';

// ------------------------------------------------------------------ fixtures

/// Rugged high ground with a big summit above the snowline.
const TerrainSpec alpine = TerrainSpec(
  seed: 108,
  roughness: 0.85,
  forest: 0.4,
  snowline: 0.86,
  look: TerrainLook.alpine,
  landforms: <Landform>[
    Landform(0.62, 0.32, radius: 0.17, height: 0.55),
    Landform(0.3, 0.8, radius: 0.25, height: -0.2),
  ],
);

/// Soft forested hills.
const TerrainSpec lush = TerrainSpec(
  seed: 31,
  roughness: 0.3,
  forest: 0.72,
  landforms: <Landform>[Landform(0.5, 0.45, radius: 0.22, height: 0.25)],
);

/// A reservoir filling a basin.
const TerrainSpec reservoir = TerrainSpec(
  seed: 7,
  roughness: 0.4,
  forest: 0.55,
  waterLevel: 0.24,
  landforms: <Landform>[Landform(0.48, 0.5, radius: 0.17, height: -0.45)],
);

/// A dry tableland with broken edges.
const TerrainSpec plateau = TerrainSpec(
  seed: 23,
  roughness: 0.55,
  forest: 0.1,
  look: TerrainLook.dry,
  landforms: <Landform>[Landform(0.5, 0.45, radius: 0.32, height: 0.3)],
);

/// Low hills meeting the sea along a diagonal shore.
const TerrainSpec coast = TerrainSpec(
  seed: 5,
  roughness: 0.35,
  forest: 0.45,
  waterLevel: 0.24,
  look: TerrainLook.coastal,
  landforms: <Landform>[Landform(0.5, 1.25, radius: 0.42, height: -0.9)],
);

const RouteSpec summitRoute = RouteSpec(
  terrain: alpine,
  points: <Offset>[
    Offset(0.17, 0.75),
    Offset(0.21, 0.71),
    Offset(0.235, 0.665),
    Offset(0.265, 0.63),
    Offset(0.32, 0.605),
    Offset(0.305, 0.585),
    Offset(0.285, 0.545),
    Offset(0.3, 0.525),
    Offset(0.355, 0.53),
    Offset(0.372, 0.51),
    Offset(0.335, 0.475),
    Offset(0.345, 0.455),
    Offset(0.395, 0.46),
    Offset(0.41, 0.44),
    Offset(0.425, 0.405),
    Offset(0.45, 0.375),
  ],
  kind: RouteKind.outAndBack,
  distanceKm: 16.4,
  minAlt: 3350,
  maxAlt: 4710,
);

const RouteSpec loopRoute = RouteSpec(
  terrain: lush,
  points: <Offset>[
    Offset(0.3, 0.56),
    Offset(0.285, 0.44),
    Offset(0.34, 0.35),
    Offset(0.42, 0.32),
    Offset(0.46, 0.24),
    Offset(0.56, 0.205),
    Offset(0.65, 0.27),
    Offset(0.62, 0.36),
    Offset(0.7, 0.45),
    Offset(0.65, 0.58),
    Offset(0.54, 0.57),
    Offset(0.46, 0.66),
    Offset(0.37, 0.64),
  ],
  kind: RouteKind.loop,
  distanceKm: 11.2,
  minAlt: 620,
  maxAlt: 1080,
);

const RouteSpec reservoirRoute = RouteSpec(
  terrain: reservoir,
  points: <Offset>[
    Offset(0.08, 0.2),
    Offset(0.25, 0.15),
    Offset(0.45, 0.14),
    Offset(0.62, 0.17),
    Offset(0.76, 0.22),
    Offset(0.84, 0.35),
    Offset(0.86, 0.5),
    Offset(0.83, 0.65),
    Offset(0.8, 0.8),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 38,
  minAlt: 640,
  maxAlt: 760,
);

const RouteSpec plateauRoute = RouteSpec(
  terrain: plateau,
  points: <Offset>[
    Offset(0.1, 0.64),
    Offset(0.17, 0.62),
    Offset(0.22, 0.58),
    Offset(0.27, 0.6),
    Offset(0.33, 0.55),
    Offset(0.36, 0.5),
    Offset(0.43, 0.49),
    Offset(0.5, 0.45),
    Offset(0.56, 0.47),
    Offset(0.62, 0.43),
    Offset(0.66, 0.38),
    Offset(0.73, 0.37),
    Offset(0.79, 0.33),
    Offset(0.86, 0.31),
    Offset(0.91, 0.27),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 21,
  minAlt: 880,
  maxAlt: 1240,
);

const RouteSpec coastRoute = RouteSpec(
  terrain: coast,
  points: <Offset>[
    Offset(0.6, 0.06),
    Offset(0.63, 0.15),
    Offset(0.69, 0.25),
    Offset(0.75, 0.33),
    Offset(0.83, 0.4),
    Offset(0.9, 0.48),
    Offset(0.92, 0.6),
    Offset(0.9, 0.73),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 9.5,
  minAlt: 4,
  maxAlt: 86,
);

/// A short cut across the middle of the loop, shown muted beside it.
const RouteSpec loopShortcut = RouteSpec(
  terrain: lush,
  points: <Offset>[
    Offset(0.42, 0.32),
    Offset(0.45, 0.4),
    Offset(0.5, 0.47),
    Offset(0.54, 0.57),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 3.4,
  minAlt: 700,
  maxAlt: 860,
);

/// A level stroll, for the flat chart.
const RouteSpec flatRoute = RouteSpec(
  terrain: lush,
  points: <Offset>[Offset(0.2, 0.5), Offset(0.4, 0.52), Offset(0.6, 0.5)],
  kind: RouteKind.pointToPoint,
  distanceKm: 3.2,
  minAlt: 12,
  maxAlt: 12,
);

/// A few hundred metres, for the short chart.
const RouteSpec shortRoute = RouteSpec(
  terrain: plateau,
  points: <Offset>[Offset(0.5, 0.5), Offset(0.52, 0.49)],
  kind: RouteKind.pointToPoint,
  distanceKm: 0.4,
  minAlt: 1120,
  maxAlt: 1146,
);

/// A long day in the saddle, for the long chart.
const RouteSpec longRoute = RouteSpec(
  terrain: alpine,
  points: <Offset>[
    Offset(0.05, 0.9),
    Offset(0.3, 0.7),
    Offset(0.5, 0.45),
    Offset(0.8, 0.3),
    Offset(0.95, 0.1),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 182,
  minAlt: 1450,
  maxAlt: 4120,
);

/// A small trail network in forested hills, for the planner.
const TrailNetworkSpec network = TrailNetworkSpec(
  name: 'Devrai hills',
  terrain: lush,
  kmPerUnit: 12,
  minAlt: 300,
  maxAlt: 1100,
  nodes: <TrailNode>[
    TrailNode(id: 'kalwadi', name: 'Kalwadi', pos: Offset(0.2, 0.5)),
    TrailNode(id: 'pethpada', name: 'Pethpada', pos: Offset(0.42, 0.62)),
    TrailNode(
      id: 'devrai',
      name: 'Devrai temple',
      pos: Offset(0.55, 0.38),
      kind: HighlightKind.temple,
    ),
    TrailNode(
      id: 'machan',
      name: 'Machan point',
      pos: Offset(0.62, 0.8),
      kind: HighlightKind.viewpoint,
    ),
    TrailNode(
      id: 'falls',
      name: 'Dhabdhaba falls',
      pos: Offset(0.78, 0.55),
      kind: HighlightKind.waterfall,
    ),
    TrailNode(
      id: 'tapri',
      name: 'Tapri chai',
      pos: Offset(0.3, 0.3),
      kind: HighlightKind.cafe,
    ),
    TrailNode(
      id: 'killa',
      name: 'Killa fort',
      pos: Offset(0.85, 0.25),
      kind: HighlightKind.fort,
    ),
    TrailNode(id: 'thakarwadi', name: 'Thakarwadi', pos: Offset(0.72, 0.7)),
  ],
  edges: <TrailEdge>[
    TrailEdge(
      a: 'kalwadi',
      b: 'pethpada',
      via: <Offset>[Offset(0.3, 0.58)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'kalwadi',
      b: 'tapri',
      via: <Offset>[Offset(0.22, 0.4)],
      surface: Surface.forestRoad,
      wayType: WayType.forestTrack,
    ),
    TrailEdge(
      a: 'tapri',
      b: 'devrai',
      via: <Offset>[Offset(0.42, 0.31)],
      surface: Surface.trail,
      wayType: WayType.footpath,
    ),
    TrailEdge(
      a: 'pethpada',
      b: 'devrai',
      via: <Offset>[Offset(0.5, 0.5)],
      surface: Surface.steps,
      wayType: WayType.stairs,
      sports: <Sport>{Sport.hike, Sport.run},
    ),
    TrailEdge(
      a: 'pethpada',
      b: 'machan',
      via: <Offset>[Offset(0.5, 0.73)],
      surface: Surface.rocky,
      wayType: WayType.mountainPath,
    ),
    TrailEdge(
      a: 'devrai',
      b: 'killa',
      via: <Offset>[Offset(0.7, 0.3)],
      surface: Surface.trail,
      wayType: WayType.singletrack,
    ),
    TrailEdge(
      a: 'devrai',
      b: 'falls',
      via: <Offset>[Offset(0.68, 0.46)],
      surface: Surface.trail,
      wayType: WayType.footpath,
    ),
    TrailEdge(
      a: 'machan',
      b: 'thakarwadi',
      via: <Offset>[Offset(0.67, 0.77)],
      surface: Surface.grass,
      wayType: WayType.footpath,
    ),
    TrailEdge(
      a: 'thakarwadi',
      b: 'falls',
      via: <Offset>[Offset(0.77, 0.63)],
      surface: Surface.forestRoad,
      wayType: WayType.forestTrack,
    ),
    TrailEdge(
      a: 'falls',
      b: 'killa',
      via: <Offset>[Offset(0.84, 0.4)],
      surface: Surface.gravel,
      wayType: WayType.cycleway,
    ),
    TrailEdge(
      a: 'pethpada',
      b: 'thakarwadi',
      via: <Offset>[Offset(0.58, 0.67)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
  ],
);

/// A route with the highlights shown along it, and its name for files.
class Fixture {
  const Fixture(this.name, this.spec, this.highlights);

  final String name;
  final RouteSpec spec;

  /// (t along the route, label, kind).
  final List<(double, String, HighlightKind)> highlights;

  RouteGeometry get geometry => RouteGeometry.of(spec);

  List<MapPin> pins({bool labels = true}) {
    final RouteGeometry g = geometry;
    final List<Offset> p = g.points;
    final bool returns = (p.first - p.last).distance < 0.01;
    return <MapPin>[
      MapPin(id: 'start', position: p.first, kind: MapPinKind.start),
      if (!returns)
        MapPin(id: 'finish', position: p.last, kind: MapPinKind.finish),
      for (final (double, String, HighlightKind) h in highlights)
        MapPin(
          id: h.$2,
          position: g.pointAt(h.$1),
          icon: h.$3.icon,
          label: labels ? h.$2 : null,
        ),
    ];
  }
}

const List<Fixture> fixtures = <Fixture>[
  Fixture('summit', summitRoute, <(double, String, HighlightKind)>[
    (0.16, 'Kund lake', HighlightKind.lake),
    (0.32, 'Bugyal meadow', HighlightKind.meadow),
    (0.5, 'Chandra top', HighlightKind.summit),
  ]),
  Fixture('loop', loopRoute, <(double, String, HighlightKind)>[
    (0.18, 'Devrai grove', HighlightKind.forest),
    (0.46, 'Sunset point', HighlightKind.viewpoint),
    (0.74, 'Tapri chai', HighlightKind.cafe),
  ]),
  Fixture('reservoir', reservoirRoute, <(double, String, HighlightKind)>[
    (0.3, 'Dam view', HighlightKind.viewpoint),
    (0.66, 'Boat club', HighlightKind.lake),
  ]),
  Fixture('plateau', plateauRoute, <(double, String, HighlightKind)>[
    (0.36, 'Old fort', HighlightKind.fort),
    (0.72, 'Tableland edge', HighlightKind.viewpoint),
  ]),
  Fixture('coast', coastRoute, <(double, String, HighlightKind)>[
    (0.28, 'Turtle beach', HighlightKind.beach),
    (0.62, 'Cliff view', HighlightKind.viewpoint),
    (0.86, 'Koliwada', HighlightKind.village),
  ]),
];

// ------------------------------------------------------------------- helpers

ThemeData themeFor(bool dark) => dark ? PgTheme.dark() : PgTheme.light();

String mode(bool dark) => dark ? 'dark' : 'light';

Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  required bool dark,
  UnitSystem units = UnitSystem.metric,
}) async {
  final PgColors c = dark ? PgColors.dark : PgColors.light;
  await pumpBare(
    tester,
    AppScope(state: AppState()..units = units, child: child),
    background: c.bg,
    theme: themeFor(dark),
  );
}

/// Bars laid over a full-screen map, standing in for an app bar and a
/// bottom sheet so the padding can be seen.
class _Chrome extends StatelessWidget {
  const _Chrome({required this.top, required this.bottom, required this.child});

  final double top;
  final double bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    return Stack(
      children: <Widget>[
        Positioned.fill(child: child),
        Positioned(
          left: 12,
          right: 12,
          top: 36,
          height: top - 48,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(Rd.lg),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: bottom,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Rd.xl)),
            ),
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------- tests

void main() {
  for (final bool dark in <bool>[false, true]) {
    testShot('cards, ${mode(dark)}', (WidgetTester tester) async {
      await pumpThemed(
        tester,
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: <Widget>[
              for (final Fixture f in fixtures) ...<Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(Rd.md),
                  child: SizedBox(
                    width: 372,
                    height: 220,
                    child: TopoMap(
                      terrain: f.spec.terrain,
                      routes: <MapRoute>[MapRoute(f.geometry)],
                      pins: f.pins(labels: false).take(2).toList(),
                      padding: const EdgeInsets.all(18),
                      detail: f.name == 'plateau' ? MapDetail.thumb : MapDetail.full,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        dark: dark,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_cards_${mode(dark)}');
    }, size: const Size(412, 1240));

    for (final Fixture f in fixtures) {
      testShot('full screen ${f.name}, ${mode(dark)}', (WidgetTester tester) async {
        await pumpThemed(
          tester,
          _Chrome(
            top: 112,
            bottom: 250,
            child: TopoMap(
              terrain: f.spec.terrain,
              routes: <MapRoute>[MapRoute(f.geometry)],
              pins: f.pins(),
              padding: const EdgeInsets.fromLTRB(24, 124, 24, 270),
              interactive: true,
              showScale: true,
            ),
          ),
          dark: dark,
        );
        await settle(tester);
        expect(tester.takeException(), isNull);
        await shot(tester, 'map_full_${f.name}_${mode(dark)}');
      });
    }

    testShot('zoomed in, ${mode(dark)}', (WidgetTester tester) async {
      final TopoMapController controller = TopoMapController();
      addTearDown(controller.dispose);
      final Fixture f = fixtures.first;
      await pumpThemed(
        tester,
        TopoMap(
          terrain: f.spec.terrain,
          routes: <MapRoute>[MapRoute(f.geometry)],
          pins: f.pins(),
          interactive: true,
          showScale: true,
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 48),
        ),
        dark: dark,
      );
      await settle(tester, 300);
      final Offset top = f.geometry.pointAt(0.5);
      controller.fit(
        Rect.fromCenter(
          center: top + const Offset(-0.03, 0.04),
          width: 0.16,
          height: 0.16,
        ),
      );
      await settle(tester, 1200);
      expect(controller.zoom, greaterThan(1.5));
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_zoom_${mode(dark)}');
    });

    testShot('planner network, ${mode(dark)}', (WidgetTester tester) async {
      final TrailNetwork net = TrailNetwork(network);
      const List<String> stops = <String>['kalwadi', 'devrai', 'falls'];
      final PlannedPath plan = net.plan(stops, Sport.hike)!;
      await pumpThemed(
        tester,
        _Chrome(
          top: 112,
          bottom: 280,
          child: TopoMap(
            terrain: network.terrain,
            trails: <MapTrail>[
              for (final TrailEdge e in network.edges)
                MapTrail(net.polylineOf(e), wayType: e.wayType),
            ],
            routes: <MapRoute>[MapRoute(plan.geometry)],
            pins: <MapPin>[
              for (final TrailNode n in network.nodes)
                if (!stops.contains(n.id))
                  MapPin(
                    id: n.id,
                    position: n.pos,
                    kind: MapPinKind.place,
                    icon: n.kind == HighlightKind.village ? null : n.kind.icon,
                    label: n.name,
                  ),
              for (int i = 0; i < stops.length; i++)
                MapPin(
                  id: 'stop$i',
                  position: net.node(stops[i]).pos,
                  kind: MapPinKind.waypoint,
                  number: i + 1,
                  label: net.node(stops[i]).name,
                  selected: i == 1,
                ),
            ],
            focus: const Rect.fromLTRB(0.14, 0.22, 0.9, 0.84),
            padding: const EdgeInsets.fromLTRB(16, 124, 16, 296),
            interactive: true,
            showScale: true,
            kmPerUnit: network.kmPerUnit,
            altitudeRange: RangeValues(network.minAlt, network.maxAlt),
          ),
        ),
        dark: dark,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_planner_${mode(dark)}');
    });

    testShot('navigation, ${mode(dark)}', (WidgetTester tester) async {
      final RouteGeometry g = RouteGeometry.of(loopRoute);
      const double t = 0.38;
      final Offset here = g.pointAt(t);
      await pumpThemed(
        tester,
        _Chrome(
          top: 132,
          bottom: 210,
          child: TopoMap(
            terrain: loopRoute.terrain,
            routes: <MapRoute>[MapRoute(g, progress: t)],
            pins: <MapPin>[
              MapPin(id: 'start', position: g.points.first, kind: MapPinKind.start),
              MapPin(
                id: 'view',
                position: g.pointAt(0.46),
                icon: HighlightKind.viewpoint.icon,
                label: 'Sunset point',
              ),
              MapPin(
                id: 'me',
                position: here,
                kind: MapPinKind.user,
                heading: g.bearingAt(t),
              ),
            ],
            focus: Rect.fromCenter(center: here, width: 0.2, height: 0.2),
            follow: here,
            padding: const EdgeInsets.fromLTRB(24, 144, 24, 226),
            interactive: true,
            showScale: true,
          ),
        ),
        dark: dark,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_nav_${mode(dark)}');
    });

    testShot('route detail with scrubbing, ${mode(dark)}', (WidgetTester tester) async {
      final Fixture f = fixtures[1];
      final RouteGeometry g = f.geometry;
      final List<MapPin> pins = <MapPin>[
        for (final MapPin p in f.pins())
          p.id == 'Sunset point'
              ? MapPin(
                  id: p.id,
                  position: p.position,
                  icon: p.icon,
                  label: p.label,
                  selected: true,
                )
              : p,
      ];
      double? scrub;
      await pumpThemed(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) => Column(
            children: <Widget>[
              SizedBox(
                height: 440,
                child: TopoMap(
                  terrain: f.spec.terrain,
                  routes: <MapRoute>[
                    MapRoute(RouteGeometry.of(loopShortcut), muted: true),
                    MapRoute(g),
                  ],
                  pins: pins,
                  marker: scrub,
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
                  showScale: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: ElevationChart(
                  key: const ValueKey<String>('detail chart'),
                  geometry: g,
                  marks: <double>[for (final (double, String, HighlightKind) h in f.highlights) h.$1],
                  onScrub: (double? t) => setState(() => scrub = t),
                ),
              ),
            ],
          ),
        ),
        dark: dark,
      );
      await settle(tester);
      // Near the end of the route, where the readout has to flip to the
      // left of the hairline to stay on the chart.
      final Rect box = tester.getRect(find.byKey(const ValueKey<String>('detail chart')));
      final TestGesture finger = await tester.startGesture(
        Offset(box.right - 60, box.center.dy),
      );
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      await finger.moveBy(const Offset(14, 0));
      await tester.pump();
      expect(scrub, isNotNull);
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_detail_${mode(dark)}');
      await finger.up();
      await tester.pump();
      expect(scrub, isNull);
    });

    testShot('charts, ${mode(dark)}', (WidgetTester tester) async {
      Widget labelled(String text, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(text, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 2),
            child,
          ],
        ),
      );
      await pumpThemed(
        tester,
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              labelled('plain', ElevationChart(geometry: RouteGeometry.of(summitRoute))),
              labelled(
                'scrubbing',
                ElevationChart(
                  key: const ValueKey<String>('scrub'),
                  geometry: RouteGeometry.of(loopRoute),
                ),
              ),
              labelled(
                'progress and marks',
                ElevationChart(
                  geometry: RouteGeometry.of(reservoirRoute),
                  progress: 0.45,
                  marks: const <double>[0.3, 0.66],
                  height: 130,
                ),
              ),
              labelled(
                'compact',
                Row(
                  children: <Widget>[
                    for (final RouteSpec s in <RouteSpec>[plateauRoute, coastRoute, summitRoute])
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: SizedBox(
                          width: 110,
                          height: 40,
                          child: ElevationChart(geometry: RouteGeometry.of(s), compact: true),
                        ),
                      ),
                  ],
                ),
              ),
              labelled('flat', ElevationChart(geometry: RouteGeometry.of(flatRoute), height: 110)),
              labelled('short', ElevationChart(geometry: RouteGeometry.of(shortRoute), height: 110)),
              labelled(
                'long, pine',
                ElevationChart(
                  geometry: RouteGeometry.of(longRoute),
                  height: 120,
                  color: (dark ? PgColors.dark : PgColors.light).pine,
                ),
              ),
            ],
          ),
        ),
        dark: dark,
      );
      final Rect box = tester.getRect(find.byKey(const ValueKey<String>('scrub')));
      final TestGesture finger = await tester.startGesture(
        Offset(box.left + box.width * 0.35, box.center.dy),
      );
      await finger.moveBy(const Offset(40, 0));
      await tester.pump();
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await shot(tester, 'map_chart_${mode(dark)}');
      await finger.up();
      await tester.pump();
    }, size: const Size(412, 1100));
  }

  testShot('thumbnails', (WidgetTester tester) async {
    Widget strip(bool dark) => Theme(
      data: themeFor(dark),
      child: ColoredBox(
        color: (dark ? PgColors.dark : PgColors.light).bg,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: <Widget>[
              for (final Fixture f in fixtures)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      for (final double side in <double>[56, 72, 96])
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: SizedBox(
                            width: side,
                            height: side,
                            child: RouteThumb(
                              geometry: f.geometry,
                              borderRadius: BorderRadius.circular(side / 6),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await pumpThemed(
      tester,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[strip(false), strip(true)],
      ),
      dark: false,
    );
    await settle(tester, 200);
    expect(tester.takeException(), isNull);
    await shot(tester, 'map_thumbs');
  }, size: const Size(580, 560));

  testShot('small phone with large text', (WidgetTester tester) async {
    final Fixture f = fixtures[1];
    await pumpThemed(
      tester,
      Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 270,
              child: TopoMap(
                terrain: f.spec.terrain,
                routes: <MapRoute>[MapRoute(f.geometry)],
                pins: f.pins(),
                showScale: true,
                interactive: true,
              ),
            ),
            const SizedBox(height: 12),
            ElevationChart(
              geometry: f.geometry,
              progress: 0.3,
              marks: const <double>[0.18, 0.46, 0.74],
            ),
            const SizedBox(height: 12),
            ElevationChart(
              key: const ValueKey<String>('scrubbed'),
              geometry: RouteGeometry.of(shortRoute),
              height: 120,
            ),
          ],
        ),
      ),
      dark: false,
      units: UnitSystem.imperial,
    );
    await settle(tester);
    // The readout at the very end of a short route, in feet, at a large
    // text size on a narrow phone.
    final Rect box = tester.getRect(find.byKey(const ValueKey<String>('scrubbed')));
    final TestGesture finger = await tester.startGesture(
      Offset(box.right - 40, box.center.dy),
    );
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    await finger.moveTo(Offset(box.right + 20, box.center.dy));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await shot(tester, 'map_small_scaled');
    await finger.up();
    await tester.pump();
  }, size: kSmallPhone, textScale: 1.3);
}
