import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// Widths of a drawn route line, in logical pixels.
class RouteWeight {
  const RouteWeight(this.line, this.casing, {this.chevrons = true});

  /// Width of the coloured line.
  final double line;

  /// Width of the outline on each side of it.
  final double casing;

  /// Whether small direction marks are drawn along the line.
  final bool chevrons;

  static const RouteWeight full = RouteWeight(5.2, 1.5);
  static const RouteWeight card = RouteWeight(3.6, 1.4, chevrons: false);
  static const RouteWeight thumb = RouteWeight(2.4, 1, chevrons: false);
}

/// A route ready to draw: its polyline in map units, as a path, and the part
/// already travelled.
class RouteInk {
  RouteInk(this.points, {this.done, this.muted = false}) : path = pathOf(points);

  final List<Offset> points;
  final Path path;

  /// The travelled part, in map units, or null.
  final List<Offset>? done;
  final bool muted;

  static final Expando<Path> _paths = Expando<Path>('route path');

  /// [points] as an open path, built once per list.
  static Path pathOf(List<Offset> points) =>
      _paths[points] ??= (Path()..addPolygon(points, false));
}

/// Draws routes over the map at constant screen width: casing, line, the
/// travelled part and direction chevrons.
abstract final class RouteArtist {
  static Float64List _matrix(Offset translate, double scale) =>
      Float64List.fromList(<double>[
        scale, 0, 0, 0, //
        0, scale, 0, 0, //
        0, 0, 1, 0, //
        translate.dx, translate.dy, 0, 1, //
      ]);

  /// Paints [routes] with map point p shown at `origin + p * scale`.
  static void paint(
    Canvas canvas,
    Size size,
    Offset origin,
    double scale,
    List<RouteInk> routes,
    PgColors c,
    RouteWeight weight,
  ) {
    final Float64List m = _matrix(origin, scale);
    final List<RouteInk> order = <RouteInk>[
      for (final RouteInk r in routes)
        if (r.muted) r,
      for (final RouteInk r in routes)
        if (!r.muted) r,
    ];
    for (final RouteInk route in order) {
      if (route.points.length < 2) continue;
      final Path screen = route.path.transform(m);
      if (route.muted) {
        _line(canvas, screen, c.mapRouteCasing.withValues(alpha: 0.75),
            weight.line * 0.62 + 2 * weight.casing * 0.8);
        _line(canvas, screen,
            Color.lerp(c.mapRoute, c.mapHalo, c.isDark ? 0.5 : 0.42)!,
            weight.line * 0.62);
        continue;
      }
      _line(canvas, screen, c.mapRouteCasing, weight.line + 2 * weight.casing);
      _line(canvas, screen, c.mapRoute, weight.line);
      final List<Offset>? done = route.done;
      if (done != null && done.length > 1) {
        final Path travelled = (Path()..addPolygon(done, false)).transform(m);
        _line(canvas, travelled, c.mapRouteDone, weight.line);
      }
      if (weight.chevrons) {
        _chevrons(canvas, size, origin, scale, route.points, c, weight);
      }
    }
  }

  static void _line(Canvas canvas, Path path, Color color, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  /// Small marks pointing the way, about every [gap] pixels, drawn in the
  /// casing colour inside the line. Kept clear of the casing: a mark that
  /// touches it merges with it and reads as a nick in the edge rather than
  /// an arrow. Where the route comes back along itself (an out-and-back)
  /// the marks of the way back are left out: every point of the line is
  /// within half a [gap] of a mark going out, so a mark that close to an
  /// earlier one is dropped, rather than the line showing both ways.
  static void _chevrons(
    Canvas canvas,
    Size size,
    Offset origin,
    double scale,
    List<Offset> points,
    PgColors c,
    RouteWeight weight,
  ) {
    const double gap = 64;
    const double lead = 36;
    const double clear = gap * 0.55;
    final double stroke = math.max(1.1, weight.line * 0.28);
    final double half = math.max(0.8, weight.line * 0.5 - stroke * 0.5 - 0.15);
    final double depth = half * 1.35;
    final Rect bounds = (Offset.zero & size).inflate(8);
    final Path marks = Path();
    final List<Offset> placed = <Offset>[];
    double travelled = 0;
    double next = lead;
    Offset prev = origin + points.first * scale;
    double total = 0;
    for (int i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance * scale;
    }
    if (total < gap * 1.5) return;
    final double end = total - lead * 0.6;
    for (int i = 1; i < points.length && next < end; i++) {
      final Offset here = origin + points[i] * scale;
      final double seg = (here - prev).distance;
      while (seg > 0 && travelled + seg >= next && next < end) {
        final double f = (next - travelled) / seg;
        final Offset at = Offset.lerp(prev, here, f)!;
        next += gap;
        if (!bounds.contains(at)) continue;
        bool clash = false;
        for (final Offset q in placed) {
          if ((q - at).distanceSquared < clear * clear) {
            clash = true;
            break;
          }
        }
        if (clash) continue;
        placed.add(at);
        final Offset d = (here - prev) / seg;
        final Offset n = Offset(-d.dy, d.dx);
        final Offset tip = at + d * (depth / 2);
        final Offset back = at - d * (depth / 2);
        marks
          ..moveTo(back.dx + n.dx * half, back.dy + n.dy * half)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(back.dx - n.dx * half, back.dy - n.dy * half);
      }
      travelled += seg;
      prev = here;
    }
    canvas.drawPath(
      marks,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.miter
        ..strokeCap = StrokeCap.butt
        ..color = c.mapRouteCasing,
    );
  }

  /// The highlighted point that follows a finger scrubbing the elevation
  /// chart.
  static void paintMarker(Canvas canvas, Offset at, PgColors c) {
    canvas.drawCircle(at, 13, Paint()..color = c.ink.withValues(alpha: 0.14));
    canvas.drawCircle(at, 7.5, Paint()..color = c.ink);
    canvas.drawCircle(at, 5, Paint()..color = c.surface);
    canvas.drawCircle(at, 2.6, Paint()..color = c.ink);
  }
}
