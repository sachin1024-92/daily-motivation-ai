import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/polyline.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';

const TerrainSpec _hills = TerrainSpec(seed: 2024, roughness: 0.5);

const TerrainSpec _lake = TerrainSpec(
  seed: 77,
  waterLevel: 0.3,
  landforms: <Landform>[Landform(0.5, 0.5, radius: 0.18, height: -0.5)],
);

const RouteSpec _summit = RouteSpec(
  terrain: _hills,
  points: <Offset>[
    Offset(0.15, 0.85),
    Offset(0.3, 0.7),
    Offset(0.36, 0.52),
    Offset(0.5, 0.42),
    Offset(0.62, 0.3),
    Offset(0.78, 0.2),
  ],
  kind: RouteKind.outAndBack,
  distanceKm: 11,
  minAlt: 760,
  maxAlt: 1646,
);

const RouteSpec _loop = RouteSpec(
  terrain: _lake,
  points: <Offset>[
    Offset(0.2, 0.2),
    Offset(0.5, 0.12),
    Offset(0.82, 0.25),
    Offset(0.86, 0.6),
    Offset(0.6, 0.86),
    Offset(0.22, 0.75),
  ],
  kind: RouteKind.loop,
  distanceKm: 26,
  minAlt: 590,
  maxAlt: 760,
);

const RouteSpec _traverse = RouteSpec(
  terrain: _hills,
  points: <Offset>[
    Offset(0.1, 0.5),
    Offset(0.3, 0.35),
    Offset(0.5, 0.4),
    Offset(0.7, 0.3),
    Offset(0.9, 0.45),
  ],
  kind: RouteKind.pointToPoint,
  distanceKm: 16,
  minAlt: 880,
  maxAlt: 1312,
);

const RouteSpec _straightLoop = RouteSpec(
  terrain: _hills,
  points: <Offset>[Offset(0.2, 0.2), Offset(0.8, 0.2), Offset(0.8, 0.8), Offset(0.2, 0.8)],
  kind: RouteKind.loop,
  distanceKm: 8,
  minAlt: 100,
  maxAlt: 300,
  smooth: false,
);

const List<RouteSpec> _all = <RouteSpec>[_summit, _loop, _traverse, _straightLoop];

