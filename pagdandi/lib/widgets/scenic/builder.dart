part of '../scenic.dart';

/// Builds a [_Scene] for one spec at one size.
///
/// Everything is laid out in a canonical orientation: light comes from the
/// left, the sun or moon sits in the left third, the main subject right of
/// centre. Half of all seeds are mirrored when painted.
///
/// Ridges are functions of a "world" x in which the 16:9 card sees the range
/// 0..1. Narrower boxes see a zoomed crop around the centre, so a thumbnail,
/// a card and a full-screen backdrop of one spec show the same place.
class _SceneBuilder {
  _SceneBuilder(this.spec, this.w, this.h)
    : seedH = _hash32(spec.seed & 0xFFFFFFFF),
      pal = _Palette.of(spec) {
    final aspect = w / h;
    // Tall formats carry large type over the top, so land stays out of the
    // upper 44 percent there.
    final limit = aspect >= 1.2
        ? 0.16
        : aspect <= 0.62
        ? 0.44
        : _lerp(0.44, 0.16, (aspect - 0.62) / (1.2 - 0.62));
    landTop = h * limit;
    landH = h - landTop;
    span = math.pow((w / landH) / 2.1, 0.6).toDouble().clamp(0.5, 1.2);
    unit = w / span;
    s = unit / 372;
    travel = w * 0.06;
    pad = travel + 4;
    n = ((w + 2 * pad) / 1.2).round().clamp(48, 640);
    xs = Float32List(n);
    wx = Float64List(n);
    for (var k = 0; k < n; k++) {
      final x = -pad + (w + 2 * pad) * k / (n - 1);
      xs[k] = x;
      wx[k] = toWorld(x);
    }
    final least = math.min(w, h);
    tiny = least < 84;
    small = least < 150;
    tall = aspect < 0.8;
  }

  final ScenicSpec spec;
  final double w;
  final double h;
  final int seedH;
  final _Palette pal;

  /// Top of the zone that land may occupy, and its height.
  late final double landTop;
  late final double landH;

  /// Width of the world range this box sees, and pixels per world unit.
  late final double span;
  late final double unit;

  /// Size of details relative to the 16:9 card.
  late final double s;

  /// Parallax travel of the nearest sheet and the overscan that hides it.
  late final double travel;
  late final double pad;

  /// The shared sampling grid: pixel x and world x of each column.
  late final int n;
  late final Float32List xs;
  late final Float64List wx;

  late final bool tiny;
  late final bool small;
  late final bool tall;

  final List<_Layer> _sky = <_Layer>[];
  final List<_Layer> land = <_Layer>[];

  // Set by the biome through [placeSun].
  late Float32List skyline;
  double horizonY = 0;
  double sunX = 0;
  double sunY = 0;
  double sunR = 0;

  /// Spots the biome offers for features; see features.dart.
  final _Sites sites = _Sites();

  bool has(ScenicFeature f) => spec.features.contains(f);

  // --- randomness ----------------------------------------------------------

  double rnd(int stream, [int i = 0]) => _rnd(seedH, stream, i);

  double pick(int stream, double a, double b, [int i = 0]) =>
      a + (b - a) * _rnd(seedH, stream, i);

  double noise(int stream, double x, {bool angular = false}) =>
      _noise(seedH, stream, x, angular: angular);

  double fbm(
    int stream,
    double x, {
    int octaves = 4,
    double gain = 0.5,
    bool angular = false,
  }) => _fbm(seedH, stream, x, octaves: octaves, gain: gain, angular: angular);

  // --- geometry ------------------------------------------------------------

  /// Pixel y at a fraction of the land zone (0 = its top, 1 = bottom edge).
  double yf(double f) => landTop + landH * f;

  double toPx(double worldX) => ((worldX - 0.5) / span + 0.5) * w;

  double toWorld(double px) => 0.5 + (px / w - 0.5) * span;

  double _col(double px) => (px + pad) / (w + 2 * pad) * (n - 1);

  int indexOf(double px) => _col(px).round().clamp(0, n - 1);

