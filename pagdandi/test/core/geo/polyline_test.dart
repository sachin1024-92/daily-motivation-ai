import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/polyline.dart';

void main() {
  group('lines', () {
    test('cleanPoints drops broken and repeated points', () {
      expect(
        cleanPoints(const <Offset>[Offset(0, 0), Offset(0, 0), Offset(double.nan, 1), Offset(1, 0), Offset(1, double.infinity)]),
        const <Offset>[Offset(0, 0), Offset(1, 0)],
      );
      expect(
        cleanPoints(const <Offset>[Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 0)], closed: true),
        const <Offset>[Offset(0, 0), Offset(1, 0), Offset(1, 1)],
      );
      expect(cleanPoints(const <Offset>[]), isEmpty);
    });

    test('arcLengths adds up the segments', () {
      final Float64List cum = arcLengths(const <Offset>[Offset(0, 0), Offset(3, 4), Offset(3, 10)]);
      expect(cum.toList(), <double>[0, 5, 11]);
      expect(arcLengths(const <Offset>[]).toList(), <double>[0]);
    });

    test('splineThrough passes through every control point', () {
      const List<Offset> control = <Offset>[Offset(0.1, 0.1), Offset(0.4, 0.2), Offset(0.5, 0.6), Offset(0.9, 0.7)];
      for (final bool closed in <bool>[false, true]) {
        final List<Offset> curve = splineThrough(control, closed: closed);
        for (final Offset c in control) {
          expect(curve.any((Offset p) => (p - c).distance < 1e-12), isTrue, reason: 'misses $c');
        }
        expect(curve.first, control.first);
        expect(curve.last, closed ? control.first : control.last);
        expect(curve.every((Offset p) => p.dx.isFinite && p.dy.isFinite), isTrue);
      }
    });

    test('resampleEven spaces points evenly and keeps both ends', () {
      final List<Offset> curve = splineThrough(const <Offset>[Offset(0, 0), Offset(0.5, 0.3), Offset(1, 0)], closed: false);
      final List<Offset> even = resampleEven(curve, 200);
      expect(even.length, 201);
      expect(even.first, curve.first);
      expect(even.last, curve.last);
      final double step = arcLengths(even).last / 200;
      for (int i = 1; i < even.length; i++) {
        expect((even[i] - even[i - 1]).distance, closeTo(step, step * 0.02));
      }
    });

    test('subdivide keeps every vertex and the length', () {
      const List<Offset> line = <Offset>[Offset(0, 0), Offset(1, 0), Offset(1, 2)];
      final List<Offset> fine = subdivide(line, 0.1);
      for (final Offset v in line) {
        expect(fine.contains(v), isTrue);
      }
      expect(arcLengths(fine).last, closeTo(3, 1e-12));
      for (int i = 1; i < fine.length; i++) {
        expect((fine[i] - fine[i - 1]).distance, lessThanOrEqualTo(0.1 + 1e-12));
      }
      final List<Offset> even = subdivideInto(line, 30);
      for (final Offset v in line) {
        expect(even.contains(v), isTrue);
      }
      expect(arcLengths(even).last, closeTo(3, 1e-12));
      expect(even.length, inInclusiveRange(28, 33));
    });
  });

  group('climbing', () {
    test('climbing minus descending is the change in altitude', () {
      final math.Random random = math.Random(9);
      for (int round = 0; round < 20; round++) {
        double a = 500;
        final List<double> alts = <double>[for (int i = 0; i < 300; i++) a += (random.nextDouble() - 0.5) * 12];
        final (double up, double down) = climbOf(alts);
        expect(up - down, closeTo(alts.last - alts.first, 1e-9));
        expect(up, greaterThanOrEqualTo(0));
        expect(down, greaterThanOrEqualTo(0));
      }
    });

    test('wiggles inside the dead band do not count', () {
      final List<double> wiggle = <double>[for (int i = 0; i < 100; i++) 300 + (i.isEven ? 0 : 2.5)];
      final (double up, double down) = climbOf(wiggle);
      expect(up - down, closeTo(wiggle.last - wiggle.first, 1e-12));
      expect(up, lessThan(3));
      final (double rise, double fall) = climbOf(<double>[for (int i = 0; i <= 50; i++) 100 + 10.0 * i]);
      expect(rise, closeTo(500, 1e-9));
      expect(fall, 0);
      expect(climbOf(<double>[]), (0.0, 0.0));
      expect(climbOf(<double>[5]), (0.0, 0.0));
    });
  });
}
