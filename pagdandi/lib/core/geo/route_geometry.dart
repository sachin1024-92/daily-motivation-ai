import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:pagdandi/core/geo/polyline.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';

/// One sample of an elevation profile.
class ProfilePoint {
  const ProfilePoint(this.t, this.km, this.alt);

  /// Fraction of the distance travelled, 0..1.
  final double t;

  /// Kilometres travelled.
  final double km;

  /// Altitude in metres.
  final double alt;
}

/// Distance and climbing of a route, or of the part of it travelled so far.
class RouteStats {
  const RouteStats({
    required this.distanceKm,
    required this.ascentM,
    required this.descentM,
    required this.minAltM,
    required this.maxAltM,
  });

  final double distanceKm;
  final double ascentM;
  final double descentM;
  final double minAltM;
  final double maxAltM;

  /// Estimated moving time in minutes for [sport].
  int minutesFor(Sport sport) => sport.minutesFor(distanceKm, ascentM, descentM);

  @override
  String toString() =>
      'RouteStats(${distanceKm.toStringAsFixed(2)} km, up ${ascentM.round()} m, '
      'down ${descentM.round()} m, ${minAltM.round()}-${maxAltM.round()} m)';
}

/// What a turn-by-turn step asks you to do.
enum TurnKind {
  depart('Head out'),
  slightLeft('Keep left'),
  left('Turn left'),
  sharpLeft('Sharp left'),
  slightRight('Keep right'),
  right('Turn right'),
  sharpRight('Sharp right'),
  uTurn('Turn around'),
  arrive('Arrive');

  const TurnKind(this.label);

  /// Instruction as shown to the user, e.g. "Turn left".
  final String label;
}

/// One manoeuvre of a route's turn-by-turn directions.
class TurnStep {
  const TurnStep({
    required this.t,
    required this.km,
    required this.kind,
    this.degrees = 0,
  });

  /// Fraction of the distance at which the manoeuvre happens.
  final double t;

  /// Kilometres from the start.
  final double km;

  final TurnKind kind;

  /// Change of direction in degrees, positive to the right, negative to the
  /// left. Zero for departing and arriving.
  final double degrees;

  /// Instruction as shown to the user, e.g. "Turn left".
  String get label => kind.label;

  @override
  String toString() => 'TurnStep(${kind.name} at ${km.toStringAsFixed(2)} km)';
}

/// The measured shape of a route: a dense polyline in travel order with its
/// scale, altitudes, elevation profile, statistics and turn-by-turn steps.
///
/// Everything is worked out once, from the spec alone, so the map, the chart
/// and every number shown for a route always agree.
class RouteGeometry {
  /// The geometry of [spec]. The same spec instance always gives the same
  /// object.
  factory RouteGeometry.of(RouteSpec spec) =>
      _memo[spec] ??= RouteGeometry._fromSpec(spec);

  /// The geometry of an arbitrary journey: [points] in travel order at
  /// [kmPerUnit] kilometres per map unit, with altitudes in metres from
  /// [altitudeAt]. Every given point is kept, so the distance is exactly the
  /// length of the polyline times [kmPerUnit].
  factory RouteGeometry.fromPolyline({
    required List<Offset> points,
    required double kmPerUnit,
    required double Function(Offset point) altitudeAt,
    TerrainSpec? terrain,
  }) {
    List<Offset> line = cleanPoints(points);
    if (line.isEmpty) line = <Offset>[_fallbackPoint];
    final double length = arcLengths(line).last;
    if (length > 0) line = subdivide(line, length / _segments);
    final double scale = kmPerUnit.isFinite && kmPerUnit > 0 ? kmPerUnit : 0;
    double safeAltitude(Offset p) {
      final double a = altitudeAt(p);
      return a.isFinite ? a : 0;
    }

    final Float64List ground = Float64List(line.length);
    for (int i = 0; i < line.length; i++) {
      ground[i] = safeAltitude(line[i]);
    }
    return RouteGeometry._(
      terrain: terrain,
      points: line,
      kmPerUnit: scale,
      distanceKm: arcLengths(line).last * scale,
      altitudes: ground,
      altitudeOfPoint: safeAltitude,
    );
  }

