import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

/// Polyline helpers shared by routes and trail networks: splines, even
/// resampling, arc length and climbing.
///
/// Everything here is a pure function of its arguments and never returns a
/// NaN, whatever it is given.

/// The finite points of [points] with consecutive duplicates removed. With
/// [closed], a last point that repeats the first is dropped as well.
List<Offset> cleanPoints(List<Offset> points, {bool closed = false}) {
  final List<Offset> out = <Offset>[];
  for (final Offset p in points) {
    if (!p.dx.isFinite || !p.dy.isFinite) continue;
    if (out.isNotEmpty && (p - out.last).distanceSquared < 1e-24) continue;
    out.add(p);
  }
  if (closed && out.length > 1 && (out.last - out.first).distanceSquared < 1e-24) {
    out.removeLast();
  }
  return out;
}

/// Cumulative arc length of [points], starting at 0.
Float64List arcLengths(List<Offset> points) {
  final Float64List cum = Float64List(points.isEmpty ? 1 : points.length);
  for (int i = 1; i < points.length; i++) {
    cum[i] = cum[i - 1] + (points[i] - points[i - 1]).distance;
  }
  return cum;
}

/// A dense polyline along a centripetal Catmull-Rom spline through [points].
///
/// The centripetal form never overshoots into loops or cusps, so a route
/// drawn through a handful of points stays where it was put. With [closed]
/// the curve runs on from the last point back to the first and the result
/// ends where it began. [points] must already be clean (see [cleanPoints]).
List<Offset> splineThrough(List<Offset> points, {required bool closed}) {
  final int n = points.length;
  if (n < 2) return List<Offset>.of(points);
  if (n == 2 && !closed) return List<Offset>.of(points);
  Offset at(int i) {
    if (closed) return points[i % n];
    if (i < 0) return points[0] * 2 - points[1];
    if (i >= n) return points[n - 1] * 2 - points[n - 2];
    return points[i];
  }

  final List<Offset> out = <Offset>[points[0]];
  final int segments = closed ? n : n - 1;
  for (int i = 0; i < segments; i++) {
    final Offset p0 = at(i - 1);
    final Offset p1 = at(i);
    final Offset p2 = at(i + 1);
    final Offset p3 = at(i + 2);
    final double d01 = _knot(p0, p1);
    final double d12 = _knot(p1, p2);
    final double d23 = _knot(p2, p3);
    final Offset m1 = ((p1 - p0) / d01 - (p2 - p0) / (d01 + d12) + (p2 - p1) / d12) * d12;
    final Offset m2 = ((p2 - p1) / d12 - (p3 - p1) / (d12 + d23) + (p3 - p2) / d23) * d12;
    final double chord = (p2 - p1).distance;
    final int steps = math.max(8, math.min(400, (chord / 0.002).ceil()));
    for (int k = 1; k <= steps; k++) {
      if (k == steps) {
        out.add(closed && i == segments - 1 ? points[0] : p2);
        break;
      }
      final double u = k / steps;
      final double u2 = u * u;
      final double u3 = u2 * u;
      final double h00 = 2 * u3 - 3 * u2 + 1;
      final double h10 = u3 - 2 * u2 + u;
      final double h01 = -2 * u3 + 3 * u2;
      final double h11 = u3 - u2;
      out.add(p1 * h00 + m1 * h10 + p2 * h01 + m2 * h11);
    }
  }
  return out;
}

/// Knot spacing of the centripetal parameterisation, kept away from zero.
double _knot(Offset a, Offset b) => math.max(math.sqrt((b - a).distance), 1e-9);

/// [segments] + 1 points spaced evenly along [line], keeping its two ends
/// exactly.
List<Offset> resampleEven(List<Offset> line, int segments) {
  if (line.length < 2) return List<Offset>.of(line);
  final Float64List cum = arcLengths(line);
  final double total = cum.last;
  if (!(total > 0)) return <Offset>[line.first];
  final List<Offset> out = <Offset>[line.first];
  int j = 0;
  for (int k = 1; k < segments; k++) {
    final double s = total * k / segments;
    while (j < line.length - 2 && cum[j + 1] < s) {
      j++;
    }
    final double span = cum[j + 1] - cum[j];
    final double f = span > 0 ? ((s - cum[j]) / span).clamp(0.0, 1.0) : 0.0;
    out.add(Offset.lerp(line[j], line[j + 1], f)!);
  }
  out.add(line.last);
  return out;
}

/// [line] with every vertex kept and long segments split so that no step is
/// longer than [maxStep]. The length of the line does not change.
List<Offset> subdivide(List<Offset> line, double maxStep) {
  if (line.length < 2 || !(maxStep > 0)) return List<Offset>.of(line);
  final List<Offset> out = <Offset>[line.first];
  for (int i = 1; i < line.length; i++) {
    final Offset a = line[i - 1];
    final Offset b = line[i];
    final int pieces = math.max(1, math.min(100000, ((b - a).distance / maxStep).ceil()));
    for (int k = 1; k < pieces; k++) {
      out.add(Offset.lerp(a, b, k / pieces)!);
    }
    out.add(b);
  }
  return out;
}

/// [line] cut into about [segments] steps of roughly equal length, keeping
/// every original vertex (so corners stay sharp and the length is exact).
List<Offset> subdivideInto(List<Offset> line, int segments) {
  if (line.length < 2) return List<Offset>.of(line);
  final double total = arcLengths(line).last;
  if (!(total > 0)) return <Offset>[line.first];
  final List<Offset> out = <Offset>[line.first];
  for (int i = 1; i < line.length; i++) {
    final Offset a = line[i - 1];
    final Offset b = line[i];
    final int pieces = math.max(1, ((b - a).distance / total * segments).round());
    for (int k = 1; k < pieces; k++) {
      out.add(Offset.lerp(a, b, k / pieces)!);
    }
    out.add(b);
  }
  return out;
}

/// Half the height of the wiggles that climbing ignores, in metres.
const double climbDeadBand = 1.5;

/// Metres climbed and descended along [altitudes], ignoring wiggles smaller
/// than twice [band]. Climbing minus descending is always exactly the last
/// altitude minus the first.
(double, double) climbOf(List<double> altitudes, {double band = climbDeadBand}) {
  if (altitudes.length < 2) return (0, 0);
  double up = 0;
  double down = 0;
  double level = altitudes.first;
  for (int i = 1; i < altitudes.length; i++) {
    final double a = altitudes[i];
    final double next = level < a - band ? a - band : (level > a + band ? a + band : level);
    if (next > level) {
      up += next - level;
    } else {
      down += level - next;
    }
    level = next;
  }
  final double last = altitudes.last;
  if (last > level) {
    up += last - level;
  } else {
    down += level - last;
  }
  return (up, down);
}