/// A summit hike drawn the way a walker goes: up a valley, then along the
/// spur to the top of a rugged massif.
const RouteSpec _spurClimb = RouteSpec(
  terrain: TerrainSpec(
    seed: 42,
    roughness: 0.9,
    snowline: 0.8,
    look: TerrainLook.alpine,
    landforms: <Landform>[Landform(0.56, 0.4, radius: 0.2, height: 0.45)],
  ),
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

RouteSpec _line(Offset from, Offset to, {bool smooth = true}) => RouteSpec(
      terrain: _hills,
      points: <Offset>[from, to],
      kind: RouteKind.pointToPoint,
      distanceKm: 5,
      minAlt: 0,
      maxAlt: 100,
      smooth: smooth,
    );

double _angleBetween(double a, double b) {
  double d = (a - b).abs() % (2 * math.pi);
  if (d > math.pi) d = 2 * math.pi - d;
  return d;
}

/// Every answer [g] gives is a finite number in range, whatever t is asked.
void _expectSane(RouteGeometry g, String why) {
  bool finite(double v) => v.isFinite;
  expect(g.points, isNotEmpty, reason: why);
  for (final Offset p in g.points) {
    expect(finite(p.dx) && finite(p.dy), isTrue, reason: why);
  }
  expect(finite(g.distanceKm) && finite(g.kmPerUnit), isTrue, reason: why);
  expect(finite(g.bounds.width) && finite(g.bounds.height), isTrue, reason: why);
  for (final double t in <double>[
    double.nan,
    double.negativeInfinity,
    -1,
    0,
    1e-12,
    0.25,
    0.5,
    0.999999,
    1,
    2,
    double.infinity,
  ]) {
    final Offset p = g.pointAt(t);
    expect(finite(p.dx) && finite(p.dy), isTrue, reason: '$why pointAt($t)');
    expect(g.bearingAt(t), inInclusiveRange(0, 2 * math.pi), reason: '$why bearingAt($t)');
    expect(finite(g.altitudeAt(t)), isTrue, reason: '$why altitudeAt($t)');
    final RouteStats s = g.statsUpTo(t);
    expect(
      <double>[s.distanceKm, s.ascentM, s.descentM, s.minAltM, s.maxAltM].every(finite),
      isTrue,
      reason: '$why statsUpTo($t)',
    );
    expect(s.ascentM, greaterThanOrEqualTo(0), reason: why);
    expect(s.descentM, greaterThanOrEqualTo(0), reason: why);
    expect(g.pointsUpTo(t), isNotEmpty, reason: why);
  }
  expect(g.profile.length, 161, reason: why);
  expect(g.profile.every((ProfilePoint p) => finite(p.alt) && finite(p.km)), isTrue, reason: why);
  expect(g.turns.first.kind, TurnKind.depart, reason: why);
  expect(g.turns.last.kind, TurnKind.arrive, reason: why);
  expect(finite(g.altitudeOf(const Offset(0.3, 0.3))), isTrue, reason: why);
}

void main() {
  group('shape and scale', () {
    test('the distance is exactly the spec', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        expect(g.distanceKm, spec.distanceKm);
        expect(g.stats.distanceKm, spec.distanceKm);
        double length = 0;
        for (int i = 1; i < g.points.length; i++) {
          length += (g.points[i] - g.points[i - 1]).distance;
        }
        expect(length * g.kmPerUnit, closeTo(spec.distanceKm, 1e-9));
        expect(g.profile.last.km, closeTo(spec.distanceKm, 1e-9));
      }
    });

    test('the dense polyline has about a thousand evenly spaced points', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        expect(g.points.length, inInclusiveRange(600, 1200));
        final List<double> steps = <double>[
          for (int i = 1; i < g.points.length; i++) (g.points[i] - g.points[i - 1]).distance,
        ];
        final double mean = steps.reduce((double a, double b) => a + b) / steps.length;
        for (final double s in steps) {
          expect(s, inInclusiveRange(mean * 0.5, mean * 1.5));
        }
      }
    });

    test('the same spec instance gives the same object', () {
      expect(identical(RouteGeometry.of(_summit), RouteGeometry.of(_summit)), isTrue);
      expect(RouteGeometry.of(_summit).terrain, same(_hills));
    });

    test('a loop ends where it starts and an out-and-back comes back', () {
      for (final RouteSpec spec in <RouteSpec>[_loop, _straightLoop, _summit]) {
        final RouteGeometry g = RouteGeometry.of(spec);
        expect(g.points.last, g.points.first);
        expect(g.pointAt(1), g.pointAt(0));
      }
      final RouteGeometry out = RouteGeometry.of(_summit);
      final int n = out.points.length;
      for (int i = 0; i < n; i++) {
        expect(out.points[i], out.points[n - 1 - i]);
      }
      // The far end of an out-and-back is its last control point.
      expect((out.pointAt(0.5) - _summit.points.last).distance, lessThan(1e-9));
    });

    test('pointAt runs from end to end and clamps t', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        expect(g.pointAt(0), g.points.first);
        expect(g.pointAt(1), g.points.last);
        expect(g.pointAt(-3), g.pointAt(0));
        expect(g.pointAt(7), g.pointAt(1));
        expect(g.pointAt(double.nan), g.pointAt(0));
        expect(g.points.first, spec.points.first);
      }
      final RouteGeometry p2p = RouteGeometry.of(_traverse);
      expect(p2p.points.last, _traverse.points.last);
      // Halfway in distance is halfway along the polyline.
      final RouteGeometry square = RouteGeometry.of(_straightLoop);
      expect((square.pointAt(0.5) - const Offset(0.8, 0.8)).distance, lessThan(1e-9));
      expect((square.pointAt(0.125) - const Offset(0.5, 0.2)).distance, lessThan(1e-9));
    });

    test('bounds hold every point', () {
      final RouteGeometry g = RouteGeometry.of(_loop);
      for (final Offset p in g.points) {
        expect(p.dx, inInclusiveRange(g.bounds.left, g.bounds.right));
        expect(p.dy, inInclusiveRange(g.bounds.top, g.bounds.bottom));
      }
      final RouteGeometry square = RouteGeometry.of(_straightLoop);
      expect(square.bounds.left, closeTo(0.2, 1e-12));
      expect(square.bounds.bottom, closeTo(0.8, 1e-12));
    });

    test('bearings point the right way on straight routes', () {
      const Map<String, (Offset, Offset, double)> cases = <String, (Offset, Offset, double)>{
        'north': (Offset(0.5, 0.8), Offset(0.5, 0.2), 0),
        'east': (Offset(0.2, 0.5), Offset(0.8, 0.5), math.pi / 2),
        'south': (Offset(0.5, 0.2), Offset(0.5, 0.8), math.pi),
        'west': (Offset(0.8, 0.5), Offset(0.2, 0.5), 3 * math.pi / 2),
        'north-east': (Offset(0.2, 0.8), Offset(0.8, 0.2), math.pi / 4),
        'south-west': (Offset(0.8, 0.2), Offset(0.2, 0.8), 5 * math.pi / 4),
        'north-west': (Offset(0.8, 0.8), Offset(0.2, 0.2), 7 * math.pi / 4),
      };
      cases.forEach((String name, (Offset, Offset, double) c) {
        for (final bool smooth in <bool>[true, false]) {
          final RouteGeometry g = RouteGeometry.of(_line(c.$1, c.$2, smooth: smooth));
          for (final double t in <double>[0, 0.3, 0.5, 1]) {
            final double b = g.bearingAt(t);
            expect(b, inInclusiveRange(0, 2 * math.pi));
            expect(_angleBetween(b, c.$3), lessThan(1e-6), reason: '$name at $t');
          }
        }
      });
    });

    test('pointsUpTo grows with t', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        int count = 0;
        double length = 0;
        for (int k = 0; k <= 50; k++) {
          final double t = k / 50;
          final List<Offset> part = g.pointsUpTo(t);
          expect(part.length, greaterThanOrEqualTo(count));
          expect(part.first, g.points.first);
          expect((part.last - g.pointAt(t)).distance, lessThan(1e-12));
          double l = 0;
          for (int i = 1; i < part.length; i++) {
            l += (part[i] - part[i - 1]).distance;
          }
          expect(l, greaterThanOrEqualTo(length - 1e-12));
          expect(l * g.kmPerUnit, closeTo(t * g.distanceKm, 1e-6));
          count = part.length;
          length = l;
        }
        expect(g.pointsUpTo(1), g.points);
        expect(g.pointsUpTo(0), <Offset>[g.points.first]);
      }
    });
  });

  group('altitude and climbing', () {
    test('the altitude range is exactly the spec', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        expect(g.stats.minAltM, closeTo(spec.minAlt, 1e-6));
        expect(g.stats.maxAltM, closeTo(spec.maxAlt, 1e-6));
        double lo = double.infinity;
        double hi = double.negativeInfinity;
        for (int k = 0; k <= 2000; k++) {
          final double a = g.altitudeAt(k / 2000);
          lo = math.min(lo, a);
          hi = math.max(hi, a);
        }
        expect(lo, greaterThanOrEqualTo(spec.minAlt - 1e-6));
        expect(hi, lessThanOrEqualTo(spec.maxAlt + 1e-6));
        expect(lo, closeTo(spec.minAlt, 0.02 * (spec.maxAlt - spec.minAlt)));
        expect(hi, closeTo(spec.maxAlt, 0.02 * (spec.maxAlt - spec.minAlt)));
        for (final ProfilePoint p in g.profile) {
          expect(p.alt, inInclusiveRange(spec.minAlt - 1e-6, spec.maxAlt + 1e-6));
        }
      }
    });

    test('altitudeOf puts any point on the same scale as the route', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        final double range = spec.maxAlt - spec.minAlt;
        // The route's altitudes are the ground under its points, so the two
        // agree at every point of the line and differ only by how the ground
        // bends between two points a metre or so apart...
        final List<double> along = arcLengths(g.points);
        for (int i = 0; i < g.points.length; i += 37) {
          expect(
            g.altitudeAt(along[i] / along.last),
            closeTo(g.altitudeOf(g.points[i]), 1e-6 * range),
            reason: '${spec.kind} point $i',
          );
        }
        double sum = 0;
        double worst = 0;
        for (int k = 0; k <= 400; k++) {
          final double t = k / 400;
          final double d = (g.altitudeOf(g.pointAt(t)) - g.altitudeAt(t)).abs();
          sum += d;
          worst = math.max(worst, d);
        }
        expect(sum / 401, lessThan(0.001 * range), reason: '${spec.kind}');
        expect(worst, lessThan(0.01 * range), reason: '${spec.kind}');
        // ...and they agree exactly where the route is lowest and highest.
        double lowest = double.infinity;
        double highest = double.negativeInfinity;
        for (final Offset p in g.points) {
          lowest = math.min(lowest, g.altitudeOf(p));
          highest = math.max(highest, g.altitudeOf(p));
        }
        expect(lowest, closeTo(spec.minAlt, 1e-6));
        expect(highest, closeTo(spec.maxAlt, 1e-6));
      }
      // Higher ground reads higher.
      final RouteGeometry g = RouteGeometry.of(_traverse);
      final Terrain terrain = Terrain(_hills);
      const Offset a = Offset(0.2, 0.2);
      const Offset b = Offset(0.7, 0.7);
      expect(g.altitudeOf(a) > g.altitudeOf(b), terrain.heightAt(a.dx, a.dy) > terrain.heightAt(b.dx, b.dy));
    });

    test('the profile has 161 evenly spaced samples from 0 to 1', () {
      for (final RouteSpec spec in _all) {
        final List<ProfilePoint> profile = RouteGeometry.of(spec).profile;
        expect(profile.length, 161);
        for (int k = 0; k < 161; k++) {
          expect(profile[k].t, closeTo(k / 160, 1e-12));
          expect(profile[k].km, closeTo(spec.distanceKm * k / 160, 1e-9));
          expect(profile[k].alt.isFinite, isTrue);
        }
        expect(profile.first.t, 0);
        expect(profile.last.t, 1);
      }
    });

    test('an out-and-back profile is a mirror image and climbs as much as it descends', () {
      for (final bool smooth in <bool>[true, false]) {
        final RouteSpec spec = RouteSpec(
          terrain: _summit.terrain,
          points: _summit.points,
          kind: RouteKind.outAndBack,
          distanceKm: _summit.distanceKm,
          minAlt: _summit.minAlt,
          maxAlt: _summit.maxAlt,
          smooth: smooth,
        );
        final RouteGeometry g = RouteGeometry.of(spec);
        final List<ProfilePoint> p = g.profile;
        for (int k = 0; k <= 160; k++) {
          expect(p[k].alt, closeTo(p[160 - k].alt, 1e-6), reason: 'smooth $smooth, sample $k');
        }
        for (int k = 0; k <= 100; k++) {
          final double t = k / 200;
          expect((g.pointAt(t) - g.pointAt(1 - t)).distance, lessThan(1e-9));
          expect(g.altitudeAt(t), closeTo(g.altitudeAt(1 - t), 1e-6));
        }
        expect(g.stats.ascentM, closeTo(g.stats.descentM, 1));
        expect(g.stats.ascentM, greaterThanOrEqualTo(spec.maxAlt - spec.minAlt - 1));
        // The way back climbs what the way out came down.
        final RouteStats out = g.statsUpTo(0.5);
        expect(out.ascentM + out.descentM, closeTo(g.stats.ascentM, 1), reason: 'smooth $smooth');
      }
    });

    test('the profile reaches the lowest and the highest altitude', () {
      for (final RouteSpec spec in <RouteSpec>[..._all, _spurClimb]) {
        final List<double> alts = <double>[
          for (final ProfilePoint p in RouteGeometry.of(spec).profile) p.alt,
        ];
        expect(alts.reduce(math.min), closeTo(spec.minAlt, 1e-6), reason: '${spec.kind}');
        expect(alts.reduce(math.max), closeTo(spec.maxAlt, 1e-6), reason: '${spec.kind}');
      }
    });

    test('climbing minus descending is the change in altitude', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        final RouteStats s = g.stats;
        expect(s.ascentM, greaterThanOrEqualTo(0));
        expect(s.descentM, greaterThanOrEqualTo(0));
        expect(s.ascentM - s.descentM, closeTo(g.altitudeAt(1) - g.altitudeAt(0), 1));
        if (spec.kind != RouteKind.pointToPoint) expect(s.ascentM, closeTo(s.descentM, 1));
      }
    });

    test('statsUpTo grows with t and ends at the full stats', () {
      for (final RouteSpec spec in _all) {
        final RouteGeometry g = RouteGeometry.of(spec);
        RouteStats previous = g.statsUpTo(0);
        expect(previous.distanceKm, 0);
        expect(previous.ascentM, 0);
        expect(previous.descentM, 0);
        expect(previous.minAltM, closeTo(g.altitudeAt(0), 1e-9));
        for (int k = 1; k <= 997; k++) {
          final RouteStats s = g.statsUpTo(k / 997);
          expect(s.distanceKm, greaterThanOrEqualTo(previous.distanceKm));
          expect(s.ascentM, greaterThanOrEqualTo(previous.ascentM - 1e-9));
          expect(s.descentM, greaterThanOrEqualTo(previous.descentM - 1e-9));
          expect(s.minAltM, lessThanOrEqualTo(previous.minAltM + 1e-9));
          expect(s.maxAltM, greaterThanOrEqualTo(previous.maxAltM - 1e-9));
          previous = s;
        }
        final RouteStats whole = g.stats;
        final RouteStats end = g.statsUpTo(1);
        expect(end.distanceKm, whole.distanceKm);
        expect(end.ascentM, whole.ascentM);
        expect(end.descentM, whole.descentM);
        expect(end.minAltM, whole.minAltM);
        expect(end.maxAltM, whole.maxAltM);
        expect(g.statsUpTo(4).ascentM, whole.ascentM);
      }
    });

    test('minutesFor uses the sport estimate on the route numbers', () {
      final RouteStats s = RouteGeometry.of(_summit).stats;
      for (final Sport sport in Sport.values) {
        expect(s.minutesFor(sport), sport.minutesFor(s.distanceKm, s.ascentM, s.descentM));
      }
    });

    test('flat ground stays at the lowest altitude', () {
      const RouteSpec flat = RouteSpec(
        terrain: TerrainSpec(seed: 5, waterLevel: 5),
        points: <Offset>[Offset(0.2, 0.2), Offset(0.8, 0.8)],
        kind: RouteKind.pointToPoint,
        distanceKm: 3,
        minAlt: 2,
        maxAlt: 60,
      );
      final RouteGeometry g = RouteGeometry.of(flat);
      expect(g.stats.minAltM, 2);
      expect(g.stats.maxAltM, 2);
      expect(g.stats.ascentM, 0);
      expect(g.stats.descentM, 0);
    });
  });

  group('credible climbing', () {
    test('a line that follows the ground climbs about its range', () {
      final RouteStats s = RouteGeometry.of(_spurClimb).stats;
      const double range = 3810 - 1950;
      expect(s.ascentM, inInclusiveRange(range, 1.15 * range));
      expect(s.descentM, closeTo(s.ascentM, 1));
    });

    test('the climb is the ground under the line, read at the profile spacing', () {
      for (final RouteSpec spec in <RouteSpec>[_spurClimb, _summit, _loop, _straightLoop]) {
        final RouteGeometry g = RouteGeometry.of(spec);
        final (double groundUp, double _) = climbOf(<double>[for (final Offset p in g.points) g.altitudeOf(p)]);
        final RouteStats s = g.stats;
        // Read at the 161 samples of the profile, the smallest ups and downs
        // of the ground drop out, so the route climbs a little less than the
        // bare ground under its thousand points, but most of it.
        expect(s.ascentM, lessThanOrEqualTo(groundUp), reason: '${spec.kind}');
        expect(s.ascentM, greaterThan(0.7 * groundUp), reason: '${spec.kind}');
        // A round trip that reaches both ends of its range climbs it all.
        expect(s.ascentM, greaterThanOrEqualTo(spec.maxAlt - spec.minAlt - 1e-6), reason: '${spec.kind}');
      }
    });

    test('fromPolyline reads the ground the same way and keeps its ends', () {
      final RouteGeometry spec = RouteGeometry.of(_spurClimb);
      final List<Offset> way = spec.points.sublist(0, spec.points.length ~/ 2 + 1);
      final RouteGeometry free = RouteGeometry.fromPolyline(
        points: way,
        kmPerUnit: spec.kmPerUnit,
        altitudeAt: spec.altitudeOf,
      );
      expect(free.altitudeAt(0), spec.altitudeOf(way.first));
      expect(free.altitudeAt(1), spec.altitudeOf(way.last));
      // The way out does nearly all the climbing of the round trip.
      expect(free.stats.ascentM, closeTo(spec.stats.ascentM, 0.05 * spec.stats.ascentM));
      expect(free.stats.maxAltM, closeTo(3810, 1e-6));
    });
  });

  group('turns', () {
    test('steps are sorted and bracketed by depart and arrive', () {
      for (final RouteSpec spec in _all) {
        final List<TurnStep> turns = RouteGeometry.of(spec).turns;
        expect(turns.length, inInclusiveRange(2, 26));
        expect(turns.first.kind, TurnKind.depart);
        expect(turns.first.t, 0);
        expect(turns.first.label, 'Head out');
        expect(turns.last.kind, TurnKind.arrive);
        expect(turns.last.t, 1);
        expect(turns.last.km, spec.distanceKm);
        expect(turns.last.label, 'Arrive');
        for (int i = 1; i < turns.length; i++) {
          expect(turns[i].t, greaterThan(turns[i - 1].t));
        }
        for (final TurnStep step in turns.sublist(1, turns.length - 1)) {
          expect(step.kind, isNot(anyOf(TurnKind.depart, TurnKind.arrive)));
          expect(step.km, closeTo(step.t * spec.distanceKm, 1e-9));
        }
      }
    });

    test('a right angle is one turn, the right way, in the right place', () {
      RouteSpec corner(List<Offset> points) => RouteSpec(
            terrain: _hills,
            points: points,
            kind: RouteKind.pointToPoint,
            distanceKm: 4,
            minAlt: 0,
            maxAlt: 50,
            smooth: false,
          );
      // North, then east: a right turn halfway.
      final List<TurnStep> right = RouteGeometry.of(corner(const <Offset>[Offset(0.2, 0.8), Offset(0.2, 0.3), Offset(0.7, 0.3)])).turns;
      expect(right.length, 3);
      expect(right[1].kind, TurnKind.right);
      expect(right[1].label, 'Turn right');
      expect(right[1].t, closeTo(0.5, 0.01));
      expect(right[1].degrees, closeTo(90, 1));
      // North, then west: a left turn a third of the way.
      final List<TurnStep> left = RouteGeometry.of(corner(const <Offset>[Offset(0.8, 0.8), Offset(0.8, 0.6), Offset(0.4, 0.6)])).turns;
      expect(left.length, 3);
      expect(left[1].kind, TurnKind.left);
      expect(left[1].t, closeTo(1 / 3, 0.01));
    });

    test('turns are graded by how far the way bends', () {
      TurnKind kindFor(double degrees) {
        final double a = degrees * math.pi / 180;
        // North, then off at the given angle to the right.
        final Offset turn = const Offset(0.5, 0.5);
        final RouteSpec spec = RouteSpec(
          terrain: _hills,
          points: <Offset>[const Offset(0.5, 0.9), turn, turn + Offset(math.sin(a), -math.cos(a)) * 0.4],
          kind: RouteKind.pointToPoint,
          distanceKm: 4,
          minAlt: 0,
          maxAlt: 50,
          smooth: false,
        );
        final List<TurnStep> turns = RouteGeometry.of(spec).turns;
        return turns.length == 3 ? turns[1].kind : TurnKind.depart;
      }

      expect(kindFor(15), TurnKind.depart, reason: 'too slight to mention');
      expect(kindFor(38), TurnKind.slightRight);
      expect(kindFor(80), TurnKind.right);
      expect(kindFor(140), TurnKind.sharpRight);
      expect(kindFor(-38), TurnKind.slightLeft);
      expect(kindFor(-140), TurnKind.sharpLeft);
    });

    test('an out-and-back turns around halfway', () {
      final List<TurnStep> turns = RouteGeometry.of(_summit).turns;
      final List<TurnStep> around = turns.where((TurnStep s) => s.kind == TurnKind.uTurn).toList();
      expect(around.length, 1);
      expect(around.single.t, closeTo(0.5, 0.01));
      expect(around.single.label, 'Turn around');
    });

    test('a square loop turns right three times', () {
      final List<TurnStep> turns = RouteGeometry.of(_straightLoop).turns;
      expect(turns.map((TurnStep s) => s.kind).toList(), <TurnKind>[
        TurnKind.depart,
        TurnKind.right,
        TurnKind.right,
        TurnKind.right,
        TurnKind.arrive,
      ]);
      expect(turns[1].t, closeTo(0.25, 0.01));
      expect(turns[2].t, closeTo(0.5, 0.01));
      expect(turns[3].t, closeTo(0.75, 0.01));
    });

    test('the same square the other way round turns left three times', () {
      final List<TurnStep> turns = RouteGeometry.of(RouteSpec(
        terrain: _hills,
        points: _straightLoop.points.reversed.toList(),
        kind: RouteKind.loop,
        distanceKm: 8,
        minAlt: 100,
        maxAlt: 300,
        smooth: false,
      )).turns;
      expect(turns.map((TurnStep s) => s.kind).toList(), <TurnKind>[
        TurnKind.depart,
        TurnKind.left,
        TurnKind.left,
        TurnKind.left,
        TurnKind.arrive,
      ]);
    });

    test('a straight out-and-back faces about exactly halfway', () {
      final RouteGeometry g = RouteGeometry.of(const RouteSpec(
        terrain: _hills,
        points: <Offset>[Offset(0.5, 0.9), Offset(0.5, 0.1)],
        kind: RouteKind.outAndBack,
        distanceKm: 10,
        minAlt: 0,
        maxAlt: 100,
        smooth: false,
      ));
      expect(_angleBetween(g.bearingAt(0.49), 0), lessThan(1e-6));
      expect(_angleBetween(g.bearingAt(0.51), math.pi), lessThan(1e-6));
      final List<TurnStep> turns = g.turns;
      expect(turns.map((TurnStep s) => s.kind).toList(), <TurnKind>[
        TurnKind.depart,
        TurnKind.uTurn,
        TurnKind.arrive,
      ]);
      expect(turns[1].t, closeTo(0.5, 1e-9));
    });

    test('a smooth zigzag turns where it bends, right and left in turn', () {
      final List<TurnStep> turns = RouteGeometry.of(const RouteSpec(
        terrain: _hills,
        points: <Offset>[Offset(0.1, 0.5), Offset(0.3, 0.3), Offset(0.5, 0.5), Offset(0.7, 0.3), Offset(0.9, 0.5)],
        kind: RouteKind.pointToPoint,
        distanceKm: 10,
        minAlt: 0,
        maxAlt: 100,
      )).turns;
      expect(turns.length, 5);
      expect(turns[1].kind, anyOf(TurnKind.right, TurnKind.sharpRight));
      expect(turns[2].kind, anyOf(TurnKind.left, TurnKind.sharpLeft));
      expect(turns[3].kind, anyOf(TurnKind.right, TurnKind.sharpRight));
      expect(turns[1].t, closeTo(0.25, 0.03));
      expect(turns[2].t, closeTo(0.5, 0.03));
      expect(turns[3].t, closeTo(0.75, 0.03));
    });

    test('a gentle arc needs no turn', () {
      final List<Offset> arc = <Offset>[
        for (int i = 0; i <= 12; i++)
          Offset(0.5 - 0.4 * math.cos(math.pi * i / 12), 0.8 - 0.4 * math.sin(math.pi * i / 12)),
      ];
      final List<TurnStep> turns = RouteGeometry.of(RouteSpec(
        terrain: _hills,
        points: arc,
        kind: RouteKind.pointToPoint,
        distanceKm: 10,
        minAlt: 0,
        maxAlt: 100,
      )).turns;
      expect(turns.map((TurnStep s) => s.kind).toList(), <TurnKind>[TurnKind.depart, TurnKind.arrive]);
    });

    test('a wiggly route keeps at most two dozen well separated steps', () {
      final List<Offset> zigzag = <Offset>[
        for (int i = 0; i < 40; i++) Offset(0.1 + i * 0.02, i.isEven ? 0.3 : 0.7),
      ];
      final RouteSpec spec = RouteSpec(
        terrain: _hills,
        points: zigzag,
        kind: RouteKind.pointToPoint,
        distanceKm: 30,
        minAlt: 0,
        maxAlt: 100,
        smooth: false,
      );
      final List<TurnStep> turns = RouteGeometry.of(spec).turns;
      expect(turns.length - 2, inInclusiveRange(1, 24));
      for (int i = 2; i < turns.length - 1; i++) {
        expect(turns[i].t - turns[i - 1].t, greaterThanOrEqualTo(0.03 - 1e-9));
      }
    });
  });

  group('degenerate input', () {
    final List<RouteSpec> odd = <RouteSpec>[
      const RouteSpec(terrain: _hills, points: <Offset>[], kind: RouteKind.loop, distanceKm: 5, minAlt: 0, maxAlt: 10),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.4, 0.4)], kind: RouteKind.outAndBack, distanceKm: 5, minAlt: 0, maxAlt: 10),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.4, 0.4), Offset(0.4, 0.4), Offset(0.4, 0.4)], kind: RouteKind.pointToPoint, distanceKm: 5, minAlt: 0, maxAlt: 10),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.4, 0.4), Offset(0.6, 0.6)], kind: RouteKind.loop, distanceKm: 5, minAlt: 0, maxAlt: 10),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.4, 0.4), Offset(double.nan, 0.6), Offset(0.7, 0.2)], kind: RouteKind.pointToPoint, distanceKm: 5, minAlt: 0, maxAlt: 10),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.1, 0.1), Offset(0.9, 0.9)], kind: RouteKind.pointToPoint, distanceKm: 0, minAlt: 10, maxAlt: 0),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.1, 0.1), Offset(0.9, 0.9)], kind: RouteKind.outAndBack, distanceKm: double.nan, minAlt: double.nan, maxAlt: double.infinity),
      const RouteSpec(terrain: _hills, points: <Offset>[Offset(0.1, 0.1), Offset(0.5, 0.5), Offset(0.1, 0.1)], kind: RouteKind.loop, distanceKm: -3, minAlt: 0, maxAlt: 10),
    ];
    for (int i = 0; i < odd.length; i++) {
      test('case $i neither throws nor produces NaN', () {
        _expectSane(RouteGeometry.of(odd[i]), 'case $i');
      });
    }

    test('broken terrain specs still give sane routes', () {
      for (final TerrainSpec terrain in <TerrainSpec>[
        const TerrainSpec(seed: 0, roughness: double.nan, waterLevel: double.nan, forest: double.nan, snowline: double.nan),
        const TerrainSpec(seed: -987654321, roughness: -4, forest: 7, snowline: double.infinity),
        const TerrainSpec(seed: 0x7FFFFFFFFFFF, roughness: 9, waterLevel: double.infinity),
        const TerrainSpec(seed: 5, landforms: <Landform>[
          Landform(double.nan, 0.5),
          Landform(0.5, 0.5, radius: 0),
          Landform(0.5, 0.5, radius: double.infinity, height: 1),
          Landform(0.5, 0.5, height: double.infinity),
        ]),
      ]) {
        _expectSane(
          RouteGeometry.of(RouteSpec(
            terrain: terrain,
            points: const <Offset>[Offset(0.2, 0.2), Offset(0.8, 0.7)],
            kind: RouteKind.loop,
            distanceKm: 3,
            minAlt: 0,
            maxAlt: 100,
          )),
          'seed ${terrain.seed}',
        );
      }
    });
  });

  group('awkward specs', () {
    test('a single control point gives a sane route of every kind', () {
      for (final RouteKind kind in RouteKind.values) {
        for (final bool smooth in <bool>[true, false]) {
          _expectSane(
            RouteGeometry.of(RouteSpec(
              terrain: _hills,
              points: const <Offset>[Offset(0.3, 0.6)],
              kind: kind,
              distanceKm: 4,
              minAlt: 100,
              maxAlt: 200,
              smooth: smooth,
            )),
            'one point, $kind, smooth $smooth',
          );
        }
      }
    });

    test('repeated control points leave no zero-length steps', () {
      for (final RouteKind kind in RouteKind.values) {
        for (final bool smooth in <bool>[true, false]) {
          final RouteGeometry g = RouteGeometry.of(RouteSpec(
            terrain: _hills,
            points: const <Offset>[
              Offset(0.2, 0.2),
              Offset(0.2, 0.2),
              Offset(0.5, 0.3),
              Offset(0.5, 0.3),
              Offset(0.5, 0.3),
              Offset(0.7, 0.7),
              Offset(0.2, 0.2),
            ],
            kind: kind,
            distanceKm: 9,
            minAlt: 100,
            maxAlt: 400,
            smooth: smooth,
          ));
          _expectSane(g, '$kind, smooth $smooth');
          for (int i = 1; i < g.points.length; i++) {
            expect((g.points[i] - g.points[i - 1]).distance, greaterThan(0), reason: '$kind, smooth $smooth, step $i');
          }
          expect(g.distanceKm, 9);
        }
      }
    });

    test('a loop of three points closes and climbs what it descends', () {
      for (final bool smooth in <bool>[true, false]) {
        final RouteGeometry g = RouteGeometry.of(RouteSpec(
          terrain: _hills,
          points: const <Offset>[Offset(0.2, 0.7), Offset(0.5, 0.2), Offset(0.8, 0.7)],
          kind: RouteKind.loop,
          distanceKm: 12,
          minAlt: 300,
          maxAlt: 900,
          smooth: smooth,
        ));
        _expectSane(g, 'smooth $smooth');
        expect(g.points.first, g.points.last);
        expect(g.stats.ascentM, closeTo(g.stats.descentM, 1));
      }
    });

    test('very short and very long routes keep their numbers', () {
      for (final double km in <double>[0.01, 0.2, 2000]) {
        final RouteGeometry g = RouteGeometry.of(RouteSpec(
          terrain: _hills,
          points: const <Offset>[Offset(0.1, 0.1), Offset(0.4, 0.3), Offset(0.6, 0.6), Offset(0.9, 0.8)],
          kind: RouteKind.outAndBack,
          distanceKm: km,
          minAlt: 10,
          maxAlt: 2500,
        ));
        _expectSane(g, '$km km');
        expect(g.distanceKm, km);
        expect(g.stats.minAltM, closeTo(10, 1e-6));
        expect(g.stats.maxAltM, closeTo(2500, 1e-6));
        expect(g.stats.ascentM, closeTo(g.stats.descentM, 1));
      }
    });

    test('equal altitude bounds give a flat route, reversed ones are put right', () {
      RouteSpec across(double minAlt, double maxAlt) => RouteSpec(
            terrain: _hills,
            points: const <Offset>[Offset(0.1, 0.5), Offset(0.9, 0.5)],
            kind: RouteKind.pointToPoint,
            distanceKm: 5,
            minAlt: minAlt,
            maxAlt: maxAlt,
          );
      final RouteGeometry level = RouteGeometry.of(across(640, 640));
      _expectSane(level, 'level');
      expect(level.profile.every((ProfilePoint p) => p.alt == 640), isTrue);
      expect(level.stats.ascentM, 0);
      expect(level.stats.descentM, 0);
      final RouteGeometry flipped = RouteGeometry.of(across(900, 100));
      _expectSane(flipped, 'flipped');
      expect(flipped.stats.minAltM, closeTo(100, 1e-6));
      expect(flipped.stats.maxAltM, closeTo(900, 1e-6));
    });

    test('a route across a flooded map lies on the water where it crosses it', () {
      const TerrainSpec flooded = TerrainSpec(seed: 12, waterLevel: 0.6);
      final Terrain terrain = Terrain(flooded);
      final RouteGeometry g = RouteGeometry.of(const RouteSpec(
        terrain: flooded,
        // From a headland over the water to an island and out to sea.
        points: <Offset>[Offset(0.15, 0.95), Offset(0.35, 0.85), Offset(0.55, 0.9), Offset(0.9, 0.5)],
        kind: RouteKind.pointToPoint,
        distanceKm: 8,
        minAlt: 5,
        maxAlt: 300,
      ));
      _expectSane(g, 'flooded');
      int wet = 0;
      for (final Offset p in g.points) {
        if (!terrain.isWater(p.dx, p.dy)) continue;
        wet++;
        expect(g.altitudeOf(p), closeTo(5, 1e-9));
      }
      expect(wet, greaterThan(0));
      expect(g.stats.minAltM, closeTo(5, 1e-6));
      expect(g.stats.maxAltM, closeTo(300, 1e-6));
    });

    test('equal specs in separate instances give identical routes', () {
      RouteSpec make() => RouteSpec(
            terrain: TerrainSpec(
              seed: 606,
              roughness: 0.7,
              waterLevel: 0.2,
              landforms: <Landform>[const Landform(0.4, 0.4, height: -0.3)],
            ),
            points: <Offset>[const Offset(0.1, 0.8), const Offset(0.35, 0.55), const Offset(0.6, 0.6), const Offset(0.85, 0.2)],
            kind: RouteKind.outAndBack,
            distanceKm: 14,
            minAlt: 200,
            maxAlt: 1300,
          );
      final RouteGeometry a = RouteGeometry.of(make());
      final RouteGeometry b = RouteGeometry.of(make());
      expect(identical(a, b), isFalse);
      expect(a.points, b.points);
      expect(a.profile.map((ProfilePoint p) => p.alt).toList(), b.profile.map((ProfilePoint p) => p.alt).toList());
      expect(a.stats.ascentM, b.stats.ascentM);
      expect(a.turns.map((TurnStep s) => (s.kind, s.t)).toList(), b.turns.map((TurnStep s) => (s.kind, s.t)).toList());
    });
  });

  group('fromPolyline', () {
    test('keeps the given journey, its scale and its altitudes', () {
      const List<Offset> path = <Offset>[Offset(0.1, 0.1), Offset(0.5, 0.1), Offset(0.5, 0.6), Offset(0.9, 0.6)];
      final RouteGeometry g = RouteGeometry.fromPolyline(
        points: path,
        kmPerUnit: 20,
        altitudeAt: (Offset p) => 100 + 1000 * p.dx,
        terrain: _hills,
      );
      expect(g.distanceKm, closeTo(1.3 * 20, 1e-9));
      expect(g.kmPerUnit, 20);
      expect(g.terrain, same(_hills));
      expect(g.points.first, path.first);
      expect(g.points.last, path.last);
      for (final Offset corner in path) {
        expect(g.points, contains(corner));
      }
      expect(g.stats.minAltM, closeTo(200, 1e-9));
      expect(g.stats.maxAltM, closeTo(1000, 1e-9));
      expect(g.stats.ascentM, closeTo(800, 1));
      expect(g.stats.descentM, closeTo(0, 1));
      expect(g.altitudeOf(const Offset(0.3, 0.9)), closeTo(400, 1e-9));
      final List<TurnStep> turns = g.turns;
      expect(turns.map((TurnStep s) => s.kind).toList(), <TurnKind>[TurnKind.depart, TurnKind.right, TurnKind.left, TurnKind.arrive]);
    });

    test('copes with empty and broken input', () {
      final RouteGeometry empty = RouteGeometry.fromPolyline(points: const <Offset>[], kmPerUnit: 10, altitudeAt: (Offset p) => double.nan);
      expect(empty.distanceKm, 0);
      expect(empty.points.length, 1);
      expect(empty.stats.ascentM, 0);
      expect(empty.altitudeAt(0.5), 0);
      final RouteGeometry bad = RouteGeometry.fromPolyline(points: const <Offset>[Offset(0, 0), Offset(1, 0)], kmPerUnit: double.nan, altitudeAt: (Offset p) => 5);
      expect(bad.distanceKm, 0);
      expect(bad.pointAt(0.5), const Offset(0.5, 0));
    });
  });

  test('performance: building a route takes well under a second', () {
    final Stopwatch watch = Stopwatch()..start();
    final RouteGeometry g = RouteGeometry.of(RouteSpec(
      terrain: const TerrainSpec(seed: 31337, roughness: 0.8),
      points: _summit.points,
      kind: RouteKind.outAndBack,
      distanceKm: 20,
      minAlt: 1950,
      maxAlt: 3810,
    ));
    g.stats;
    g.turns;
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });
}
