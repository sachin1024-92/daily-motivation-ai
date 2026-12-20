part of '../scenic.dart';

/// Height of a soft dome centred on [c], [half] wide and [height] tall.
double _dome(double x, double c, double half, double height) {
  final t = (x - c) / half;
  if (t.abs() >= 1) return 0;
  return height * math.pow(1 - t * t, 1.4);
}

// Pachmarhi sandstone in daylight.
const Color _sandstoneLit = Color(0xFFD0703F);
const Color _sandstoneDark = Color(0xFF8E4330);
const Color _sandstonePale = Color(0xFFE9B184);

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

  /// Height of a sandstone table centred on world x [c], [half] wide, whose
  /// top runs from [left] to [right]: a rounded rim, then a sheer drop to
  /// nothing.
  double table(double x, double c, double half, double left, double right, int stream) {
    const rim = 0.012;
    final inside = half - (x - c).abs();
    if (inside <= -rim) return 0;
    final u = ((x - c) / half).clamp(-1.0, 1.0);
    final top = _lerp(left, right, (u + 1) / 2) + 0.025 * (fbm(stream, x * 11, octaves: 2) - 0.5);
    return top * math.pow(_clamp01((inside + rim) / (rim * 1.4)), 0.35).toDouble();
  }

  /// A band of sandstone cliff between [upper] and [lower]: a paler bed along
  /// its top, a darker bedding line across its face and vertical joints. Columns [shadeFrom] to [shadeTo] face away from the
  /// light.
  void sandstone(
    _Still layer,
    Float32List upper,
    Float32List lower,
    double d,
    int stream, {
    int from = 0,
    int? to,
    int? shadeFrom,
    int? shadeTo,
    double shade = 0.7,
  }) {
    if (tiny) return;
    final end = to ?? n - 1;
    final lit = pal.accent(_sandstoneLit, d, lit: 0.75);
    final dark = pal.accent(_sandstoneDark, d, lit: 0.12);
    final top = highest(upper, xs[from], xs[end]);
    final foot = lowest(lower, xs[from], xs[end]);
    // The face darkens a little towards its foot, where the forest shades it.
    layer.add(between(upper, lower, from: from, to: end), fade(top, math.max(foot, top + 1), lit, _mix(lit, dark, 0.3)));
    if (shadeFrom != null) {
      layer.add(between(upper, lower, from: math.max(from, shadeFrom), to: math.min(end, shadeTo ?? end)), flat(_mix(lit, dark, shade)));
    }
    if (small) return;
    final bed = Float32List(n);
    final seam = Float32List(n);
    final seamFoot = Float32List(n);
    for (var k = 0; k < n; k++) {
      final face = lower[k] - upper[k];
      bed[k] = upper[k] + math.min(face * 0.3, 3.2 * s);
      // One bedding seam where the face is tall enough to carry it.
      seam[k] = upper[k] + face * (0.52 + 0.06 * (noise(stream + 5, wx[k] * 9) - 0.5));
      seamFoot[k] = face > 9 * s ? seam[k] + math.max(0.7, 0.8 * s) : seam[k];
    }
    layer
      ..add(between(upper, bed, from: from, to: end), flat(_alpha(pal.accent(_sandstonePale, d, lit: 0.85), 0.55)))
      ..add(between(seam, seamFoot, from: from, to: end), flat(_alpha(dark, 0.35)));
    layer.add(joints(bed, lower, xs[from], xs[end], stream), flat(_alpha(dark, 0.45)));
  }

  /// A sal tree: a long straight bole under a tall crown of clustered
  /// lobes, fullest near the top.
  void salTree(Path path, double x, double y, double height, double v) {
    final lean = height * 0.05 * (v - 0.5);
    _limb(path, x, y + 1, x + lean, y - height * 0.72, height * 0.03, height * 0.016);
    final cx = x + lean;
    final top = y - height;
    final cw = height * (0.36 + 0.08 * v);
    // (across, down from the top, half width, half height), in crown widths
    // and tree heights.
    const lobes = <(double, double, double, double)>[
      (0.0, 0.17, 0.44, 0.16),
      (-0.34, 0.33, 0.36, 0.13),
      (0.32, 0.3, 0.38, 0.14),
      (-0.12, 0.48, 0.42, 0.12),
      (0.24, 0.51, 0.34, 0.11),
    ];
    for (final (ox, oy, rx, ry) in lobes) {
      path.addOval(
        Rect.fromCenter(
          center: Offset(cx + ox * cw * (0.8 + 0.4 * v), top + oy * height),
          width: 2 * rx * cw,
          height: 2 * ry * height,
        ),
      );
    }
  }

  void buildSatpura() {
    // Two far lines of old, worn-down hills.
    final farTop = yf(0.24);
    final farBase = yf(0.54);
    // Each hill carries a lower shoulder on one side, so that none is a
    // plain half circle; seeds move them about.
    const farDomes = <(double, double, double)>[
      (0.12, 0.3, 0.74),
      (0.31, 0.14, 0.5),
      (0.5, 0.2, 0.5),
      (0.86, 0.34, 0.9),
      (0.64, 0.13, 0.58),
      (-0.3, 0.3, 0.8),
      (1.35, 0.3, 0.7),
    ];
    final far = domeCrest(600, <(double, double, double)>[
      for (var i = 0; i < farDomes.length; i++)
        (farDomes[i].$1 + pick(601, -0.05, 0.05, i), farDomes[i].$2 * pick(602, 0.85, 1.15, i), farDomes[i].$3 * pick(603, 0.85, 1, i)),
    ], farTop, farBase, floor: 0.3, rough: 0.09);

    // The massif: a long sandstone plateau, one end higher than the other,
    // ringed by sheer cliffs over wooded slopes. A lower step of the same
    // rock carries on beyond its low end, as the plateaus of Pachmarhi fall
    // away in tiers.
    final hx = 0.5 + pick(610, -0.17, 0.17);
    final half = pick(611, 0.16, 0.22);
    final rising = rnd(612) < 0.5 ? 1.0 : -1.0;
    final stepC = hx - rising * (half + 0.075);
    const stepHalf = 0.06;
    final midTop = yf(0.1);
    final midBase = yf(0.6);
    final hiLeft = rising < 0 ? 1.0 : 0.86;
    final hiRight = rising < 0 ? 0.86 : 1.0;
    double apron(double x) {
      final dd = math.min((x - hx).abs() - half, (x - stepC).abs() - stepHalf);
      return 0.56 * math.pow(1 - _smooth(_clamp01(dd / 0.3)), 1.3).toDouble();
    }

    final massif = sample((double x) {
      final top = math.max(table(x, hx, half, hiLeft, hiRight, 613), table(x, stepC, stepHalf, 0.69, 0.71, 614));
      final hills = math.max(_dome(x, hx - 0.56, 0.26, 0.4), _dome(x, hx + 0.56, 0.26, 0.46));
      return math.max(top, math.max(apron(x), hills)) + 0.03 * (fbm(615, x * 4, octaves: 3) - 0.5);
    }, midTop, midBase);
    placeSun(envelope(<Float32List>[far, massif]));

    final farSheet = sheet(0.03);
    ridgeFill(farSheet, far, pal.ridge(0.03), haze: 0.5, reach: farBase - farTop);
    birds();
    if (has(ScenicFeature.mist)) mist(0.15, yf(0.3), yf(0.5), strength: 0.7, stream: 1);

    final midSheet = sheet(0.3);
    final midColor = pal.ridge(0.3);
    final midPaint = fade(midTop, midBase, midColor, _mix(midColor, pal.haze, 0.5));
    final templeX = toPx(hx + rising * half * 0.45);
    if (has(ScenicFeature.temple)) ledge(massif, templeX, 10 * fs);
    midSheet
      ..add(under(massif), midPaint)
      ..add(canopy(massif, radius: 1.8 * s, stream: 630, lift: 0.05, squash: 1.4, density: clearings(<(double, double)>[if (has(ScenicFeature.temple)) (templeX, 14 * fs)])), midPaint);
    // The cliffs: from just under the wooded rim down to where the slopes
    // begin; taller under the high end, never below the slopes.
    final cliffTop = Float32List(n);
    final cliffFoot = Float32List(n);
    final relief = midBase - midTop;
    for (var k = 0; k < n; k++) {
      final x = wx[k];
      cliffTop[k] = massif[k] + 2.6 * s;
      final slope = midBase - relief * apron(x);
      final onMain = (x - hx).abs() < half + 0.012;
      final onStep = (x - stepC).abs() < stepHalf + 0.012;
      final rise = (_lerp(hiLeft, hiRight, _clamp01((x - hx + half) / (2 * half))) - 0.86) / 0.14;
      final depth = onMain
          ? relief * (0.15 + 0.07 * rise + 0.05 * (noise(640, x * 23) - 0.5))
          : onStep
          ? relief * 0.1
          : 0.0;
      cliffFoot[k] = math.max(cliffTop[k], math.min(cliffTop[k] + depth, slope));
    }
    // The end of the plateau turned away from the sun stands in shade.
    final shadeRight = sunX < toPx(hx);
    final end = shadeRight ? hx + half : hx - half;
    sandstone(
      midSheet,
      cliffTop,
      cliffFoot,
      0.3,
      650,
      shadeFrom: indexOf(toPx(end - (shadeRight ? 0.04 : 0.014))),
      shadeTo: indexOf(toPx(end + (shadeRight ? 0.014 : 0.04))),
    );
    if (!small) {
      // Gullies run down the wooded slopes from the foot of the cliffs.
      final gullies = Path();
      final spots = <double>[
        for (var i = 0; i < 4; i++) hx - half + 2 * half * (i + 0.2 + 0.6 * rnd(656, i)) / 4,
        stepC + pick(656, -0.5, 0.5, 9) * stepHalf,
      ];
      for (var i = 0; i < spots.length; i++) {
        final x = toPx(spots[i]);
        final top = crest(cliffFoot, x) - 0.5;
        final len = (midBase - top) * pick(657, 0.3, 0.5, i);
        final wide = pick(658, 7, 11, i) * s;
        final drift = pick(659, -0.15, 0.15, i) * len;
        // A groove that opens into a valley as it falls: it starts under
        // the trees at the cliff foot and fades out downhill, so it never
        // hangs from the cliff like an icicle.
        final groove = Path()
          ..moveTo(x, top)
          ..quadraticBezierTo(x + drift * 0.4 + wide * 0.5, top + len * 0.55, x + drift + wide * 1.2, top + len)
          ..quadraticBezierTo(x + drift, top + len * 0.9, x + drift - wide * 1.2, top + len)
          ..quadraticBezierTo(x + drift * 0.4 - wide * 0.5, top + len * 0.55, x, top)
          ..close();
        gullies.addPath(groove, Offset.zero);
      }
      final gully = _mix(midColor, pal.ink, 0.3);
      final grooveTop = highest(cliffFoot, 0, w);
      midSheet.add(
        gullies,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, grooveTop),
            Offset(0, midBase),
            <Color>[_alpha(gully, 0), _alpha(gully, 0.13), _alpha(gully, 0)],
            const <double>[0, 0.3, 0.75],
          ),
      );
      // Trees climb the talus to the foot of the cliffs.
      midSheet.add(
        canopy(
          cliffFoot,
          radius: 1.5 * s,
          stream: 655,
          lift: -0.15,
          squash: 1.3,
          density: (double px) => crest(cliffFoot, px) - crest(cliffTop, px) > 2 * s ? 1 : 0,
        ),
        midPaint,
      );
    }
    temple(midSheet, massif, templeX, 0.3, scale: 0.9);

    // The plateau's edge: a wooded rim over a band of red cliff, cut by a
    // narrow gorge with sheer walls. Its head wall, in shadow, is where a
    // waterfall comes down.
    final gorge = 0.5 + pick(660, -0.07, 0.07);
    const gw = 0.05;
    final scarpTop = yf(0.4);
    final scarpBase = yf(0.78);
    final scarp = sample((double x) {
      final rise = _step(0.0, 0.32, x);
      var hgt = _lerp(0.4, 0.84, rise) + 0.07 * (fbm(661, x * 3.3, octaves: 3) - 0.5);
      final t = ((x - gorge) / gw).abs();
      if (t < 1) hgt -= 0.44 * (1 - _step(0.5, 1.0, t)) + 0.05 * (1 - _clamp01(t / 0.5));
      return hgt;
    }, scarpTop, scarpBase);
    if (has(ScenicFeature.mist)) mist(0.4, yf(0.4), yf(0.6), stream: 2);

    final scarpSheet = sheet(0.54);
    final scarpColor = pal.ridge(0.54);
    final scarpPaint = fade(scarpTop, scarpBase, scarpColor, _mix(scarpColor, pal.haze, 0.3));
    final fortX = toPx(gorge - 0.26);
    if (has(ScenicFeature.fort)) ledge(scarp, fortX, 36 * fs);
    final rimKeep = clearings(<(double, double)>[if (has(ScenicFeature.fort)) (fortX, 46 * fs)]);
    fort(scarpSheet, scarp, fortX, 0.54);
    scarpSheet
      ..add(under(scarp), scarpPaint)
      ..add(canopy(scarp, radius: 2.6 * s, stream: 670, lift: 0.1, squash: 1.3, density: rimKeep), scarpPaint);
    final rimUpper = Float32List(n);
    final rimLower = Float32List(n);
    final deep = (scarpBase - scarpTop) * 0.22;
    for (var k = 0; k < n; k++) {
      final x = wx[k];
      // The cliff fades out where the plateau sinks to the left; in the
      // gorge it runs down the walls and the head wall to the forest.
      final present = _clamp01(_step(0.1, 0.3, x) * (0.6 + 0.6 * noise(680, x * 7)));
      final wall = 1 - _step(0.85, 1.25, ((x - gorge) / gw).abs());
      rimUpper[k] = scarp[k] + 3.6 * s;
      final band = rimUpper[k] + deep * present * (0.8 + 0.4 * noise(681, x * 31));
      rimLower[k] = _lerp(band, scarpBase + 2, wall);
    }
    sandstone(
      scarpSheet,
      rimUpper,
      rimLower,
      0.54,
      690,
      shadeFrom: indexOf(toPx(gorge - gw * 0.62)),
      shadeTo: indexOf(toPx(gorge + gw * 0.5)),
      shade: 0.85,
    );

    // Sal forest, high on the left.
    final near = sample(
      (double x) => 0.5 - 0.7 * (x - 0.5) + 0.5 * (fbm(700, x * 2.2, octaves: 3) - 0.5),
      yf(0.66),
      yf(0.92),
    );
    final fallX = toPx(gorge + gw * 0.12);
    waterfall(scarpSheet, fallX, crest(scarp, fallX) + 3.6 * s, math.min(crest(near, fallX) + 2, scarpBase), 0.54);
    final foreCrest = knoll(740);
    final tarnW = w * 0.3;
    final tarnX = hollowLake(0.62, scarp, near, foreCrest, from: w * 0.5, to: w * 0.9, width: tarnW);
    if (has(ScenicFeature.mist)) mist(0.7, yf(0.62), yf(0.8), strength: 0.8, stream: 3);

    final nearSheet = sheet(0.8);
    final nearColor = pal.ridge(0.8);
    final nearPaint = fade(highest(near, 0, w), yf(1), nearColor, _mix(nearColor, pal.haze, 0.08));
    final trees = Path();
    if (!small) {
      // Tall sal trees rise out of the canopy in twos and threes.
      for (var g = 0; g < 4; g++) {
        final gx = w * (0.06 + 0.88 * (g + rnd(710, g)) / 4);
        final count = 1 + (rnd(713, g) * 2.6).floor();
        for (var i = 0; i < count; i++) {
          final x = gx + (i - (count - 1) / 2) * 8 * s + pick(714, -2, 2, g * 4 + i) * s;
          if (tarnX != null && (x - tarnX).abs() < tarnW * 0.5) continue;
          salTree(trees, x, crest(near, x) + 3 * s, pick(711, 24, 36, g * 4 + i) * s, rnd(712, g * 4 + i));
        }
      }
    }
    nearSheet
      ..add(trees, flat(_mix(nearColor, pal.haze, 0.18)))
      ..add(under(near), nearPaint)
      ..add(
        canopy(
          near,
          radius: 4 * s,
          stream: 730,
          lift: 0.15,
          squash: 1.35,
          density: tarnX == null ? null : clearings(<(double, double)>[(tarnX, tarnW * 0.45)]),
        ),
        nearPaint,
      );

    foreground(foreCrest, figureAt: 0.3, campAt: 0.6, stupaAt: 0.45);
  }
}
