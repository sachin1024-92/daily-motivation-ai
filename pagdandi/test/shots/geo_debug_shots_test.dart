import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';

import '../support/shots.dart';

/// Debug pictures of the map engine: what the terrain, the contours, the
/// routes and their profiles actually look like. Run with `PG_SHOTS=1` to
/// write the PNGs; without it this is a smoke test of the same code paths.
///
/// The routes follow the ground the way a walker would: up valleys and
/// along spurs, round a lake rather than across it. Climbing is measured
/// on the ground under the line, so a line drawn straight across three
/// valleys climbs in and out of all three.

const double _tile = 380;

const TerrainSpec _lush = TerrainSpec(seed: 11, roughness: 0.2, forest: 0.7);

const TerrainSpec _alpine = TerrainSpec(
  seed: 42,
  roughness: 0.9,
  forest: 0.35,
  snowline: 0.8,
  look: TerrainLook.alpine,
  landforms: <Landform>[Landform(0.56, 0.4, radius: 0.2, height: 0.45)],
);

const TerrainSpec _reservoir = TerrainSpec(
  seed: 7,
  roughness: 0.45,
  forest: 0.6,
  waterLevel: 0.28,
  landforms: <Landform>[Landform(0.5, 0.52, radius: 0.2, height: -0.2)],
);

const TerrainSpec _plateau = TerrainSpec(
  seed: 23,
  roughness: 0.55,
  forest: 0.08,
  look: TerrainLook.dry,
  landforms: <Landform>[Landform(0.45, 0.5, radius: 0.3, height: 0.35)],
);

const TerrainSpec _coast = TerrainSpec(
  seed: 5,
  roughness: 0.35,
  forest: 0.5,
  waterLevel: 0.22,
  look: TerrainLook.coastal,
  landforms: <Landform>[Landform(-0.15, 0.5, radius: 0.45, height: -0.9)],
);

const TerrainSpec _plain = TerrainSpec(seed: 1);

const RouteSpec _lushLoop = RouteSpec(
  terrain: _lush,
  points: <Offset>[
    Offset(0.22, 0.3),
    Offset(0.42, 0.26),
    Offset(0.58, 0.27),
    Offset(0.78, 0.33),
    Offset(0.72, 0.49),
    Offset(0.71, 0.68),
    Offset(0.5, 0.7),
    Offset(0.31, 0.66),
    Offset(0.3, 0.48),
  ],
  kind: RouteKind.loop,
  distanceKm: 7.5,
  minAlt: 600,
  maxAlt: 800,
);

const RouteSpec _alpineSummit = RouteSpec(
  terrain: _alpine,
  points: <Offset>[
    Offset(0.2, 0.9),
    Offset(0.27, 0.85),
    Offset(0.3, 0.77),
    Offset(0.36, 0.7),
    Offset(0.42, 0.63),
    Offset(0.49, 0.56),
    Offset(0.53, 0.48),
    Offset(0.56, 0.4),
    Offset(0.58, 0.31),
  ],
  kind: RouteKind.outAndBack,
  distanceKm: 20,
  minAlt: 1950,
  maxAlt: 3810,
);

const RouteSpec _reservoirLoop = RouteSpec(
  terrain: _reservoir,
  points: <Offset>[
    Offset(0.8, 0.48),
    Offset(0.85, 0.6),
    Offset(0.8, 0.78),
    Offset(0.59, 0.78),
    Offset(0.4, 0.78),
    Offset(0.26, 0.68),
    Offset(0.19, 0.51),
    Offset(0.17, 0.32),
    Offset(0.23, 0.17),
    Offset(0.41, 0.24),
    Offset(0.6, 0.23),
    Offset(0.79, 0.29),
  ],
  kind: RouteKind.loop,
  distanceKm: 26,
  minAlt: 590,
  maxAlt: 760,
);

