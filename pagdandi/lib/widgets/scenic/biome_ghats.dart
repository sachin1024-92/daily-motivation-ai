part of '../scenic.dart';

// Daylight greens of a tea estate: clipped bushes in the sun, the same
// bushes in shade, and the dark native wood that fills the folds.
const Color _teaLit = Color(0xFF97BC57);
const Color _teaShade = Color(0xFF64944A);
const Color _sholaGreen = Color(0xFF2B5133);
const Color _estateRoad = Color(0xFFE6D3A8);

/// One rounded hill of a row: centre and half width in world units, height
/// as a share of the row's relief. [skew] moves the summit off centre and
/// [shoulder] adds a lower spur on the other side, so no two hills share a
/// silhouette.
class _Mound {
  const _Mound(this.c, this.half, this.height, {this.skew = 0, this.shoulder = 0});

  final double c;
  final double half;
  final double height;
  final double skew;
  final double shoulder;

  double at(double x) {
    final t = (x - c) / half;
    if (t.abs() >= 1) return 0;
    // Convex near the summit, concave towards the foot, like worn hills.
    final u = t < skew ? (t - skew) / (1 + skew) : (t - skew) / (1 - skew);
    final body = math.pow(1 - math.pow(u.abs(), 2.3), 1.7).toDouble();
    if (shoulder <= 0) return height * body;
    final side = skew < 0 ? 0.5 : -0.5;
    final g = (t - side) / 0.24;
    final spur = shoulder * math.exp(-g * g) * (1 - t * t);
    return height * math.max(body, spur);
  }
}

extension _Ghats on _SceneBuilder {
  /// A crest that is level at pixel height [y].
  Float32List level(double y) => Float32List(n)..fillRange(0, n, y);

  /// Crest of a hazy far range: soft undulation with one broad massif.
  Float32List blueRange(int stream, double topY, double baseY, {required double peakAt, double peakW = 0.22, double freq = 2.6}) {
    return sample((double x) {
      final body = fbm(stream, x * freq, octaves: 4, gain: 0.52);
      final g = (x - peakAt) / peakW;
      return 0.12 + 0.62 * body + 0.32 * math.exp(-g * g);
    }, topY, baseY);
  }

  /// Hills spread across a row: [count] centres a little irregularly spaced
  /// over the world range a box of any shape may see.
  List<_Mound> mounds(int stream, {required double spacing, required double half, double from = -0.42, double to = 1.42}) {
    final out = <_Mound>[];
    var c = from + pick(stream, 0, spacing);
    var i = 0;
    while (c < to) {
      out.add(
        _Mound(
          c,
          half * pick(stream + 1, 0.85, 1.3, i),
          pick(stream + 2, 0.5, 1.0, i),
          skew: pick(stream + 4, -0.35, 0.35, i),
          shoulder: rnd(stream + 5, i) < 0.6 ? pick(stream + 6, 0.45, 0.7, i) : 0,
        ),
      );
      c += spacing * pick(stream + 3, 0.75, 1.25, i);
      i++;
    }
    return out;
  }

  /// Rows of clipped tea over one hill: curves that hug its crest near the
  /// top and converge towards its foot at the sides, as contour planting
  /// does. Where rows crowd together they thin out instead of merging.
  Path teaRows(Float32List ys, double baseY, {required double gap, double share = 0.36}) {
    final path = Path();
    if (tiny) return path;
    final top = highest(ys, -pad, w + pad);
    // A very tall box would otherwise lay a thousand rows; past a few dozen
    // they read as texture anyway.
    final count = math.min(160, ((baseY - top) / gap).floor());
    if (count < 3) return path;
    // Rows are empty off the hill, so only the stretch it stands on (and a
    // sample either side, where its runs taper) is worth walking.
    var first = n;
    var last = -1;
    for (var k = 0; k < n; k++) {
      if (baseY - ys[k] > 0.05) {
        if (first == n) first = k;
        last = k;
      }
    }
    if (last < 0) return path;
    final from = math.max(0, first - 1);
    final to = math.min(n - 1, last + 1);
    final upper = Float32List(n);
    final lower = Float32List(n);
    for (var r = 1; r < count; r++) {
      final t0 = math.pow(r / count, 1.15).toDouble();
      final t1 = math.pow((r + 1) / count, 1.15).toDouble();
      for (var k = from; k <= to; k++) {
        final y0 = ys[k];
        final depth = math.max(0.0, baseY - y0);
        upper[k] = y0 + depth * t0;
        lower[k] = upper[k] + depth * (t1 - t0) * share;
      }
      path.addPath(between(upper, lower, from: from, to: to), Offset.zero);
    }
    return path;
  }