  RouteGeometry._({
    required this.terrain,
    required List<Offset> points,
    required this.kmPerUnit,
    required this.distanceKm,
    required Float64List altitudes,
    required double Function(Offset point) altitudeOfPoint,
  })  : points = List<Offset>.unmodifiable(points),
        _cum = arcLengths(points),
        _alt = altitudes,
        _altitudeOf = altitudeOfPoint;

  factory RouteGeometry._fromSpec(RouteSpec spec) {
    final bool loop = spec.kind == RouteKind.loop;
    final bool outAndBack = spec.kind == RouteKind.outAndBack;
    final List<Offset> control = cleanPoints(spec.points, closed: loop);
    final Terrain terrain = Terrain(spec.terrain);

    // The way out, or the whole journey for a loop and a point-to-point.
    List<Offset> line;
    if (control.isEmpty) {
      line = <Offset>[_fallbackPoint];
    } else if (control.length == 1) {
      line = <Offset>[control.first];
    } else {
      final int segments = outAndBack ? _segments ~/ 2 : _segments;
      if (spec.smooth) {
        line = resampleEven(splineThrough(control, closed: loop), segments);
      } else {
        line = subdivideInto(
          loop ? <Offset>[...control, control.first] : control,
          segments,
        );
      }
    }
    final int outCount = line.length;
    if (outAndBack && line.length > 1) {
      line = <Offset>[...line, ...line.reversed.skip(1)];
    }

    // Heights along the line; the way back of an out-and-back repeats the
    // way out exactly, so it is mirrored rather than sampled again.
    final Float64List heights = Float64List(line.length);
    for (int i = 0; i < line.length; i++) {
      heights[i] = outAndBack && i >= outCount
          ? heights[line.length - 1 - i]
          : terrain.surfaceAt(line[i].dx, line[i].dy);
    }
    double lo = double.infinity;
    double hi = double.negativeInfinity;
    for (final double h in heights) {
      if (h < lo) lo = h;
      if (h > hi) hi = h;
    }
    double minAlt = spec.minAlt.isFinite ? spec.minAlt : 0;
    double maxAlt = spec.maxAlt.isFinite ? spec.maxAlt : minAlt;
    if (maxAlt < minAlt) {
      final double swap = minAlt;
      minAlt = maxAlt;
      maxAlt = swap;
    }
    // Normalised height to metres: the lowest point of the line is minAlt,
    // the highest maxAlt. Ground that hardly changes is held at minAlt.
    final bool flat = !(hi - lo > 1e-9);
    final double perHeight = flat ? 0 : (maxAlt - minAlt) / (hi - lo);
    final double base = flat ? 0 : lo;
    double toMetres(double h) {
      final double m = minAlt + (h - base) * perHeight;
      return m.isFinite ? m : minAlt;
    }

    final Float64List altitudes = Float64List(line.length);
    for (int i = 0; i < line.length; i++) {
      altitudes[i] = flat ? minAlt : toMetres(heights[i]);
    }
    if (!flat) {
      // The ends of the scale are exact, whatever the rounding on the way.
      for (int i = 0; i < line.length; i++) {
        if (heights[i] == lo) altitudes[i] = minAlt;
        if (heights[i] == hi) altitudes[i] = maxAlt;
      }
    }

    final double length = arcLengths(line).last;
    final double km = spec.distanceKm.isFinite && spec.distanceKm > 0 ? spec.distanceKm : 0;
    return RouteGeometry._(
      terrain: spec.terrain,
      points: line,
      kmPerUnit: length > 0 ? km / length : 0,
      distanceKm: km,
      altitudes: altitudes,
      altitudeOfPoint: (Offset p) => flat
          ? minAlt
          : toMetres(terrain.surfaceAt(p.dx, p.dy)),
    );
  }

  static final Expando<RouteGeometry> _memo = Expando<RouteGeometry>('route geometry');

  /// Segments of the dense polyline for a whole journey.
  static const int _segments = 960;

  /// Samples of the elevation profile.
  static const int profileSamples = 161;

  static const Offset _fallbackPoint = Offset(0.5, 0.5);

  /// The terrain the route crosses, if known.
  final TerrainSpec? terrain;