  /// Height of a crest at pixel x.
  double crest(Float32List ys, double px) {
    final c = _col(px).clamp(0.0, n - 1.0);
    final i = math.min(c.floor(), n - 2);
    return _lerp(ys[i], ys[i + 1], c - i);
  }

  /// Highest point (smallest y) of a crest between two pixel positions.
  double highest(Float32List ys, double x0, double x1) {
    var best = double.infinity;
    for (var i = indexOf(x0); i <= indexOf(x1); i++) {
      if (ys[i] < best) best = ys[i];
    }
    return best;
  }

  /// Lowest point (largest y) of a crest between two pixel positions.
  double lowest(Float32List ys, double x0, double x1) {
    var best = -double.infinity;
    for (var i = indexOf(x0); i <= indexOf(x1); i++) {
      if (ys[i] > best) best = ys[i];
    }
    return best;
  }

  /// Samples a height function (0 = [baseY], 1 = [topY]) of world x.
  Float32List sample(double Function(double x) f, double topY, double baseY) {
    final ys = Float32List(n);
    for (var k = 0; k < n; k++) {
      ys[k] = baseY - (baseY - topY) * f(wx[k]);
    }
    return ys;
  }

  /// The upper envelope of several crests.
  Float32List envelope(List<Float32List> crests) {
    final ys = Float32List(n);
    for (var k = 0; k < n; k++) {
      var y = double.infinity;
      for (final c in crests) {
        if (c[k] < y) y = c[k];
      }
      ys[k] = y;
    }
    return ys;
  }

  /// A crest with its sharp points worn round: two passes of a moving
  /// average [radius] pixels wide.
  Float32List soften(Float32List ys, double radius) {
    final dx = (w + 2 * pad) / (n - 1);
    final r = (radius / dx).round();
    if (r < 1) return ys;
    var src = ys;
    for (var pass = 0; pass < 2; pass++) {
      final out = Float32List(n);
      var sum = 0.0;
      for (var k = -r; k <= r; k++) {
        sum += src[k.clamp(0, n - 1)];
      }
      for (var k = 0; k < n; k++) {
        out[k] = sum / (2 * r + 1);
        sum += src[(k + r + 1).clamp(0, n - 1)] - src[(k - r).clamp(0, n - 1)];
      }
      src = out;
    }
    return src;
  }

  /// Appends columns [from]..[to] of a crest to [path], dropping points that
  /// lie on a straight run so that repaints stay cheap.
  void _trace(Path path, Float32List ys, int from, int to, {bool move = false}) {
    const tol = 0.11;
    final dir = to >= from ? 1 : -1;
    var ax = xs[from].toDouble();
    var ay = ys[from].toDouble();
    if (move) {
      path.moveTo(ax, ay);
    } else {
      path.lineTo(ax, ay);
    }
    var lo = -double.infinity;
    var hi = double.infinity;
    var px = ax;
    var py = ay;
    var pending = false;
    for (var k = from + dir; dir > 0 ? k <= to : k >= to; k += dir) {
      final x = xs[k].toDouble();
      final y = ys[k].toDouble();
      final dx = x - ax;
      final slope = (y - ay) / dx;
      if (pending && (slope < lo || slope > hi)) {
        path.lineTo(px, py);
        ax = px;
        ay = py;
        lo = -double.infinity;
        hi = double.infinity;
      }
      final ddx = x - ax;
      final a = (y - tol - ay) / ddx;
      final b = (y + tol - ay) / ddx;
      lo = math.max(lo, math.min(a, b));
      hi = math.min(hi, math.max(a, b));
      px = x;
      py = y;
      pending = true;
    }
    if (pending) path.lineTo(px, py);
  }

  /// Everything below a crest, down past the bottom edge.
  Path under(Float32List ys, {double? bottom}) {
    final b = bottom ?? h + 2;
    final path = Path()..moveTo(xs[0], b);
    _trace(path, ys, 0, n - 1);
    path
      ..lineTo(xs[n - 1], b)
      ..close();
    return path;
  }