const RouteSpec _plateauTraverse = RouteSpec(
  terrain: _plateau,
  points: <Offset>[
    Offset(0.1, 0.78),
    Offset(0.26, 0.62),
    Offset(0.42, 0.56),
    Offset(0.56, 0.44),
    Offset(0.72, 0.36),
    Offset(0.9, 0.22),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 16,
  minAlt: 880,
  maxAlt: 1312,
);

const RouteSpec _coastWalk = RouteSpec(
  terrain: _coast,
  points: <Offset>[
    Offset(0.7, 0.1),
    Offset(0.74, 0.3),
    Offset(0.8, 0.48),
    Offset(0.76, 0.66),
    Offset(0.84, 0.9),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 9,
  minAlt: 0,
  maxAlt: 90,
);

const RouteSpec _plainOut = RouteSpec(
  terrain: _plain,
  points: <Offset>[
    Offset(0.15, 0.5),
    Offset(0.26, 0.57),
    Offset(0.38, 0.53),
    Offset(0.5, 0.47),
    Offset(0.59, 0.57),
    Offset(0.72, 0.53),
    Offset(0.85, 0.5),
  ],
  kind: RouteKind.outAndBack,
  distanceKm: 11,
  minAlt: 760,
  maxAlt: 1646,
  smooth: false,
);

const TrailNetworkSpec _network = TrailNetworkSpec(
  name: 'Debug valley',
  terrain: _lush,
  kmPerUnit: 12,
  minAlt: 550,
  maxAlt: 1100,
  nodes: <TrailNode>[
    TrailNode(id: 'a', name: 'Village', pos: Offset(0.15, 0.75)),
    TrailNode(id: 'b', name: 'Temple', pos: Offset(0.45, 0.62), kind: HighlightKind.temple),
    TrailNode(id: 'c', name: 'Pass', pos: Offset(0.6, 0.3), kind: HighlightKind.pass),
    TrailNode(id: 'd', name: 'Lake', pos: Offset(0.85, 0.55), kind: HighlightKind.lake),
    TrailNode(id: 'e', name: 'Fort', pos: Offset(0.3, 0.2), kind: HighlightKind.fort),
  ],
  edges: <TrailEdge>[
    TrailEdge(a: 'a', b: 'b', via: <Offset>[Offset(0.3, 0.72)], surface: Surface.asphalt, wayType: WayType.road),
    TrailEdge(a: 'b', b: 'c', via: <Offset>[Offset(0.55, 0.48)], surface: Surface.trail, wayType: WayType.mountainPath, sports: <Sport>{Sport.hike, Sport.run, Sport.mtb}),
    TrailEdge(a: 'b', b: 'd', via: <Offset>[Offset(0.66, 0.66)], surface: Surface.gravel, wayType: WayType.forestTrack),
    TrailEdge(a: 'd', b: 'c', via: <Offset>[Offset(0.78, 0.38)], surface: Surface.asphalt, wayType: WayType.road),
    TrailEdge(a: 'c', b: 'e', via: <Offset>[Offset(0.45, 0.2)], surface: Surface.rocky, wayType: WayType.mountainPath, sports: <Sport>{Sport.hike}),
    TrailEdge(a: 'a', b: 'e', via: <Offset>[Offset(0.18, 0.45)], surface: Surface.forestRoad, wayType: WayType.forestTrack),
  ],
);

void main() {
  testShot('terrain looks like topography', (tester) async {
    await pumpBare(
      tester,
      const _Sheet(<_Tile>[
        _Tile('Gentle lush hills', _lush, _lushLoop),
        _Tile('Rugged alpine, snowline', _alpine, _alpineSummit),
        _Tile('Reservoir', _reservoir, _reservoirLoop),
        _Tile('Dry plateau', _plateau, _plateauTraverse),
        _Tile('Coast', _coast, _coastWalk),
        _Tile('Defaults, straight route', _plain, _plainOut),
      ]),
    );
    expect(find.byType(CustomPaint), findsWidgets);
    await shot(tester, 'geo_terrain');
  }, size: const Size(1180, 800));

  testShot('elevation profiles agree with the routes', (tester) async {
    await pumpBare(
      tester,
      const Padding(
        padding: EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _ProfileRow('Summit out-and-back', _alpineSummit, Sport.hike),
            SizedBox(height: 10),
            _ProfileRow('Reservoir loop', _reservoirLoop, Sport.mtb),
            SizedBox(height: 10),
            _ProfileRow('Ridge traverse', _plateauTraverse, Sport.hike),
          ],
        ),
      ),
    );
    await shot(tester, 'geo_profiles');
  }, size: const Size(1000, 640));

  testShot('the planner finds its way through a network', (tester) async {
    final TrailNetwork network = TrailNetwork(_network);
    final PlannedPath? hike = network.plan(<String>['a', 'c', 'e'], Sport.hike, roundTrip: true);
    final PlannedPath? ride = network.plan(<String>['a', 'c'], Sport.ride);
    expect(hike, isNotNull);
    expect(ride, isNotNull);
    await pumpBare(
      tester,
      Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: <Widget>[
            SizedBox.square(dimension: _tile, child: CustomPaint(painter: _NetworkPainter(network, hike!, 'Hike, round trip'))),
            const SizedBox(width: 10),
            SizedBox.square(dimension: _tile, child: CustomPaint(painter: _NetworkPainter(network, ride!, 'Road ride'))),
          ],
        ),
      ),
    );
    await shot(tester, 'geo_network');
  }, size: const Size(790, 400));

  testShot('the ground stays smooth at the deepest zoom', (tester) async {
    // An eighth of the map across, as the map shows it zoomed in all the way,
    // with contours about as close as it draws them there. Folds in the
    // ground show up here as straight creases and sharp kinks in the lines.
    await pumpBare(
      tester,
      const Padding(
        padding: EdgeInsets.all(10),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            _ZoomTile('Smooth hills', TerrainSpec(seed: 8, roughness: 0), Offset(0.35, 0.4)),
            _ZoomTile('Smooth hills', TerrainSpec(seed: 8, roughness: 0), Offset(0.62, 0.66)),
            _ZoomTile('Rolling hills', TerrainSpec(seed: 31, roughness: 0.3), Offset(0.35, 0.4)),
            _ZoomTile('Rugged massif', TerrainSpec(seed: 42, roughness: 0.9), Offset(0.56, 0.4)),
          ],
        ),
      ),
    );
    await shot(tester, 'geo_zoom');
  }, size: const Size(790, 790));
}