  /// An estate road that follows the contour across a hill, dropping
  /// gently from one side to the other.
  Path estateRoad(Float32List ys, double baseY, _Mound m, int stream, {required double thick}) {
    if (small) return Path();
    final t0 = pick(stream, 0.2, 0.3);
    final t1 = t0 + pick(stream + 1, 0.12, 0.2);
    final a = indexOf(toPx(m.c - m.half * 0.95));
    final b = indexOf(toPx(m.c + m.half * 0.95));
    final upper = Float32List(n);
    final lower = Float32List(n);
    for (var k = 0; k < n; k++) {
      final f = b > a ? _clamp01((k - a) / (b - a)) : 0.0;
      final y0 = ys[k];
      upper[k] = y0 + math.max(0.0, baseY - y0) * _lerp(t0, t1, f);
      lower[k] = upper[k] + thick * (0.6 + 0.6 * f);
    }
    return between(upper, lower, from: a, to: b);
  }

  /// Tall, thin shade trees standing over the tea in loose ranks.
  void silverOaks(Path path, Float32List ys, double baseY, _Mound m, {required double height, required int stream, required int count}) {
    if (small) return;
    for (var i = 0; i < count; i++) {
      final x = toPx(m.c + m.half * pick(stream, -0.75, 0.75, i));
      final top = crest(ys, x);
      final depth = baseY - top;
      final f = _lerp(0.1, 0.7, rnd(stream + 1, i));
      final y = top + depth * f;
      final hgt = height * pick(stream + 2, 0.75, 1.1, i) * (0.8 + 0.45 * f);
      if (y - top < hgt * 0.2) continue;
      final lean = pick(stream + 3, -0.04, 0.04, i) * hgt;
      _limb(path, x, y + 0.5, x + lean, y - hgt * 0.84, hgt * 0.024, hgt * 0.012);
      // A narrow, ragged crown of a few stacked tufts.
      for (var b = 0; b < 3; b++) {
        final cy = y - hgt * (0.56 + 0.16 * b);
        final rw = hgt * (0.12 - 0.025 * b) * pick(stream + 4, 0.8, 1.2, i * 4 + b);
        final cx = x + lean * (0.7 + 0.1 * b) + pick(stream + 5, -0.05, 0.05, i * 4 + b) * hgt;
        path.addOval(Rect.fromCenter(center: Offset(cx, cy), width: rw * 2, height: hgt * 0.2));
      }
    }
  }

  /// Dark crowns along the part of a hill's outline that lies in front of
  /// hills already drawn: the wooded fold between two hills. The wood
  /// gathers low in the fold and thins out in clumps up the slope. The
  /// crowns are drawn first, so the hill hides their lower half.
  Path foldTrees(Float32List ys, Float32List behind, double baseY, {required double radius, required int stream}) {
    final path = Path();
    if (tiny) return path;
    final top = highest(ys, -pad, w + pad);
    final dx = (w + 2 * pad) / (n - 1);
    final step = math.max(1, (radius * 0.7 / dx).round());
    var j = 0;
    for (var k = 0; k < n; k += step, j++) {
      final y = ys[k];
      if (y > baseY - radius * 0.6) continue;
      if (behind[k] > y - radius * 0.8) continue;
      final low = (y - top) / math.max(1.0, baseY - top);
      final keep = _step(0.2, 0.6, low) * _step(0.3, 0.5, noise(stream + 2, xs[k] / (radius * 7)));
      if (rnd(stream + 3, j) > keep) continue;
      // Crowns of uneven size at uneven heights, so a fold holds a clump
      // of shade trees rather than a row of beads.
      final r = radius * pick(stream, 0.6, 1.4, j);
      path.addOval(Rect.fromCircle(center: Offset(xs[k] + pick(stream + 1, -0.4, 0.4, j) * radius, y - r * (0.1 + 0.5 * rnd(stream + 4, j))), radius: r));
    }
    return path;
  }