  /// The area between two crests wherever [lower] really is below [upper].
  Path between(Float32List upper, Float32List lower, {int from = 0, int? to}) {
    final end = to ?? n - 1;
    final path = Path();
    var k = from;
    while (k <= end) {
      while (k <= end && lower[k] - upper[k] <= 0.05) {
        k++;
      }
      if (k > end) break;
      final start = math.max(from, k - 1);
      while (k <= end && lower[k] - upper[k] > 0.05) {
        k++;
      }
      final stop = math.min(end, k);
      _trace(path, upper, start, stop, move: true);
      // The run closes on the upper crest at both ends, so it tapers to a
      // point instead of ending in a blunt step.
      final from2 = lower[stop] - upper[stop] > 0.05 ? stop : stop - 1;
      final to2 = lower[start] - upper[start] > 0.05 ? start : start + 1;
      if (from2 >= to2) _trace(path, lower, from2, to2);
      path.close();
    }
    return path;
  }

  // --- paint ---------------------------------------------------------------

  Paint flat(Color c) => Paint()..color = c;

  /// Vertical two-colour fade between two heights.
  Paint fade(double y0, double y1, Color top, Color bottom) => Paint()
    ..shader = ui.Gradient.linear(
      Offset(0, y0),
      Offset(0, y1 <= y0 ? y0 + 1 : y1),
      <Color>[top, bottom],
    );

  /// Parallax depth of a ridge at palette depth [d].
  double sheetDepth(double d) => 0.14 + 0.86 * math.pow(_clamp01(d), 1.25);

  /// Starts a new land sheet at palette depth [d].
  _Still sheet(double d) {
    final layer = _Still(sheetDepth(d));
    land.add(layer);
    return layer;
  }

  /// A ridge filled with its colour at the crest, dissolving a little into
  /// haze towards its foot: the basis of the layered look.
  void ridgeFill(
    _Still layer,
    Float32List ys,
    Color color, {
    double haze = 0.3,
    double? reach,
    Color? into,
  }) {
    final top = highest(ys, 0, w);
    final length = reach ?? landH * 0.3;
    final foot = _mix(color, into ?? pal.haze, haze);
    layer.add(under(ys), fade(top, top + length, color, foot));
  }

  // --- sky -----------------------------------------------------------------

  /// Fixes the sun or moon against the far skyline. Biomes call this as soon
  /// as they know their skyline, before building anything that needs the
  /// light position. [horizon] is where the sky gradient ends.
  void placeSun(Float32List farSkyline, {double? horizon}) {
    skyline = farSkyline;
    horizonY = horizon ?? lowest(farSkyline, 0, w);
    final base = math.min(w, h * 1.15);
    final time = spec.time;
    final low = time == ScenicTime.dawn ||
        time == ScenicTime.golden ||
        time == ScenicTime.dusk;
    sunR = base *
        switch (time) {
          ScenicTime.dawn => 0.045,
          ScenicTime.day => 0.036,
          ScenicTime.golden => 0.058,
          ScenicTime.dusk => 0.072,
          ScenicTime.night => 0.042,
        };
    if (tiny) sunR *= 1.25;
    if (low) {
      // A low sun looks best in the deepest notch of the skyline.
      var bestX = w * 0.3;
      var bestY = -double.infinity;
      for (var i = 0; i < 14; i++) {
        final x = w * (0.19 + 0.2 * (i + rnd(11, i) * 0.6) / 14);
        final y = highest(farSkyline, x - sunR * 0.9, x + sunR * 0.9);
        if (y > bestY) {
          bestY = y;
          bestX = x;
        }
      }
      sunX = bestX;
      final lift = switch (time) {
        ScenicTime.dawn => 1.45,
        ScenicTime.golden => 1.9,
        _ => 0.12,
      };
      sunY = bestY - sunR * lift;
    } else {
      sunX = w * pick(12, 0.2, 0.34);
      final roof = highest(farSkyline, sunX - sunR * 2, sunX + sunR * 2);
      // Tall backdrops carry type over the top of the sky, so their sun or
      // moon keeps to the band just above the land.
      final wish = tall ? landTop * 0.8 : landTop * 0.62;
      sunY = math.max(sunR * 2.3, math.min(wish, roof - sunR * 3));
    }
  }