class _ZoomTile extends StatelessWidget {
  const _ZoomTile(this.title, this.spec, this.centre);
  final String title;
  final TerrainSpec spec;
  final Offset centre;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _tile,
      child: CustomPaint(painter: _ZoomPainter(this)),
    );
  }
}

class _ZoomPainter extends CustomPainter {
  _ZoomPainter(this.tile);
  final _ZoomTile tile;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect region = Rect.fromCenter(center: tile.centre, width: 0.125, height: 0.125);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _paintGround(canvas, size, tile.spec, region: region, interval: 0.005);
    canvas.restore();
    _paintLabel(
      canvas,
      '${tile.title} · seed ${tile.spec.seed} · rough ${tile.spec.roughness}\n'
      'around (${tile.centre.dx}, ${tile.centre.dy}) at 8x',
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x33000000),
    );
  }

  @override
  bool shouldRepaint(_ZoomPainter oldDelegate) => oldDelegate.tile != tile;
}

class _Tile {
  const _Tile(this.title, this.spec, this.route);
  final String title;
  final TerrainSpec spec;
  final RouteSpec route;
}

class _Sheet extends StatelessWidget {
  const _Sheet(this.tiles);
  final List<_Tile> tiles;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: <Widget>[
          for (final _Tile tile in tiles)
            SizedBox(
              width: _tile,
              height: _tile,
              child: CustomPaint(painter: _TerrainPainter(tile)),
            ),
        ],
      ),
    );
  }
}