  /// The flank of a hill away from the light: a crescent whose inner edge
  /// is the hill's own outline drawn in towards the summit, so the hill
  /// reads as a rounded form. The sun is always placed on the left before
  /// a picture is mirrored, so the right flank is the shaded one.
  Path shadeFlank(Float32List ys, double baseY) {
    final path = Path();
    var peak = 0;
    for (var k = 1; k < n; k++) {
      if (ys[k] < ys[peak]) peak = k;
    }
    final top = ys[peak];
    if (top >= baseY - 1) return path;
    final px = xs[peak];
    final outer = <double>[px, top];
    final inner = <double>[];
    var low = top;
    var k = peak + 1;
    for (; k < n && ys[k] < baseY; k++) {
      low = math.max(low, ys[k].toDouble());
      final v = (low - top) / (baseY - top);
      outer
        ..add(xs[k])
        ..add(ys[k]);
      inner
        ..add(px + (0.5 - 0.14 * v) * (xs[k] - px))
        ..add(low);
    }
    final end = math.min(k, n - 1);
    outer
      ..add(xs[end])
      ..add(baseY + 1)
      ..add(px + 0.36 * (xs[end] - px))
      ..add(baseY + 1);
    for (var i = inner.length - 2; i >= 0; i -= 2) {
      outer
        ..add(inner[i])
        ..add(inner[i + 1]);
    }
    _poly(path, outer);
    return path;
  }

  /// The darker green of the gaps between rows of bushes.
  Color teaRowColor(Color lit, Color shade, double d) => _alpha(_tone(_mix(lit, shade, 0.8), dl: -0.07), (pal.isNight ? 0.35 : 0.5) * (0.55 + 0.45 * d));

  /// One row of tea hills standing on [baseY], drawn in a shuffled order so
  /// that each overlaps some neighbours, with dark wood in the folds.
  /// Returns the row's crest.
  Float32List teaRow(
    _Still layer,
    List<_Mound> row,
    double d,
    double topY,
    double baseY,
    int stream, {
    required double gap,
    required double tree,
    int oaks = 2,
    bool road = false,
  }) {
    final lit = pal.accent(_teaLit, d, lit: 0.4);
    final shadeC = pal.accent(_teaShade, d, lit: 0.15);
    final wood = pal.accent(_sholaGreen, d, lit: 0.1);
    final rowColor = teaRowColor(lit, shadeC, d);
    final env = level(baseY + 1);
    final order = List<int>.generate(row.length, (i) => i)
      ..sort((a, b) => rnd(stream, a).compareTo(rnd(stream, b)));
    var roadDone = !road;
    for (final i in order) {
      final m = row[i];
      final ys = sample(m.at, topY, baseY);
      final top = highest(ys, -pad, w + pad);
      if (top >= baseY - 0.5) continue;
      layer.add(foldTrees(ys, env, baseY, radius: tree * 0.3, stream: stream + 10 + i * 4), flat(wood));
      layer.add(under(ys), fade(top, baseY, lit, _mix(lit, pal.haze, 0.18)));
      final cx = toPx(m.c);
      layer.add(shadeFlank(ys, baseY), fade(top, baseY, shadeC, _mix(shadeC, pal.haze, 0.16)));
      layer.add(teaRows(ys, baseY, gap: gap), flat(rowColor));
      if (!roadDone && m.height > 0.65 && (cx - w * 0.6).abs() < w * 0.3) {
        layer.add(estateRoad(ys, baseY, m, stream + 30, thick: 1.4 * s), flat(pal.accent(_estateRoad, d, lit: 0.6)));
        roadDone = true;
      }
      final trees = Path();
      silverOaks(trees, ys, baseY, m, height: tree, stream: stream + 40 + i * 8, count: oaks);
      layer.add(trees, flat(_mix(wood, lit, 0.12)));
      for (var k = 0; k < n; k++) {
        if (ys[k] < env[k]) env[k] = ys[k];
      }
    }
    return env;
  }

