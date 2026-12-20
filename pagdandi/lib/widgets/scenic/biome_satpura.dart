part of '../scenic.dart';

/// Height of a soft dome centred on [c], [half] wide and [height] tall.
double _dome(double x, double c, double half, double height) {
  final t = (x - c) / half;
  if (t.abs() >= 1) return 0;
  return height * math.pow(1 - t * t, 1.4);
}

// Pachmarhi sandstone in daylight.
const Color _sandstoneLit = Color(0xFFCB6C40);
const Color _sandstoneDark = Color(0xFF964730);

extension _Satpura on _SceneBuilder {
  /// Crest of a layer of rounded hills given as (centre, half width, height).
  Float32List domeCrest(
    int stream,
    List<(double, double, double)> domes,
    double topY,
    double baseY, {
    double floor = 0.2,
    double tilt = 0,
    double rough = 0.1,
  }) {
    return sample((double x) {
      var hgt = floor + tilt * (x - 0.5);
      for (final (c, half, height) in domes) {
        final v = _dome(x, c, half, height);
        if (v > hgt) hgt = v;
      }
      return hgt + rough * (fbm(stream, x * 4.2, octaves: 3) - 0.5);
    }, topY, baseY);
  }

  /// A broken band of sandstone cliff. [upper] and [lower] bound the rock;
  /// the band is drawn where [lower] lies below [upper], then streaked with
  /// shadowed joints.
  void sandstone(_Still layer, Float32List upper, Float32List lower, double d, int stream, {int from = 0, int? to}) {
    if (tiny) return;
    final end = to ?? n - 1;
    final lit = pal.accent(_sandstoneLit, d, lit: 0.7);
    final dark = pal.accent(_sandstoneDark, d, lit: 0.15);
    layer.add(between(upper, lower, from: from, to: end), flat(lit));
    if (small) return;
    // A paler bed along the top, as the strata show.
    final bed = Float32List(n);
    for (var k = 0; k < n; k++) {
      bed[k] = upper[k] + (lower[k] - upper[k]) * 0.3;
    }
    layer.add(between(upper, bed, from: from, to: end), flat(_mix(lit, pal.accent(const Color(0xFFE9B184), d, lit: 0.8), 0.6)));
    final joints = Path();
    var x = xs[from] + pick(stream, 1, 5) * s;
    var j = 0;
    while (x < xs[end]) {
      final a = indexOf(x);
      final b = indexOf(x + pick(stream + 1, 1.0, 2.6, j) * s);
      if (b > a) joints.addPath(between(upper, lower, from: a, to: b), Offset.zero);
      x += pick(stream + 2, 4, 11, j) * s;
      j++;
    }
    layer.add(joints, flat(_alpha(dark, 0.62)));
  }

  /// A tall straight sal tree: a bare trunk and a small crown high up.
  void salTree(Path path, double x, double y, double height, double v) {
    _limb(path, x, y + 1, x + height * 0.02 * (v - 0.5), y - height * 0.8, height * 0.022, height * 0.014);
    final cy = y - height * 0.82;
    path
      ..addOval(Rect.fromCenter(center: Offset(x, cy), width: height * 0.34, height: height * 0.4))
      ..addOval(Rect.fromCenter(center: Offset(x - height * 0.13, cy + height * 0.1), width: height * 0.24, height: height * 0.24))
      ..addOval(Rect.fromCenter(center: Offset(x + height * 0.14, cy + height * 0.08), width: height * 0.22, height: height * 0.26));
  }