/// Paints the ground of [spec] over [region] into [size]: a shaded, coloured
/// mesh with contours every [interval], shoreline and snow edge.
void _paintGround(
  Canvas canvas,
  Size size,
  TerrainSpec spec, {
  int n = 128,
  Rect region = Terrain.unit,
  double interval = 0.04,
}) {
  final Terrain terrain = Terrain(spec);
  final double s = size.width / region.width;
  Offset place(Offset p) => (p - region.topLeft) * s;
  final TerrainGrid grid = terrain.grid(n: n, region: region);
  final int side = grid.n + 1;
  final Float32List positions = Float32List(side * side * 2);
  final Int32List colors = Int32List(side * side);
  for (int row = 0; row < side; row++) {
    for (int column = 0; column < side; column++) {
      final int i = row * side + column;
      final Offset p = place(grid.positionOf(column, row));
      positions[i * 2] = p.dx;
      positions[i * 2 + 1] = p.dy;
      colors[i] = _colorOf(spec, grid.heights[i], grid.shades[i], grid.forest[i]).toARGB32();
    }
  }
  final Uint16List indices = Uint16List(grid.n * grid.n * 6);
  int k = 0;
  for (int row = 0; row < grid.n; row++) {
    for (int column = 0; column < grid.n; column++) {
      final int a = row * side + column;
      indices[k++] = a;
      indices[k++] = a + 1;
      indices[k++] = a + side;
      indices[k++] = a + 1;
      indices[k++] = a + side + 1;
      indices[k++] = a + side;
    }
  }
  canvas.drawVertices(
    ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors, indices: indices),
    BlendMode.dst,
    Paint(),
  );

  final Path thin = Path();
  final Path heavy = Path();
  for (final ContourLine line in terrain.contours(interval: interval, n: n, region: region)) {
    if (spec.waterLevel > 0 && line.level <= spec.waterLevel) continue;
    (line.isIndex ? heavy : thin).addPolygon(<Offset>[for (final Offset p in line.points) place(p)], false);
  }
  final bool alpine = spec.look == TerrainLook.alpine;
  final Color ink = alpine ? const Color(0xFF4A5560) : const Color(0xFF6B4A2B);
  canvas.drawPath(
    thin,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = ink.withValues(alpha: 0.42),
  );
  canvas.drawPath(
    heavy,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: 0.62),
  );
  void outline(double level, Color color, double width) {
    final Path path = Path();
    for (final ContourLine line in terrain.isoline(level, n: n, region: region)) {
      path.addPolygon(<Offset>[for (final Offset p in line.points) place(p)], false);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  if (spec.waterLevel > 0) outline(spec.waterLevel, const Color(0xFF3F7FA6), 1.2);
  final double? snow = spec.snowline;
  if (snow != null) outline(snow, const Color(0xFF8FA3B5), 0.9);
}

void _paintLabel(Canvas canvas, String text, {Offset at = const Offset(6, 6), double maxWidth = 360}) {
  final TextPainter label = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(fontFamily: 'Figtree', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E1B16)),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 2,
  )..layout(maxWidth: maxWidth);
  final Rect plate = Rect.fromLTWH(at.dx, at.dy, label.width + 12, label.height + 6);
  canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(6)), Paint()..color = const Color(0xE6FFFFFF));
  label.paint(canvas, at + const Offset(6, 3));
}

void _paintRoute(Canvas canvas, Size size, RouteGeometry g, {Color color = const Color(0xFFB5452A), bool turns = true}) {
  final double s = size.width;
  final Path line = Path()..addPolygon(<Offset>[for (final Offset p in g.points) p * s], false);
  canvas.drawPath(
    line,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.9),
  );
  canvas.drawPath(
    line,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color,
  );
  final Offset start = g.pointAt(0) * s;
  canvas.drawCircle(start, 6, Paint()..color = Colors.white);
  canvas.drawCircle(
    start,
    4.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFF1E4A42),
  );
  if (!turns) return;
  for (final TurnStep step in g.turns) {
    if (step.kind == TurnKind.depart || step.kind == TurnKind.arrive) continue;
    final Offset p = g.pointAt(step.t) * s;
    final String code = switch (step.kind) {
      TurnKind.slightLeft => 'KL',
      TurnKind.left => 'L',
      TurnKind.sharpLeft => 'SL',
      TurnKind.slightRight => 'KR',
      TurnKind.right => 'R',
      TurnKind.sharpRight => 'SR',
      TurnKind.uTurn => 'U',
      TurnKind.depart || TurnKind.arrive => '',
    };
    canvas.drawCircle(p, 8, Paint()..color = const Color(0xFF1E4A42));
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: code,
        style: const TextStyle(fontFamily: 'Figtree', fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    // Which way the path leaves the turn.
    final double b = g.bearingAt(math.min(1, step.t + 0.01));
    canvas.drawLine(
      p,
      p + Offset(math.sin(b), -math.cos(b)) * 14,
      Paint()
        ..strokeWidth = 1.6
        ..color = const Color(0xFF1E4A42),
    );
  }
}