  void _buildSky() {
    final back = _Still(0);
    final stops = pal.skyStops;
    back.add(
      Path()..addRect(Rect.fromLTRB(-pad, -2, w + pad, h + 2)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, math.max(horizonY, h * 0.2)),
          pal.sky,
          stops,
        ),
    );
    _sky.add(back);
    _buildStars();
    _buildDisc();
    _buildClouds();
  }

  void _buildStars() {
    final time = spec.time;
    if (time != ScenicTime.night && time != ScenicTime.dusk) return;
    final night = time == ScenicTime.night;
    final floor = math.min(horizonY, landTop + landH * 0.35);
    final area = w * floor;
    var count = tall ? (area / 5200).round().clamp(10, 30) : (area / 800).round().clamp(8, 70);
    if (!night) count = (count * 0.22).round().clamp(2, 12);
    if (tiny) count = math.min(count, 7);
    final size = math.sqrt(s).clamp(0.6, 1.5);
    final steady = <Path>[Path(), Path(), Path()];
    final twinkling = <Path>[Path(), Path(), Path(), Path()];
    for (var i = 0; i < count; i++) {
      final x = -pad + rnd(21, i) * (w + 2 * pad);
      // Stars thin out towards the horizon; at dusk only the top has any.
      final v = math.pow(rnd(22, i), night ? 1.5 : 2.4).toDouble();
      final y = v * floor * (night ? 0.94 : 0.5);
      final dx = x - sunX;
      final dy = y - sunY;
      if (dx * dx + dy * dy < sunR * sunR * 6) continue;
      final big = rnd(23, i);
      final r = size * (0.45 + 0.75 * big * big);
      final circle = Rect.fromCircle(center: Offset(x, y), radius: r);
      if (big > 0.72 && !tiny) {
        twinkling[i % twinkling.length].addOval(circle);
      } else {
        steady[y < floor * 0.4 ? 0 : (y < floor * 0.7 ? 1 : 2)].addOval(circle);
      }
    }
    final star = pal.disc;
    final dim = _Still(0.01);
    const alphas = <double>[0.85, 0.6, 0.38];
    for (var i = 0; i < steady.length; i++) {
      dim.add(steady[i], flat(_alpha(star, alphas[i] * (night ? 1 : 0.7))));
    }
    _sky.add(dim);
    for (var i = 0; i < twinkling.length; i++) {
      _sky.add(
        _Twinkle(
          0.01,
          twinkling[i],
          _alpha(star, night ? 0.95 : 0.7),
          cycles: 3 + i * 2,
          offset: rnd(24, i),
        ),
      );
    }
  }

  void _buildDisc() {
    final time = spec.time;
    final layer = _Still(0.03);
    final centre = Offset(sunX, sunY);
    final reach = sunR *
        switch (time) {
          ScenicTime.dawn => 6.0,
          ScenicTime.day => 4.4,
          ScenicTime.golden => 6.5,
          ScenicTime.dusk => 6.5,
          ScenicTime.night => 5.0,
        };
    final glow = pal.glow;
    layer.add(
      Path()..addOval(Rect.fromCircle(center: centre, radius: reach)),
      Paint()
        ..shader = ui.Gradient.radial(
          centre,
          reach,
          <Color>[
            _alpha(glow, pal.glowAlpha),
            _alpha(glow, pal.glowAlpha * 0.42),
            _alpha(glow, pal.glowAlpha * 0.12),
            _alpha(glow, 0),
          ],
          const <double>[0, 0.28, 0.62, 1],
        ),
    );
    if (time == ScenicTime.night) {
      // A waxing crescent with a ghost of the dark side.
      final full = Path()..addOval(Rect.fromCircle(center: centre, radius: sunR));
      final bite = Path()
        ..addOval(
          Rect.fromCircle(
            center: centre + Offset(sunR * 0.52, -sunR * 0.2),
            radius: sunR * 0.92,
          ),
        );
      layer
        ..add(full, flat(_alpha(pal.disc, 0.1)))
        ..add(Path.combine(PathOperation.difference, full, bite), flat(pal.disc));
    } else {
      layer.add(
        Path()..addOval(Rect.fromCircle(center: centre, radius: sunR)),
        flat(pal.disc),
      );
    }
    _sky.add(layer);
  }

  void _buildClouds() {
    final time = spec.time;
    final alpha = switch (time) {
      ScenicTime.dawn => 0.66,
      ScenicTime.day => 0.86,
      ScenicTime.golden => 0.62,
      ScenicTime.dusk => 0.52,
      ScenicTime.night => 0.24,
    };
    // Cloud size follows the box but not the width of a long banner.
    final base = math.min(w, h * 1.9);
    // A seed picks one kind of sky, so that a picture never mixes styles:
    // calm streaks, or a fair-weather heap or two beside a streak.
    final fair = !tiny && time != ScenicTime.night && rnd(36) < 0.45;
    final roll = rnd(30);
    final extra = ((w / base) - 1.2).floor().clamp(0, 3);
    final count = tiny ? 1 : (tall ? 1 : 2) + (roll < 0.4 ? 0 : 1) + extra;
    // Clouds sit wholly in open sky: a cloud that touches a summit reads as
    // smoke. Buildings on the crests stand above the reported skyline.
    final built = has(ScenicFeature.fort) ||
        has(ScenicFeature.temple) ||
        has(ScenicFeature.stupa) ||
        has(ScenicFeature.prayerFlags);
    final margin = landH * 0.05 + (built ? 12 * fs : 0) + 2;
    // Tall backdrops carry type over the top of the sky, so their clouds keep
    // to the band just above the land.
    final zoneTop = tall ? landTop * 0.72 : h * 0.05;
    final zoneBottom = tall ? landTop : h;
    final turn = rnd(37);
    final order = rnd(38) < 0.5;
    final placed = <Rect>[];
    final glow = sunR * (time == ScenicTime.day ? 1.6 : 2.1);
    for (var i = 0; i < count; i++) {
      final heap = fair && (count == 1 || i < count - 1);
      final share = tall ? pick(31, 0.2, 0.3, i) : (heap ? pick(31, 0.2, 0.3, i) : pick(31, 0.26, 0.44, i));
      final length = base * share * (tiny ? 1.4 : 1);
      final shape = heap
          ? _heapCloud(length, length * pick(32, 0.19, 0.25, i), 35 + i)
          : _bandCloud(length, math.max(length * pick(32, 0.05, 0.075, i), 1.6), 35 + i,
              twin: !small && rnd(39, i) < 0.55);
      final b = shape.$1.getBounds();
      final row = (order ? i : count - 1 - i) / count;
      final f = heap ? 0.45 + 0.4 * rnd(34, i) : _clamp01(row + (0.2 + 0.6 * rnd(34, i)) / count);
      Offset? at;
      for (var k = 0; k < 9 && at == null; k++) {
        final x0 = w * 0.03 - b.left;
        final x1 = w * 0.97 - b.right;
        if (x1 < x0) break;
        final t = (turn + (i + 0.5) / count + k * 0.382 + pick(33, -0.06, 0.06, i)) % 1.0;
        final cx = _lerp(x0, x1, t);
        final roof = highest(skyline, cx + b.left - 2, cx + b.right + 2);
        final lo = zoneTop - b.top;
        final hi = math.min(zoneBottom, roof - margin) - b.bottom;
        if (hi < lo) continue;
        final cy = _lerp(lo, hi, f);
        final r = b.shift(Offset(cx, cy));
        final dx = math.max(0.0, math.max(r.left - sunX, sunX - r.right));
        final dy = math.max(0.0, math.max(r.top - sunY, sunY - r.bottom));
        if (dx * dx + dy * dy < glow * glow) continue;
        final gap = Rect.fromLTRB(r.left - length * 0.08, r.top - b.height * 0.8, r.right + length * 0.08, r.bottom + b.height * 0.8);
        if (placed.any(gap.overlaps)) continue;
        placed.add(r);
        at = Offset(cx, cy);
      }
      if (at == null) continue;
      final top = at.dy + b.top;
      final bottom = at.dy + b.bottom;
      final layer = _Drift(
        0.05 + 0.02 * i,
        left: -pad - b.width - 2,
        span: w + 2 * pad + 2 * b.width + 4,
        home: at.dx + b.left,
      )..add(
          shape.$1.shift(at),
          fade(top, bottom, _alpha(pal.cloud, alpha), _alpha(pal.cloud, alpha * 0.74)),
        );
      final shade = shape.$2;
      if (shade != null) {
        // The underside of a heap is a shade darker, which gives it volume.
        final under = _tone(_mix(pal.cloud, pal.horizon, 0.4), dl: -0.035);
        layer.add(shade.shift(at), flat(_alpha(under, alpha * 0.9)));
      }
      _sky.add(layer);
    }
  }

  /// A closed outline through [top] (left to right) and back along
  /// [bottom], smoothed by curving through the midpoints.
  static Path _outline(List<Offset> top, List<Offset> bottom) {
    final pts = <Offset>[...top, ...bottom.reversed];
    final path = Path();
    final count = pts.length;
    final first = Offset.lerp(pts[count - 1], pts[0], 0.5)!;
    path.moveTo(first.dx, first.dy);
    for (var i = 0; i < count; i++) {
      final p = pts[i];
      final next = Offset.lerp(p, pts[(i + 1) % count], 0.5)!;
      path.quadraticBezierTo(p.dx, p.dy, next.dx, next.dy);
    }
    return path..close();
  }

  /// A long, calm streak tapering to fine ends, [length] wide and about
  /// [thick] high, centred on the origin, with a few soft swells along its
  /// back. With [twin] a shorter streak trails below it.
  (Path, Path?) _bandCloud(double length, double thick, int stream, {bool twin = false}) {
    Path lens(double cx, double cy, double len, double th, int salt) {
      const steps = 18;
      final swells = <(double, double, double)>[
        for (var j = 0; j < 3; j++)
          (pick(stream, 0.18, 0.82, salt + j), pick(stream + 50, 0.12, 0.24, salt + j), pick(stream + 51, 0.4, 1, salt + j)),
      ];
      final lift = pick(stream + 52, -0.12, 0.12, salt);
      final top = <Offset>[];
      final bottom = <Offset>[];
      for (var k = 0; k <= steps; k++) {
        final t = k / steps;
        final taper = math.pow(math.sin(math.pi * t), 0.85).toDouble();
        var swell = 0.0;
        for (final (c, r, a) in swells) {
          final u = (t - c) / r;
          swell = math.max(swell, a * math.exp(-u * u));
        }
        final x = cx - len / 2 + len * t;
        // The ends sit at slightly different heights so the streak leans.
        final y = cy + lift * th * (t - 0.5) * 2;
        top.add(Offset(x, y - th * 0.68 * taper * (0.62 + 0.38 * swell)));
        if (k > 0 && k < steps) {
          bottom.add(Offset(x, y + th * 0.32 * math.pow(math.sin(math.pi * t), 1.3).toDouble()));
        }
      }
      return _outline(top, bottom);
    }

    final path = lens(0, 0, length, thick, 0);
    if (twin) {
      final shift = pick(stream + 53, -0.28, 0.28);
      path.addPath(lens(length * shift, thick * 1.25, length * pick(stream + 54, 0.42, 0.6), thick * 0.62, 7), Offset.zero);
    }
    return (path, null);
  }

  /// A low fair-weather heap [length] wide and [height] high, centred on the
  /// origin: broad lobes rather than round puffs, on a softly rounded base.
  /// The second path is the shaded underside.
  (Path, Path?) _heapCloud(double length, double height, int stream) {
    final lobes = small ? 3 : 3 + (rnd(stream + 40) * 2.99).floor();
    final peak = pick(stream + 41, 0.32, 0.68);
    final domes = <(double, double, double)>[];
    for (var j = 0; j < lobes; j++) {
      final c = _lerp(0.15, 0.85, (j + pick(stream + 42, 0.25, 0.75, j)) / lobes);
      final near = 1 - math.min(1.0, (c - peak).abs() / 0.5);
      domes.add((c, pick(stream + 43, 0.13, 0.2, j) * (0.8 + 0.4 * near), height * (0.45 + 0.55 * near) * pick(stream + 44, 0.85, 1, j)));
    }
    const steps = 36;
    final top = <Offset>[];
    final bottom = <Offset>[];
    final lineTop = <Offset>[];
    for (var k = 0; k <= steps; k++) {
      final t = k / steps;
      final x = -length / 2 + length * t;
      final end = math.sin(math.pi * t);
      // A low skirt carries the lobes out to rounded ends.
      var y = height * 0.32 * math.pow(end, 0.35).toDouble();
      for (final (c, r, a) in domes) {
        final u = (t - c) / r;
        if (u.abs() < 1) y = math.max(y, a * math.sqrt(1 - u * u));
      }
      final base = height * 0.08 * math.pow(end, 0.5).toDouble();
      top.add(Offset(x, -y));
      if (k > 0 && k < steps) {
        bottom.add(Offset(x, base));
        lineTop.add(Offset(x, base - math.min(y + base, height * 0.3) * math.pow(end, 0.4).toDouble()));
      }
    }
    final body = _outline(top, bottom);
    final shade = _outline(lineTop, bottom);
    return (body, shade);
  }

  /// Low mist lying in front of a ridge whose foot is at about [y1].
  void mist(double d, double y0, double y1, {double strength = 1, int stream = 0}) {
    final reach = w * 0.035;
    final layer = _Sway(sheetDepth(d), reach: reach, offset: rnd(41, stream));
    final c = _mix(pal.haze, pal.horizon, 0.4);
    layer.add(
      Path()..addRect(Rect.fromLTRB(-pad - reach, y0, w + pad + reach, y1 + 2)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, y0),
          Offset(0, y1),
          <Color>[_alpha(c, 0), _alpha(c, 0.5 * strength), _alpha(c, 0.82 * strength)],
          const <double>[0, 0.62, 1],
        ),
    );
    if (!tiny) {
      // Drifting banks that thin out at both ends rather than stopping.
      final thick = math.max((y1 - y0) * 0.13, 1.2);
      final bank = _alpha(c, 0.36 * strength);
      for (var i = 0; i < 3; i++) {
        final len = w * pick(42, 0.22, 0.5, stream * 8 + i);
        final x = -pad + rnd(43, stream * 8 + i) * (w + 2 * pad - len);
        final y = _lerp(y0, y1, 0.42 + 0.2 * i);
        layer.add(
          Path()..addRRect(RRect.fromLTRBR(x, y - thick / 2, x + len, y + thick / 2, Radius.circular(thick / 2))),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(x, 0),
              Offset(x + len, 0),
              <Color>[_alpha(c, 0), bank, bank, _alpha(c, 0)],
              const <double>[0, 0.3, 0.7, 1],
            ),
        );
      }
    }
    land.add(layer);
  }

  // --- assembly ------------------------------------------------------------

  _Scene build() {
    switch (spec.biome) {
      case ScenicBiome.himalaya:
        buildHimalaya();
      case ScenicBiome.sahyadri:
        buildSahyadri();
      case ScenicBiome.satpura:
        buildSatpura();
      case ScenicBiome.ghats:
        buildGhats();
      case ScenicBiome.coast:
        buildCoast();
      case ScenicBiome.desert:
        buildDesert();
      case ScenicBiome.lakeside:
        buildLakeside();
      case ScenicBiome.city:
        buildCity();
    }
    _buildSky();
    return _Scene(
      width: w,
      height: h,
      flip: rnd(1) < 0.5,
      travel: travel,
      layers: <_Layer>[..._sky, ...land],
    );
  }
}