  void buildGhats() {
    // Far ranges: the blue hills that give the Nilgiris their name.
    final farTop = yf(0.02);
    final farBase = yf(0.44);
    final far = blueRange(800, farTop, farBase, peakAt: 0.72 + pick(801, -0.08, 0.08));
    final backTop = yf(0.2);
    final backBase = yf(0.56);
    final back = blueRange(820, backTop, backBase, peakAt: 0.22 + pick(821, -0.08, 0.08), peakW: 0.18, freq: 3.4);
    placeSun(envelope(<Float32List>[far, back]));

    final farSheet = sheet(0.02);
    ridgeFill(farSheet, far, pal.ridge(0.02), haze: 0.5, reach: farBase - farTop);
    birds();
    // Blue haze lies in the valleys even on a clear day.
    mist(0.08, yf(0.24), yf(0.46), strength: has(ScenicFeature.mist) ? 0.9 : 0.45, stream: 1);

    final backSheet = sheet(0.16);
    final backColor = pal.ridge(0.16);
    ridgeFill(backSheet, back, backColor, haze: 0.45, reach: backBase - backTop);
    final fortX = toPx(0.22);
    if (has(ScenicFeature.fort)) ledge(back, fortX, 30 * fs);
    fort(backSheet, back, fortX, 0.16);

    // Two rows of tea hills, the nearer one larger.
    final midTop = yf(0.3);
    final midBase = yf(0.66);
    final midHills = mounds(840, spacing: 0.2, half: 0.19);
    final fallX = toPx(0.5 + pick(845, -0.06, 0.06));
    waterfall(
      backSheet,
      fallX,
      crest(back, fallX) + 5 * s,
      math.min(backBase, crest(back, fallX) + landH * 0.22),
      0.16,
      rock: _mix(backColor, pal.ridge(0.6), 0.4),
    );
    if (has(ScenicFeature.mist)) mist(0.26, yf(0.36), yf(0.56), strength: 0.8, stream: 2);
    final midSheet = sheet(0.4);
    final mid = teaRow(midSheet, midHills, 0.4, midTop, midBase, 850, gap: 2.9 * s, tree: 8 * s);

    final nearTop = yf(0.46);
    final nearBase = yf(0.9);
    final nearHills = mounds(870, spacing: 0.28, half: 0.26);
    final nearCrest = sample((double x) {
      var v = 0.0;
      for (final m in nearHills) {
        v = math.max(v, m.at(x));
      }
      return v;
    }, nearTop, nearBase);
    // The near hills are drawn from their own mounds, so the lake finds a
    // saddle between them instead of sinking one.
    final foreCrest = knoll(890);
    hollowLake(0.5, mid, nearCrest, foreCrest, from: w * 0.3, to: w * 0.75, width: w * 0.3, sink: false);
    if (has(ScenicFeature.mist)) mist(0.5, yf(0.5), yf(0.7), strength: 0.7, stream: 3);
    final nearSheet = sheet(0.64);
    final near = teaRow(nearSheet, nearHills, 0.64, nearTop, nearBase, 880, gap: 4.2 * s, tree: 14 * s, oaks: 3, road: true);
    final templeX = w * 0.72;
    temple(nearSheet, near, templeX, 0.64);

    // The nearest slope is tea as well, its rows broad and close.
    final foreLit = pal.accent(_teaLit, 0.95, lit: 0.35);
    final foreShade = pal.accent(_teaShade, 0.95, lit: 0.1);
    final fore = foreground(foreCrest, figureAt: 0.3, campAt: 0.6, stupaAt: 0.45, color: foreLit, ground: _mix(foreShade, pal.ridge(1), 0.5));
    if (!small) {
      fore.fills.insert(1, _Fill(teaRows(foreCrest, h * 1.5, gap: 7.5 * s, share: 0.32), flat(teaRowColor(foreLit, foreShade, 1))));
    }
  }
}