class _TerrainPainter extends CustomPainter {
  _TerrainPainter(this.tile);
  final _Tile tile;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _paintGround(canvas, size, tile.spec);
    final RouteGeometry g = RouteGeometry.of(tile.route);
    _paintRoute(canvas, size, g);
    canvas.restore();
    final RouteStats st = g.stats;
    _paintLabel(
      canvas,
      '${tile.title} · seed ${tile.spec.seed} · rough ${tile.spec.roughness}\n'
      '${st.distanceKm.toStringAsFixed(1)} km · up ${st.ascentM.round()} m · ${g.turns.length - 2} turns',
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x33000000),
    );
  }

  @override
  bool shouldRepaint(_TerrainPainter oldDelegate) => oldDelegate.tile != tile;
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow(this.title, this.route, this.sport);
  final String title;
  final RouteSpec route;
  final Sport sport;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: Row(
        children: <Widget>[
          SizedBox.square(dimension: 196, child: CustomPaint(painter: _ThumbPainter(route))),
          const SizedBox(width: 10),
          Expanded(child: CustomPaint(size: Size.infinite, painter: _ProfilePainter(title, route, sport))),
        ],
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.route);
  final RouteSpec route;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _paintGround(canvas, size, route.terrain, n: 96);
    _paintRoute(canvas, size, RouteGeometry.of(route), turns: false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbPainter oldDelegate) => oldDelegate.route != route;
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter(this.title, this.route, this.sport);
  final String title;
  final RouteSpec route;
  final Sport sport;

  @override
  void paint(Canvas canvas, Size size) {
    final RouteGeometry g = RouteGeometry.of(route);
    final RouteStats st = g.stats;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF3EEE4));
    const double left = 56;
    const double right = 12;
    const double top = 44;
    const double bottom = 26;
    final Rect plot = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    final double lo = st.minAltM;
    final double hi = math.max(st.maxAltM, lo + 1);
    Offset at(double t, double alt) => Offset(plot.left + t * plot.width, plot.bottom - (alt - lo) / (hi - lo) * plot.height);

    final Paint grid = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final double y = plot.top + plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(canvas, '${(hi - (hi - lo) * i / 4).round()} m', Offset(4, y - 7));
    }
    for (int i = 0; i <= 4; i++) {
      final double x = plot.left + plot.width * i / 4;
      _text(canvas, '${(g.distanceKm * i / 4).toStringAsFixed(1)} km', Offset(x - 18, plot.bottom + 6));
    }

    final List<ProfilePoint> profile = g.profile;
    final Path fill = Path()..moveTo(plot.left, plot.bottom);
    final Path line = Path();
    for (int i = 0; i < profile.length; i++) {
      final Offset o = at(profile[i].t, profile[i].alt);
      fill.lineTo(o.dx, o.dy);
      if (i == 0) {
        line.moveTo(o.dx, o.dy);
      } else {
        line.lineTo(o.dx, o.dy);
      }
    }
    fill
      ..lineTo(plot.right, plot.bottom)
      ..close();
    canvas.drawPath(fill, Paint()..color = const Color(0xFFB5452A).withValues(alpha: 0.22));
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFFB5452A),
    );
    // The dense altitude at a few points sits on the profile line.
    for (int i = 0; i <= 8; i++) {
      final double t = i / 8;
      canvas.drawCircle(at(t, g.altitudeAt(t)), 2.4, Paint()..color = const Color(0xFF1E4A42));
    }
    for (final TurnStep step in g.turns) {
      if (step.kind == TurnKind.depart || step.kind == TurnKind.arrive) continue;
      final double x = plot.left + step.t * plot.width;
      canvas.drawLine(Offset(x, plot.bottom), Offset(x, plot.bottom - 6), Paint()..color = const Color(0xFF1E4A42));
    }
    final String time = _clock(st.minutesFor(sport));
    _text(
      canvas,
      '$title · ${route.kind.label} · ${st.distanceKm.toStringAsFixed(1)} km · up ${st.ascentM.round()} m · '
      'down ${st.descentM.round()} m · ${st.minAltM.round()}-${st.maxAltM.round()} m · ${sport.label} $time',
      const Offset(8, 10),
      size: 13,
      weight: FontWeight.w700,
    );
  }

  @override
  bool shouldRepaint(_ProfilePainter oldDelegate) => oldDelegate.route != route;
}

