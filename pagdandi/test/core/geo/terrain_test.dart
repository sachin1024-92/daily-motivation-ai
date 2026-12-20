import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';

/// A small deterministic stream of numbers in 0..1 for sampling points.
class _Sampler {
  _Sampler(this._state);
  int _state;

  double next() {
    _state = (_state * 1103515245 + 12345) & 0x7FFFFFFF;
    return _state / 0x7FFFFFFF;
  }
}

/// Specs covering the range of roughness, with and without landforms.
List<TerrainSpec> _variety() => <TerrainSpec>[
      TerrainSpec(seed: 1, roughness: 0),
      TerrainSpec(seed: 7, roughness: 0.5),
      TerrainSpec(seed: 42, roughness: 1),
      TerrainSpec(
        seed: 14,
        roughness: 0.8,
        landforms: const <Landform>[
          Landform(0.4, 0.6, height: 0.5),
          Landform(0.9, 0.2, radius: 0.3, height: -0.6),
        ],
      ),
    ];

void main() {
  group('determinism', () {
    test('two terrains from equal specs agree to the last bit', () {
      // Separate (non-const) instances, so the memo cannot hand back the same
      // object for both.
      final Terrain a = Terrain(TerrainSpec(seed: 31, roughness: 0.6));
      final Terrain b = Terrain(TerrainSpec(seed: 31, roughness: 0.6));
      expect(identical(a, b), isFalse);
      final _Sampler r = _Sampler(5);
      for (int i = 0; i < 400; i++) {
        final double x = r.next() * 1.4 - 0.2;
        final double y = r.next() * 1.4 - 0.2;
        expect(a.heightAt(x, y), b.heightAt(x, y));
        expect(a.forestAt(x, y), b.forestAt(x, y));
      }
      final TerrainGrid ga = a.grid(n: 24);
      final TerrainGrid gb = b.grid(n: 24);
      expect(ga.heights, gb.heights);
      expect(ga.shades, gb.shades);
    });

    test('repeated calls agree, before and after the caches fill', () {
      final Terrain t = Terrain(TerrainSpec(seed: 99, roughness: 0.4));
      final List<double> first = <double>[
        for (int i = 0; i < 50; i++) t.heightAt(i * 0.021, 1 - i * 0.017),
      ];
      t.grid(n: 48);
      t.contours();
      t.heightAt(250, -900);
      final List<double> again = <double>[
        for (int i = 0; i < 50; i++) t.heightAt(i * 0.021, 1 - i * 0.017),
      ];
      expect(again, first);
    });

    test('the same spec instance gives the same terrain and caches', () {
      const TerrainSpec spec = TerrainSpec(seed: 3);
      final Terrain t = Terrain(spec);
      expect(identical(Terrain(spec), t), isTrue);
      expect(t.spec, same(spec));
      expect(identical(t.grid(n: 20), t.grid(n: 20)), isTrue);
      expect(identical(t.contours(n: 40), t.contours(n: 40)), isTrue);
    });

    test('different seeds give clearly different ground', () {
      final Terrain a = Terrain(TerrainSpec(seed: 1));
      final Terrain b = Terrain(TerrainSpec(seed: 2));
      double sum = 0;
      int count = 0;
      for (int j = 0; j <= 20; j++) {
        for (int i = 0; i <= 20; i++) {
          sum += (a.heightAt(i / 20, j / 20) - b.heightAt(i / 20, j / 20)).abs();
          count++;
        }
      }
      expect(sum / count, greaterThan(0.06));
    });
  });

  group('continuity', () {
    test('a tiny step never moves the ground by more than a tiny amount', () {
      // Random points, each nudged by a hundred-millionth of the map in a
      // random direction. The steepest ground climbs well under 100 units of
      // height per map unit.
      for (final TerrainSpec spec in _variety()) {
        final Terrain t = Terrain(spec);
        final _Sampler r = _Sampler(spec.seed);
        const double step = 1e-8;
        for (int i = 0; i < 3000; i++) {
          final double x = r.next() * 1.2 - 0.1;
          final double y = r.next() * 1.2 - 0.1;
          final double angle = r.next() * 2 * math.pi;
          final double dh = (t.heightAt(x + step * math.cos(angle), y + step * math.sin(angle)) - t.heightAt(x, y)).abs();
          expect(dh, lessThan(100 * step), reason: 'seed ${spec.seed} at ($x, $y)');
        }
      }
    });

    test('no steps hide along long lines across the map', () {
      // Random points rarely land on a step, so walk lines finely instead and
      // home in on every spot where the ground bends unusually fast. A crease
      // shrinks to nothing as the interval halves; a step does not.
      for (final TerrainSpec spec in _variety()) {
        final Terrain t = Terrain(spec);
        for (int line = 0; line < 2; line++) {
          final double y = 0.21 + 0.43 * line + spec.seed * 1e-3;
          const double step = 1e-4;
          const double x0 = -0.05;
          double h0 = t.heightAt(x0, y);
          double h1 = t.heightAt(x0 + step, y);
          for (int i = 2; i <= 11000; i++) {
            final double x = x0 + i * step;
            final double h2 = t.heightAt(x, y);
            if (((h2 - h1) - (h1 - h0)).abs() > 2e-5) {
              double a = x - 2 * step;
              double b = x;
              double ha = t.heightAt(a, y);
              double hb = t.heightAt(b, y);
              for (int k = 0; k < 36; k++) {
                final double m = (a + b) / 2;
                final double hm = t.heightAt(m, y);
                if ((hm - ha).abs() > (hb - hm).abs()) {
                  b = m;
                  hb = hm;
                } else {
                  a = m;
                  ha = hm;
                }
              }
              expect((hb - ha).abs(), lessThan(1e-10), reason: 'seed ${spec.seed}: step near ($a, $y)');
            }
            h0 = h1;
            h1 = h2;
          }
        }
      }
    });

    test('neighbouring grid samples differ by small amounts', () {
      for (final TerrainSpec spec in _variety()) {
        final TerrainGrid g = Terrain(spec).grid(n: 128);
        double worst = 0;
        for (int row = 0; row <= g.n; row++) {
          for (int column = 0; column < g.n; column++) {
            final double d = (g.heights[g.indexOf(column + 1, row)] - g.heights[g.indexOf(column, row)]).abs();
            worst = math.max(worst, d);
          }
        }
        expect(worst, lessThan(0.25), reason: 'seed ${spec.seed}');
      }
    });
  });

  group('surface', () {
    test('heights span about 0..1 and are finite everywhere', () {
      final Terrain t = Terrain(TerrainSpec(seed: 17));
      final TerrainGrid g = t.grid(n: 64);
      final double lo = g.heights.reduce(math.min);
      final double hi = g.heights.reduce(math.max);
      expect(lo, greaterThan(-0.2));
      expect(hi, lessThan(1.3));
      expect(hi - lo, greaterThan(0.3));
      for (final (double, double) p in <(double, double)>[
        (-3, 7),
        (1e6, -1e6),
        (double.nan, 0.5),
        (double.infinity, double.negativeInfinity),
      ]) {
        expect(t.heightAt(p.$1, p.$2).isFinite, isTrue, reason: '$p');
        expect(t.shadeAt(p.$1, p.$2).isFinite, isTrue, reason: '$p');
      }
    });

    test('landforms raise and lower the ground where they are placed', () {
      final Terrain plain = Terrain(TerrainSpec(seed: 8));
      final Terrain formed = Terrain(TerrainSpec(
        seed: 8,
        landforms: const <Landform>[
          Landform(0.3, 0.3, radius: 0.1, height: 0.6),
          Landform(0.7, 0.7, radius: 0.12, height: -0.5),
        ],
      ));
      expect(formed.heightAt(0.3, 0.3) - plain.heightAt(0.3, 0.3), closeTo(0.6, 0.15));
      expect(formed.heightAt(0.7, 0.7) - plain.heightAt(0.7, 0.7), closeTo(-0.5, 0.15));
      // Far from both, the ground is barely touched.
      expect((formed.heightAt(0.95, 0.05) - plain.heightAt(0.95, 0.05)).abs(), lessThan(0.05));
    });

    test('shade is exactly 0.5 on flat ground and near it on gentle ground', () {
      expect(Terrain.shadeOf(Offset.zero), 0.5);
      // Facing the light (rising to the south-east) is brighter, facing away
      // darker.
      expect(Terrain.shadeOf(const Offset(2, 2)), greaterThan(0.6));
      expect(Terrain.shadeOf(const Offset(-2, -2)), lessThan(0.4));
      final Terrain t = Terrain(TerrainSpec(seed: 4, roughness: 0));
      final _Sampler r = _Sampler(11);
      int gentle = 0;
      for (int i = 0; i < 600; i++) {
        final double x = r.next();
        final double y = r.next();
        final Offset g = t.gradientAt(x, y);
        expect(t.shadeAt(x, y), closeTo(Terrain.shadeOf(g), 1e-12));
        // A slope of 0.5 over the map is about as gentle as hills get: the
        // light can move the shade by little more than a tenth there.
        if (g.distance < 0.5) {
          gentle++;
          expect(t.shadeAt(x, y), closeTo(0.5, 0.14));
        }
      }
      expect(gentle, greaterThan(5));
      final TerrainGrid grid = t.grid(n: 32);
      for (final double s in grid.shades) {
        expect(s, inInclusiveRange(0, 1));
      }
    });

    test('water and snow follow their levels', () {
      final Terrain wet = Terrain(TerrainSpec(
        seed: 7,
        waterLevel: 0.3,
        snowline: 0.75,
        landforms: const <Landform>[Landform(0.5, 0.55, radius: 0.2, height: -0.5)],
      ));
      final Terrain dry = Terrain(TerrainSpec(seed: 7));
      final _Sampler r = _Sampler(3);
      int water = 0;
      int snow = 0;
      for (int i = 0; i < 1500; i++) {
        final double x = r.next();
        final double y = r.next();
        final double h = wet.heightAt(x, y);
        expect(wet.isWater(x, y), h < 0.3);
        expect(wet.isSnow(x, y), h > 0.75);
        expect(dry.isWater(x, y), isFalse);
        expect(dry.isSnow(x, y), isFalse);
        if (wet.isWater(x, y)) water++;
        if (wet.isSnow(x, y)) snow++;
      }
      expect(water, greaterThan(0), reason: 'the basin should hold a lake');
      expect(wet.isWater(0.5, 0.55), isTrue);
      expect(snow + water, lessThan(1500));
    });

    test('forest is 0..1 and never on water or snow', () {
      final Terrain t = Terrain(TerrainSpec(
        seed: 21,
        forest: 0.9,
        waterLevel: 0.35,
        snowline: 0.7,
      ));
      final _Sampler r = _Sampler(9);
      int wooded = 0;
      for (int i = 0; i < 1500; i++) {
        final double x = r.next();
        final double y = r.next();
        final double f = t.forestAt(x, y);
        expect(f, inInclusiveRange(0, 1));
        if (t.isWater(x, y) || t.isSnow(x, y)) expect(f, 0);
        if (f > 0.5) wooded++;
      }
      expect(wooded, greaterThan(100));
      final TerrainGrid g = t.grid(n: 40);
      for (int i = 0; i < g.heights.length; i++) {
        if (g.heights[i] < 0.35 || g.heights[i] > 0.7) expect(g.forest[i], 0);
      }
      expect(Terrain(TerrainSpec(seed: 21, forest: 0)).forestAt(0.5, 0.5), 0);
    });
  });

  group('grid', () {
    test('dimensions and orientation', () {
      final Terrain t = Terrain(TerrainSpec(seed: 12));
      const Rect region = Rect.fromLTWH(0.2, 0.1, 0.5, 0.4);
      final TerrainGrid g = t.grid(n: 16, region: region);
      expect(g.n, 16);
      expect(g.region, region);
      expect(g.heights.length, 17 * 17);
      expect(g.shades.length, 17 * 17);
      expect(g.forest.length, 17 * 17);
      expect(g.positionOf(0, 0), region.topLeft);
      expect(g.positionOf(16, 0), region.topRight);
      expect(g.positionOf(0, 16), region.bottomLeft);
      expect(g.positionOf(16, 16), region.bottomRight);
      // Row 0 is the north edge, columns run west to east.
      for (final (int, int) cell in <(int, int)>[(0, 0), (16, 0), (3, 11), (16, 16)]) {
        final Offset p = g.positionOf(cell.$1, cell.$2);
        expect(g.heights[cell.$2 * 17 + cell.$1], closeTo(t.heightAt(p.dx, p.dy), 1e-6));
      }
    });

    test('bad arguments fall back to something sensible', () {
      final Terrain t = Terrain(TerrainSpec(seed: 12));
      expect(t.grid(n: 0).n, 1);
      expect(t.grid(n: 100000).n, lessThanOrEqualTo(512));
      expect(t.grid(n: 8, region: const Rect.fromLTWH(0, 0, 0, 1)).region, Terrain.unit);
      expect(t.contours(interval: 0), isEmpty);
      expect(t.contours(interval: double.nan), isEmpty);
      expect(t.isoline(double.nan), isEmpty);
    });
  });

  group('contours', () {
    for (final TerrainSpec spec in _variety()) {
      test('lines of seed ${spec.seed} are well formed and lie on their level', () {
        final Terrain t = Terrain(spec);
        const double interval = 0.04;
        final List<ContourLine> lines = t.contours();
        expect(lines, isNotEmpty);
        int points = 0;
        int close = 0;
        for (final ContourLine line in lines) {
          expect(line.points.length, greaterThanOrEqualTo(3));
          final double k = line.level / interval;
          expect(k, closeTo(k.roundToDouble(), 1e-6), reason: 'levels are multiples of the interval');
          expect(line.isIndex, k.round() % 5 == 0);
          for (int i = 1; i < line.points.length; i++) {
            expect(line.points[i], isNot(line.points[i - 1]), reason: 'no repeated points');
          }
          if (line.closed) {
            expect(line.points.first, line.points.last);
            expect(line.points.length, greaterThanOrEqualTo(4));
          } else {
            bool onEdge(Offset p) =>
                p.dx.abs() < 1e-9 || (p.dx - 1).abs() < 1e-9 || p.dy.abs() < 1e-9 || (p.dy - 1).abs() < 1e-9;
            expect(onEdge(line.points.first) && onEdge(line.points.last), isTrue,
                reason: 'an open line runs from edge to edge');
          }
          for (final Offset p in line.points) {
            // Between samples the line is interpolated, so on rugged ground
            // a point can sit a little off its level, never far.
            final double error = (t.heightAt(p.dx, p.dy) - line.level).abs();
            expect(error, lessThan(2 * interval), reason: 'point $p of level ${line.level}');
            points++;
            if (error < interval / 4) close++;
          }
        }
        expect(close / points, greaterThan(0.9));
      });
    }

    test('the shoreline isoline sits on the water level', () {
      final Terrain t = Terrain(TerrainSpec(
        seed: 7,
        waterLevel: 0.3,
        landforms: const <Landform>[Landform(0.5, 0.55, radius: 0.2, height: -0.5)],
      ));
      final List<ContourLine> shore = t.isoline(0.3);
      expect(shore, isNotEmpty);
      for (final ContourLine line in shore) {
        expect(line.level, 0.3);
        expect(line.isIndex, isFalse);
        for (final Offset p in line.points) {
          expect(t.heightAt(p.dx, p.dy), closeTo(0.3, 0.03));
        }
      }
    });

    test('a single peak gives closed rings that really close', () {
      final Terrain t = Terrain(TerrainSpec(
        seed: 5,
        roughness: 0,
        landforms: const <Landform>[Landform(0.5, 0.5, radius: 0.08, height: 1.5)],
      ));
      final List<ContourLine> rings = t
          .contours(interval: 0.1)
          .where((ContourLine l) => l.level > 1.2)
          .toList();
      expect(rings, isNotEmpty);
      for (final ContourLine ring in rings) {
        expect(ring.closed, isTrue);
        expect(ring.points.first, ring.points.last);
      }
    });
  });

  test('performance: contours at the default resolution take well under a second', () {
    final Stopwatch watch = Stopwatch()..start();
    final Terrain t = Terrain(TerrainSpec(seed: 1234, roughness: 0.7));
    final List<ContourLine> lines = t.contours();
    watch.stop();
    expect(lines, isNotEmpty);
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });
}