  /// Dense polyline of the whole journey in travel order, in map units. An
  /// out-and-back includes the way back; a loop ends where it began.
  final List<Offset> points;

  /// Kilometres per map unit.
  final double kmPerUnit;

  /// Total distance in kilometres.
  final double distanceKm;

  final Float64List _cum;
  final Float64List _alt;
  final double Function(Offset point) _altitudeOf;

  double get _length => _cum.last;

  static double _clampT(double t) => t > 0 ? (t < 1 ? t : 1) : 0;

  /// Index of the segment that contains arc length [s].
  int _segmentAt(double s) {
    final int last = points.length - 2;
    if (last <= 0) return 0;
    int lo = 0;
    int hi = last;
    while (lo < hi) {
      final int mid = (lo + hi + 1) >> 1;
      if (_cum[mid] <= s) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// Position and segment at arc length [s].
  (Offset, int, double) _locate(double s) {
    if (points.length < 2) return (points.first, 0, 0);
    final int i = _segmentAt(s);
    final double span = _cum[i + 1] - _cum[i];
    final double f = span > 0 ? ((s - _cum[i]) / span).clamp(0.0, 1.0) : 0.0;
    return (Offset.lerp(points[i], points[i + 1], f)!, i, f);
  }

  /// Bounding box of [points], in map units.
  late final Rect bounds = () {
    double left = double.infinity;
    double top = double.infinity;
    double right = double.negativeInfinity;
    double bottom = double.negativeInfinity;
    for (final Offset p in points) {
      if (p.dx < left) left = p.dx;
      if (p.dx > right) right = p.dx;
      if (p.dy < top) top = p.dy;
      if (p.dy > bottom) bottom = p.dy;
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }();

  /// Where you are after travelling the fraction [t] of the distance.
  Offset pointAt(double t) => _locate(_clampT(t) * _length).$1;

  /// Direction of travel at [t], in radians clockwise from north (north is
  /// up, the negative y direction), in 0..2 pi.
  double bearingAt(double t) {
    if (points.length < 2 || !(_length > 0)) return 0;
    final double s = _clampT(t) * _length;
    // A short chord around the point steadies the direction on a polyline.
    final double reach = _length * 0.002;
    double a = s - reach;
    double b = s + reach;
    if (a < 0) {
      b -= a;
      a = 0;
    }
    if (b > _length) {
      a = math.max(0, a - (b - _length));
      b = _length;
    }
    Offset d = _locate(b).$1 - _locate(a).$1;
    if (d.distanceSquared < 1e-24) {
      // The chord folds back on itself, at the far end of an out-and-back:
      // the segment underfoot decides.
      final int i = math.min(_locate(s).$2, points.length - 2);
      d = points[i + 1] - points[i];
      for (int k = i + 1; d.distanceSquared < 1e-24 && k < points.length - 1; k++) {
        d = points[k + 1] - points[k];
      }
    }
    return _bearing(d);
  }

  static double _bearing(Offset d) {
    if (d.distanceSquared < 1e-30) return 0;
    double b = math.atan2(d.dx, -d.dy);
    if (b < 0) b += 2 * math.pi;
    return b >= 2 * math.pi ? 0 : b;
  }

  /// Altitude in metres after travelling the fraction [t] of the distance.
  double altitudeAt(double t) {
    if (points.length < 2) return _alt.first;
    final (_, int i, double f) = _locate(_clampT(t) * _length);
    return _alt[i] + (_alt[i + 1] - _alt[i]) * f;
  }

  /// Altitude in metres of any map point on this route's vertical scale, for
  /// labelling peaks and contour lines. At the vertices of [points] it
  /// agrees with the route's own altitudes, so the chart and the contour
  /// labels tell the same story.
  double altitudeOf(Offset point) => _altitudeOf(point);

  /// The polyline from the start up to [t], for drawing progress.
  List<Offset> pointsUpTo(double t) {
    if (points.length < 2) return <Offset>[points.first];
    final (Offset at, int i, double f) = _locate(_clampT(t) * _length);
    final List<Offset> out = points.sublist(0, i + 1);
    if (f > 0 && (at - out.last).distanceSquared > 0) out.add(at);
    return out;
  }

  /// The elevation profile: [profileSamples] samples evenly spaced in
  /// distance, from t = 0 to t = 1 inclusive.
  late final List<ProfilePoint> profile = List<ProfilePoint>.unmodifiable(<ProfilePoint>[
    for (int k = 0; k < profileSamples; k++)
      ProfilePoint(
        k / (profileSamples - 1),
        distanceKm * k / (profileSamples - 1),
        _smoothed[k],
      ),
  ]);

  /// Profile altitudes, lightly smoothed so that small wiggles of the ground
  /// do not add up to climbing that is not there. The two ends and the
  /// lowest and highest samples keep their exact values.
  late final Float64List _smoothed = () {
    const int n = profileSamples;
    final Float64List raw = Float64List(n);
    for (int k = 0; k < n; k++) {
      raw[k] = altitudeAt(k / (n - 1));
    }
    // A summit mostly falls between two samples, and on a long, steep route
    // both can sit tens of metres below it. The inner sample nearest each
    // place where the route is lowest or highest takes that altitude, so the
    // chart reaches the heights the statistics give and a round trip climbs
    // at least its range. The ends keep their own altitudes.
    if (points.length > 1 && _length > 0) {
      final (Float64List lows, Float64List highs) = _extremes;
      for (int i = 0; i < _alt.length; i++) {
        final double a = _alt[i];
        if (a != lows.last && a != highs.last) continue;
        final int k = (_cum[i] / _length * (n - 1)).round();
        if (k > 0 && k < n - 1) raw[k] = a;
      }
    }
    double lo = raw[0];
    double hi = raw[0];
    for (final double a in raw) {
      if (a < lo) lo = a;
      if (a > hi) hi = a;
    }
    final Float64List out = Float64List(n);
    for (int k = 0; k < n; k++) {
      final double a = raw[k];
      final bool pinned = k == 0 ||
          k == n - 1 ||
          (a - lo).abs() <= 1e-9 ||
          (hi - a).abs() <= 1e-9;
      out[k] = pinned ? a : (raw[k - 1] + 2 * a + raw[k + 1]) / 4;
    }
    return out;
  }();

  /// Running climb along the smoothed profile: the level of the dead band
  /// and the metres climbed and descended after each sample.
  late final (Float64List, Float64List, Float64List) _climb = () {
    const int n = profileSamples;
    final Float64List level = Float64List(n);
    final Float64List up = Float64List(n);
    final Float64List down = Float64List(n);
    final Float64List p = _smoothed;
    level[0] = p[0];
    for (int k = 1; k < n; k++) {
      final double prev = level[k - 1];
      final double next = _band(prev, p[k]);
      level[k] = next;
      up[k] = up[k - 1] + (next > prev ? next - prev : 0);
      down[k] = down[k - 1] + (next < prev ? prev - next : 0);
    }
    return (level, up, down);
  }();

  static double _band(double level, double altitude) {
    if (level < altitude - climbDeadBand) return altitude - climbDeadBand;
    if (level > altitude + climbDeadBand) return altitude + climbDeadBand;
    return level;
  }

  /// Lowest and highest altitude of the dense polyline up to each vertex.
  late final (Float64List, Float64List) _extremes = () {
    final Float64List lo = Float64List(_alt.length);
    final Float64List hi = Float64List(_alt.length);
    lo[0] = _alt[0];
    hi[0] = _alt[0];
    for (int i = 1; i < _alt.length; i++) {
      lo[i] = math.min(lo[i - 1], _alt[i]);
      hi[i] = math.max(hi[i - 1], _alt[i]);
    }
    return (lo, hi);
  }();

  /// Statistics of the whole route.
  late final RouteStats stats = statsUpTo(1);

  /// Statistics of the part travelled up to [t]. Distance and climbing only
  /// ever grow with [t], and `statsUpTo(1)` equals [stats].
  RouteStats statsUpTo(double t) {
    t = _clampT(t);
    const int last = profileSamples - 1;
    final (Float64List level, Float64List up, Float64List down) = _climb;
    final Float64List p = _smoothed;
    final double x = t * last;
    final int k = math.min(x.floor(), last);
    double climbed = up[k];
    double descended = down[k];
    if (k < last) {
      final double f = x - k;
      if (f > 0) {
        final double here = p[k] + (p[k + 1] - p[k]) * f;
        final double next = _band(level[k], here);
        if (next > level[k]) {
          climbed += next - level[k];
        } else {
          descended += level[k] - next;
        }
      }
    } else {
      // At the finish the dead band settles on the last altitude, so that
      // climbing minus descending is exactly the change in altitude.
      final double end = p[last];
      if (end > level[last]) {
        climbed += end - level[last];
      } else {
        descended += level[last] - end;
      }
    }

    final (Float64List lows, Float64List highs) = _extremes;
    double lowest;
    double highest;
    if (points.length < 2) {
      lowest = _alt.first;
      highest = _alt.first;
    } else {
      final (_, int i, double f) = _locate(t * _length);
      final double here = _alt[i] + (_alt[i + 1] - _alt[i]) * f;
      final int done = f >= 1 ? i + 1 : i;
      lowest = math.min(lows[done], here);
      highest = math.max(highs[done], here);
    }
    return RouteStats(
      distanceKm: distanceKm * t,
      ascentM: climbed,
      descentM: descended,
      minAltM: lowest,
      maxAltM: highest,
    );
  }

  /// Turn-by-turn steps: depart at t = 0, then every real change of
  /// direction, then arrive at t = 1, sorted by t.
  late final List<TurnStep> turns = List<TurnStep>.unmodifiable(_findTurns());

  List<TurnStep> _findTurns() {
    final TurnStep depart = TurnStep(t: 0, km: 0, kind: TurnKind.depart);
    final TurnStep arrive = TurnStep(t: 1, km: distanceKm, kind: TurnKind.arrive);
    final double length = _length;
    if (points.length < 3 || !(length > 0)) return <TurnStep>[depart, arrive];

    // A corner of a straight-lined route turns within a vertex or two, but a
    // spline rounds each corner of its control polygon over a good part of
    // the segments beside it, which a short window sees only a slice of. So
    // turning is measured over a few window widths, narrowest first. A wider
    // window may sharpen the one turn that narrower windows found within its
    // reach, or add a turn where they found none, but it never swallows
    // turns that a narrower window told apart, such as two right turns
    // round a block.
    final Float64List angle = Float64List(points.length);
    final List<(int, int)> found = <(int, int)>[];
    for (int scale = 0; scale < _turnWindows.length; scale++) {
      final double window = _turnWindows[scale];
      final Float64List turn = _turningOver(length * window);
      for (final int i in _peaksOf(turn)) {
        final double t = _cum[i] / length;
        int near = -1;
        int count = 0;
        for (int k = 0; k < found.length; k++) {
          final (int j, int jScale) = found[k];
          if (jScale < scale && (_cum[j] / length - t).abs() <= window) {
            near = k;
            count++;
          }
        }
        if (scale == 0 || count == 0) {
          found.add((i, scale));
          angle[i] = turn[i];
        } else if (count == 1) {
          final int j = found[near].$1;
          if (_sameWay(angle[j], turn[i]) && turn[i].abs() > angle[j].abs()) {
            angle[j] = 0;
            found[near] = (i, scale);
            angle[i] = turn[i];
          }
        }
      }
    }

    final List<int> peaks = <int>[for (final (int i, int _) in found) i]
      ..sort((int a, int b) {
        final int byStrength = angle[b].abs().compareTo(angle[a].abs());
        return byStrength != 0 ? byStrength : a.compareTo(b);
      });
    final List<int> kept = <int>[];
    for (final int i in peaks) {
      final double t = _cum[i] / length;
      if (t < _turnEndGap || t > 1 - _turnEndGap) continue;
      final bool crowded = kept.any(
        (int j) => (_cum[j] / length - t).abs() < _turnMergeGap,
      );
      if (crowded) continue;
      kept.add(i);
      if (kept.length == _maxTurns) break;
    }
    kept.sort();
    return <TurnStep>[
      depart,
      for (final int i in kept)
        TurnStep(
          t: _cum[i] / length,
          km: distanceKm * _cum[i] / length,
          kind: _kindOf(angle[i]),
          degrees: angle[i] * 180 / math.pi,
        ),
      arrive,
    ];
  }

  /// The change of bearing across each vertex, between the chords from
  /// [reach] back to the vertex and from the vertex to [reach] ahead, so that
  /// a corner reads as one clean turn and a bend much longer than the window
  /// reads as none. Zero where the window does not fit.
  Float64List _turningOver(double reach) {
    final int n = points.length;
    final Float64List turn = Float64List(n);
    for (int i = 1; i < n - 1; i++) {
      final double s = _cum[i];
      if (s < reach || s > _length - reach) continue;
      final Offset here = points[i];
      final Offset dIn = here - _locate(s - reach).$1;
      final Offset dOut = _locate(s + reach).$1 - here;
      if (dIn.distanceSquared < 1e-24 || dOut.distanceSquared < 1e-24) continue;
      double delta = _bearing(dOut) - _bearing(dIn);
      while (delta > math.pi) {
        delta -= 2 * math.pi;
      }
      while (delta <= -math.pi) {
        delta += 2 * math.pi;
      }
      turn[i] = delta;
    }
    return turn;
  }

  /// One vertex per run of strong turning in one direction, strongest
  /// first. A hairpin turns through half a circle over a stretch of
  /// vertices, and the sign of an exact reversal is a matter of rounding, so
  /// near-reversals stay in one run and the peak is the middle of its
  /// flattest top.
  static List<int> _peaksOf(Float64List turn) {
    final int n = turn.length;
    final List<int> peaks = <int>[];
    int start = -1;
    void closeRun(int end) {
      if (start < 0) return;
      double top = 0;
      for (int i = start; i < end; i++) {
        top = math.max(top, turn[i].abs());
      }
      final List<int> crest = <int>[
        for (int i = start; i < end; i++)
          if (turn[i].abs() >= top - _crestTolerance) i,
      ];
      peaks.add(crest[crest.length ~/ 2]);
      start = -1;
    }

    for (int i = 1; i < n - 1; i++) {
      final double a = turn[i].abs();
      if (a < _slightTurn) {
        closeRun(i);
        continue;
      }
      if (start >= 0) {
        final double previous = turn[i - 1];
        final bool flipped = (previous > 0) != (turn[i] > 0);
        if (flipped && (a < _reversal || previous.abs() < _reversal)) closeRun(i);
      }
      if (start < 0) start = i;
    }
    closeRun(n - 1);
    return peaks
      ..sort((int a, int b) {
        final int byStrength = turn[b].abs().compareTo(turn[a].abs());
        return byStrength != 0 ? byStrength : a.compareTo(b);
      });
  }

  /// Whether two turns bend the same way; near-reversals bend either way.
  static bool _sameWay(double a, double b) =>
      (a > 0) == (b > 0) || (a.abs() >= _reversal && b.abs() >= _reversal);

  /// Half-widths of the windows over which turning is measured, as shares
  /// of the route, narrowest first.
  static const List<double> _turnWindows = <double>[0.015, 0.03, 0.06];

  /// Turns closer than this share of the route are one manoeuvre.
  static const double _turnMergeGap = 0.03;

  /// Turns this close to either end belong to departing or arriving.
  static const double _turnEndGap = 0.02;

  static const int _maxTurns = 24;

  /// Turning within this of a run's strongest counts as its top, in radians.
  static const double _crestTolerance = 0.01;

  /// Beyond this a turn is a near-reversal whose sign means nothing.
  static const double _reversal = 168 * math.pi / 180;

  static const double _slightTurn = 25 * math.pi / 180;
  static const double _plainTurn = 50 * math.pi / 180;
  static const double _sharpTurn = 115 * math.pi / 180;
  static const double _uTurn = 160 * math.pi / 180;

  static TurnKind _kindOf(double delta) {
    final double a = delta.abs();
    final bool right = delta > 0;
    if (a > _uTurn) return TurnKind.uTurn;
    if (a > _sharpTurn) return right ? TurnKind.sharpRight : TurnKind.sharpLeft;
    if (a > _plainTurn) return right ? TurnKind.right : TurnKind.left;
    return right ? TurnKind.slightRight : TurnKind.slightLeft;
  }
}