String _clock(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')} h';

void _text(Canvas canvas, String text, Offset at, {double size = 10, FontWeight weight = FontWeight.w500}) {
  final TextPainter tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(fontFamily: 'Figtree', fontSize: size, fontWeight: weight, color: const Color(0xFF2B2620))),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, at);
}

class _NetworkPainter extends CustomPainter {
  _NetworkPainter(this.network, this.path, this.title);
  final TrailNetwork network;
  final PlannedPath path;
  final String title;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _paintGround(canvas, size, network.spec.terrain, n: 96);
    for (final TrailEdge e in network.spec.edges) {
      canvas.drawPath(
        Path()..addPolygon(<Offset>[for (final Offset p in network.polylineOf(e)) p * s], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = e.wayType == WayType.road ? 3 : 1.8
          ..color = (e.wayType == WayType.road ? const Color(0xFF3A3328) : const Color(0xFF6B4A2B)).withValues(alpha: 0.7),
      );
    }
    _paintRoute(canvas, size, path.geometry, color: const Color(0xFFD9822B));
    for (final TrailNode node in network.spec.nodes) {
      final Offset p = node.pos * s;
      canvas.drawCircle(p, 5, Paint()..color = Colors.white);
      canvas.drawCircle(p, 3.5, Paint()..color = const Color(0xFF1E4A42));
      _text(canvas, '${node.name} ${network.altitudeOf(node.pos).round()} m', p + const Offset(7, -6), weight: FontWeight.w700);
    }
    canvas.restore();
    final RouteStats st = path.geometry.stats;
    final String surfaces = path.surfaces.entries.map((MapEntry<Surface, double> e) => '${e.key.label} ${(e.value * 100).round()}%').join(', ');
    _paintLabel(
      canvas,
      '$title · ${path.nodes.map((TrailNode n) => n.name).join(' - ')}\n'
      '${st.distanceKm.toStringAsFixed(1)} km · up ${st.ascentM.round()} m · $surfaces',
    );
  }

  @override
  bool shouldRepaint(_NetworkPainter oldDelegate) => oldDelegate.path != path;
}

Color _ramp(List<Color> stops, double t) {
  final double x = t.clamp(0.0, 1.0) * (stops.length - 1);
  final int i = x.floor().clamp(0, stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], x - i)!;
}

const Map<TerrainLook, List<Color>> _ramps = <TerrainLook, List<Color>>{
  TerrainLook.lush: <Color>[Color(0xFFCFDDB0), Color(0xFFDDE3B5), Color(0xFFEAE3BC), Color(0xFFE6D2A8), Color(0xFFD9BC94)],
  TerrainLook.dry: <Color>[Color(0xFFE9DDB8), Color(0xFFEAD3A4), Color(0xFFE2C08E), Color(0xFFD3A77C), Color(0xFFC2906E)],
  TerrainLook.alpine: <Color>[Color(0xFFC9D6AE), Color(0xFFD8D9B4), Color(0xFFD6CDB4), Color(0xFFC9C3B8), Color(0xFFBFBDBB)],
  TerrainLook.coastal: <Color>[Color(0xFFF0E3BE), Color(0xFFD9E0B2), Color(0xFFDDE0B4), Color(0xFFE6D9AE), Color(0xFFDCC69C)],
};

Color _colorOf(TerrainSpec spec, double h, double shade, double forest) {
  final double water = spec.waterLevel;
  if (water > 0 && h < water) {
    final double depth = ((water - h) / 0.25).clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFFA9D3E6), const Color(0xFF6FAFD0), depth)!;
  }
  final double span = water > 0 ? (h - water) / (1 - water) : h;
  Color c = _ramp(_ramps[spec.look]!, span);
  c = Color.lerp(c, const Color(0xFF7FA66B), forest * 0.6)!;
  final double? snow = spec.snowline;
  if (snow != null && h > snow) c = const Color(0xFFF7F9FB);
  if (shade > 0.5) {
    c = Color.lerp(c, const Color(0xFFFFFFFF), (shade - 0.5) * 0.9)!;
  } else {
    c = Color.lerp(c, const Color(0xFF39424F), (0.5 - shade) * 1.1)!;
  }
  return c;
}