  void buildSatpura() {
    // Two far lines of old, worn-down hills.
    final farTop = yf(0.26);
    final farBase = yf(0.54);
    final far = domeCrest(600, <(double, double, double)>[
      (0.12, 0.3, 0.74),
      (0.5, 0.2, 0.5),
      (0.86, 0.34, 0.9),
      (-0.3, 0.3, 0.8),
      (1.35, 0.3, 0.7),
    ], farTop, farBase, floor: 0.3, rough: 0.07);

    // The big hill: a broad summit right of centre with a cliff in its flank.
    final hx = 0.64 + pick(610, -0.04, 0.04);
    final midTop = yf(0.1);
    final midBase = yf(0.62);
    final mid = domeCrest(620, <(double, double, double)>[
      (hx, 0.33, 0.96),
      (hx - 0.4, 0.2, 0.52),
      (hx + 0.42, 0.24, 0.6),
      (hx - 0.82, 0.28, 0.7),
    ], midTop, midBase, floor: 0.2, rough: 0.08);
    placeSun(envelope(<Float32List>[far, mid]));

    final farSheet = sheet(0.03);
    ridgeFill(farSheet, far, pal.ridge(0.03), haze: 0.5, reach: farBase - farTop);
    birds();
    if (has(ScenicFeature.mist)) mist(0.15, yf(0.3), yf(0.5), strength: 0.7, stream: 1);

    final midSheet = sheet(0.3);
    final midPaint = fade(midTop, midBase, pal.ridge(0.3), _mix(pal.ridge(0.3), pal.haze, 0.5));
    midSheet
      ..add(under(mid), midPaint)
      ..add(canopy(mid, radius: 2.3 * s, stream: 630), midPaint);
    // The cliff: a level slab across the hill's upper flank, broken by woods.
    final slabTop = midBase - (midBase - midTop) * 0.74;
    final slabDeep = (midBase - midTop) * 0.13;
    final upper = Float32List(n);
    final lower = Float32List(n);
    for (var k = 0; k < n; k++) {
      final x = wx[k];
      final thick = (1.7 * noise(640, x * 11) - 0.3).clamp(0.0, 1.0);
      upper[k] = math.max(mid[k] + 3.2 * s, slabTop + slabDeep * 0.2 * (noise(641, x * 23) - 0.5));
      lower[k] = slabTop + slabDeep * thick * (0.75 + 0.5 * noise(642, x * 60, angular: true));
    }
    sandstone(midSheet, upper, lower, 0.3, 650);

    // The plateau's edge: a wooded rim over a long red scarp, cut by a gorge.
    final gorge = 0.6 + pick(660, -0.05, 0.05);
    final scarpTop = yf(0.4);
    final scarpBase = yf(0.76);
    final scarp = sample((double x) {
      final rise = _step(0.02, 0.4, x);
      var hgt = _lerp(0.3, 0.82, rise) + 0.12 * (fbm(661, x * 3.3, octaves: 3) - 0.5);
      final t = ((x - gorge) / 0.075).abs();
      if (t < 1) hgt -= 0.5 * math.pow(1 - t, 1.25);
      return hgt;
    }, scarpTop, scarpBase);
    final fallX = toPx(gorge + 0.085);
    if (has(ScenicFeature.mist)) mist(0.4, yf(0.4), yf(0.6), stream: 2);

    final scarpSheet = sheet(0.54);
    final scarpColor = pal.ridge(0.54);
    final scarpPaint = fade(scarpTop, scarpBase, scarpColor, _mix(scarpColor, pal.haze, 0.3));
    final fortX = toPx(gorge - 0.24);
    if (has(ScenicFeature.fort)) ledge(scarp, fortX, 36 * fs);
    final rimKeep = has(ScenicFeature.fort) ? clearings(<(double, double)>[(fortX, 46 * fs)]) : null;
    fort(scarpSheet, scarp, fortX, 0.54);
    scarpSheet
      ..add(under(scarp), scarpPaint)
      ..add(canopy(scarp, radius: 3.4 * s, stream: 670, density: rimKeep), scarpPaint);
    final rimUpper = Float32List(n);
    final rimLower = Float32List(n);
    final deep = (scarpBase - scarpTop) * 0.2;
    for (var k = 0; k < n; k++) {
      final x = wx[k];
      // The scarp fades out where the plateau sinks to the left.
      final present = _step(0.16, 0.36, x) * (0.55 + 0.6 * noise(680, x * 7));
      rimUpper[k] = scarp[k] + 4.2 * s;
      rimLower[k] = rimUpper[k] + deep * present.clamp(0.0, 1.0) * (0.8 + 0.4 * noise(681, x * 55, angular: true));
    }
    sandstone(scarpSheet, rimUpper, rimLower, 0.54, 690);

    // Sal forest, high on the left.
    final near = sample(
      (double x) => 0.5 - 0.7 * (x - 0.5) + 0.5 * (fbm(700, x * 2.2, octaves: 3) - 0.5),
      yf(0.66),
      yf(0.92),
    );
    waterfall(scarpSheet, fallX, crest(scarp, fallX) + 4 * s, math.min(crest(near, fallX) + 2, scarpBase), 0.54);
    final tarnX = widestGap(scarp, near, w * 0.4, w * 0.85);
    tarn(0.62, tarnX, crest(near, tarnX) - 5 * s, w * 0.34);
    if (has(ScenicFeature.mist)) mist(0.7, yf(0.62), yf(0.8), strength: 0.8, stream: 3);

    final templeX = toPx(0.3);
    if (has(ScenicFeature.temple)) ledge(near, templeX, 16 * fs);
    final keep = has(ScenicFeature.temple) ? clearings(<(double, double)>[(templeX, 22 * fs)]) : null;
    final nearSheet = sheet(0.8);
    final nearColor = pal.ridge(0.8);
    final nearPaint = fade(highest(near, 0, w), yf(1), nearColor, _mix(nearColor, pal.haze, 0.08));
    final tall = Path();
    if (!small) {
      for (var i = 0; i < 7; i++) {
        final x = w * (0.04 + 0.92 * (i + rnd(710, i)) / 7);
        if (keep != null && keep(x) < 0.5) continue;
        salTree(tall, x, crest(near, x), pick(711, 17, 27, i) * s, rnd(712, i));
      }
    }
    nearSheet
      ..add(canopy(near, radius: 5.4 * s, stream: 720, lift: 0.5, density: keep), flat(_mix(nearColor, pal.haze, 0.24)))
      ..add(tall, flat(_mix(nearColor, pal.ridge(1), 0.5)))
      ..add(under(near), nearPaint)
      ..add(canopy(near, radius: 4.2 * s, stream: 730, density: keep), nearPaint);
    temple(nearSheet, near, templeX, 0.8);

    foreground(knoll(740), figureAt: 0.3, campAt: 0.6, stupaAt: 0.45);
  }
}
