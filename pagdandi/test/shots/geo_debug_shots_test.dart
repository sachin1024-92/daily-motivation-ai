import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';

import '../support/shots.dart';

/// Debug pictures of the map engine: what the terrain, the contours and the
/// routes it produces actually look like. Run with `PG_SHOTS=1` to write the
/// PNGs; without it this is a smoke test of the same code paths.

const double _tile = 380;

const TerrainSpec _lush = TerrainSpec(
  seed: 11,
  roughness: 0.2,
  forest: 0.7,
);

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
  waterLevel: 0.3,
  landforms: <Landform>[Landform(0.5, 0.55, radius: 0.2, height: -0.5)],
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

void main() {
  testShot('terrain looks like topography', (tester) async {
    await pumpBare(
      tester,
      const _Sheet(<_Tile>[
        _Tile('Gentle lush hills', _lush),
        _Tile('Rugged alpine, snowline', _alpine),
        _Tile('Reservoir', _reservoir),
        _Tile('Dry plateau', _plateau),
        _Tile('Coast', _coast),
        _Tile('Defaults', _plain),
      ]),
    );
    expect(find.byType(CustomPaint), findsWidgets);
    await shot(tester, 'geo_terrain');
  }, size: const Size(1180, 800));
}

class _Tile {
  const _Tile(this.title, this.spec);
  final String title;
  final TerrainSpec spec;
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

class _TerrainPainter extends CustomPainter {
  _TerrainPainter(this.tile);
  final _Tile tile;

  @override
  void paint(Canvas canvas, Size size) {
    final TerrainSpec spec = tile.spec;
    final Terrain terrain = Terrain(spec);
    final double s = size.width;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final TerrainGrid grid = terrain.grid(n: 128);
    final int side = grid.n + 1;
    final Float32List positions = Float32List(side * side * 2);
    final Int32List colors = Int32List(side * side);
    for (int row = 0; row < side; row++) {
      for (int column = 0; column < side; column++) {
        final int i = row * side + column;
        final Offset p = grid.positionOf(column, row);
        positions[i * 2] = p.dx * s;
        positions[i * 2 + 1] = p.dy * s;
        colors[i] = _colorOf(
          spec,
          grid.heights[i],
          grid.shades[i],
          grid.forest[i],
        ).toARGB32();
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
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        positions,
        colors: colors,
        indices: indices,
      ),
      BlendMode.dst,
      Paint(),
    );

    final Path thin = Path();
    final Path heavy = Path();
    for (final ContourLine line in terrain.contours()) {
      if (spec.waterLevel > 0 && line.level <= spec.waterLevel) continue;
      (line.isIndex ? heavy : thin).addPolygon(
        <Offset>[for (final Offset p in line.points) p * s],
        false,
      );
    }
    final bool snowy = spec.look == TerrainLook.alpine;
    final Color ink = snowy ? const Color(0xFF4A5560) : const Color(0xFF6B4A2B);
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

    if (spec.waterLevel > 0) {
      final Path shore = Path();
      for (final ContourLine line in terrain.isoline(spec.waterLevel)) {
        shore.addPolygon(
          <Offset>[for (final Offset p in line.points) p * s],
          false,
        );
      }
      canvas.drawPath(
        shore,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF3F7FA6),
      );
    }

    canvas.restore();
    final TextPainter label = TextPainter(
      text: TextSpan(
        text: '${tile.title}  ·  seed ${spec.seed}  ·  rough ${spec.roughness}',
        style: const TextStyle(
          fontFamily: 'Figtree',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1E1B16),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: s - 16);
    final Rect plate = Rect.fromLTWH(6, 6, label.width + 12, label.height + 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(6)),
      Paint()..color = const Color(0xE6FFFFFF),
    );
    label.paint(canvas, const Offset(12, 9));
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

Color _ramp(List<Color> stops, double t) {
  final double x = t.clamp(0.0, 1.0) * (stops.length - 1);
  final int i = x.floor().clamp(0, stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], x - i)!;
}

const Map<TerrainLook, List<Color>> _ramps = <TerrainLook, List<Color>>{
  TerrainLook.lush: <Color>[
    Color(0xFFCFDDB0),
    Color(0xFFDDE3B5),
    Color(0xFFEAE3BC),
    Color(0xFFE6D2A8),
    Color(0xFFD9BC94),
  ],
  TerrainLook.dry: <Color>[
    Color(0xFFE9DDB8),
    Color(0xFFEAD3A4),
    Color(0xFFE2C08E),
    Color(0xFFD3A77C),
    Color(0xFFC2906E),
  ],
  TerrainLook.alpine: <Color>[
    Color(0xFFC9D6AE),
    Color(0xFFD8D9B4),
    Color(0xFFD6CDB4),
    Color(0xFFC9C3B8),
    Color(0xFFBFBDBB),
  ],
  TerrainLook.coastal: <Color>[
    Color(0xFFF0E3BE),
    Color(0xFFD9E0B2),
    Color(0xFFDDE0B4),
    Color(0xFFE6D9AE),
    Color(0xFFDCC69C),
  ],
};

Color _colorOf(TerrainSpec spec, double h, double shade, double forest) {
  final double water = spec.waterLevel;
  if (water > 0 && h < water) {
    final double depth = ((water - h) / 0.25).clamp(0.0, 1.0);
    return Color.lerp(
      const Color(0xFFA9D3E6),
      const Color(0xFF6FAFD0),
      depth,
    )!;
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
