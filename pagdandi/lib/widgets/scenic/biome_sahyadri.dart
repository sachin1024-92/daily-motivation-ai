part of '../scenic.dart';

/// A flat-topped hill of layered basalt: a level top, a near-vertical cliff
/// under the rim, and a concave apron of scree below.
class _Mesa {
  const _Mesa(
    this.c,
    this.half,
    this.height, {
    this.cliff = 0.28,
    this.apronL = 0.14,
    this.apronR = 0.14,
    this.tilt = 0,
  });

  final double c;
  final double half;
  final double height;

  /// Share of the height that falls away as cliff.
  final double cliff;
  final double apronL;
  final double apronR;

  /// Slope of the top, in height per world unit.
  final double tilt;

  /// Horizontal run of the cliff face in world units: all but vertical.
  static const double lip = 0.004;

  double at(double x) {
    final d = (x - c).abs() - half;
    if (d <= 0) return height + tilt * (x - c);
    final rim = height + tilt * (x < c ? -half : half);
    if (d < lip) return rim * (1 - cliff * d / lip);
    final t = (d - lip) / (x < c ? apronL : apronR);
    if (t >= 1) return 0;
    return rim * (1 - cliff) * math.pow(1 - t, 1.7);
  }
}

// Basalt in daylight: weathered brown where the sun reaches, near black in
// the joints.
const Color _basaltLit = Color(0xFF8C644B);
const Color _basaltDark = Color(0xFF5C4034);

extension _Sahyadri on _SceneBuilder {
  /// Crest of a layer of mesas over rolling ground.
  Float32List mesaCrest(int stream, List<_Mesa> mesas, double topY, double baseY, {double floor = 0.1, double tilt = 0}) {
    return sample((double x) {
      var hgt = floor + tilt * (x - 0.5) + 0.12 * (fbm(stream, x * 3.7, octaves: 3) - 0.5);
      for (final m in mesas) {
        final v = m.at(x);
        if (v > hgt) hgt = v;
      }
      // A little roughness everywhere; the plateaus are not ruled lines.
      return hgt + 0.012 * (noise(stream + 1, x * 60, angular: true) - 0.5);
    }, topY, baseY);
  }

  /// Paints the cliff bands of [mesas] on [layer]: a brown slab under each
  /// rim, darker on the side away from the light, with a grass cap left
  /// along the very top and dark joints running down it.
  void cliffBands(
    _Still layer,
    Float32List ys,
    List<_Mesa> mesas,
    double topY,
    double baseY,
    double d,
    int stream, {
    Color lit = _basaltLit,
    Color dark = _basaltDark,
  }) {
    if (tiny) return;
    final litC = pal.accent(lit, d, lit: 0.55);
    final darkC = pal.accent(dark, d, lit: 0.1);
    final cap = math.max(1.0, 1.5 * s);
    final span = baseY - topY;
    for (var i = 0; i < mesas.length; i++) {
      final m = mesas[i];
      final from = indexOf(toPx(m.c - m.half - _Mesa.lip * 2));
      final to = indexOf(toPx(m.c + m.half + _Mesa.lip * 2));
      if (to <= 0 || from >= n - 1 || to - from < 2) continue;
      // The slab runs level across the hill's face at this mesa's height,
      // also where a higher table stands on top of it.
      final upper = Float32List(n);
      final foot = Float32List(n);
      for (var k = from; k <= to; k++) {
        final rim = m.height + m.tilt * (wx[k] - m.c);
        final rimY = baseY - span * rim;
        final footY = baseY - span * rim * (1 - m.cliff);
        upper[k] = math.max(ys[k], rimY) + cap;
        foot[k] = footY + (footY - rimY) * 0.3 * (noise(stream + i, wx[k] * 70, angular: true) - 0.5);
      }
      layer.add(between(upper, foot, from: from, to: to), flat(litC));
      // The side away from the sun.
      if (sunX < toPx(m.c)) {
        final lee = indexOf(toPx(m.c + m.half * 0.5));
        if (lee < to) layer.add(between(upper, foot, from: math.max(from, lee), to: to), flat(_mix(litC, darkC, 0.6)));
      } else {
        final lee = indexOf(toPx(m.c - m.half * 0.5));
        if (lee > from) layer.add(between(upper, foot, from: from, to: math.min(to, lee)), flat(_mix(litC, darkC, 0.6)));
      }
      if (small) continue;
      // Each band is a stack of lava flows: a dark seam marks where one
      // flow lies on the next.
      final seam = Float32List(n);
      final seamFoot = Float32List(n);
      for (var k = from; k <= to; k++) {
        seam[k] = upper[k] + (foot[k] - upper[k]) * 0.55;
        seamFoot[k] = foot[k] - upper[k] > 8 * s ? seam[k] + math.max(0.7, 0.9 * s) : seam[k];
      }
      layer
        ..add(between(seam, seamFoot, from: from, to: to), flat(_alpha(darkC, 0.4)))
        ..add(joints(upper, foot, toPx(m.c - m.half), toPx(m.c + m.half), stream + 20 + i, gap: 1.3), flat(_alpha(darkC, 0.42)));
    }
  }

  /// Gullies down the apron below a mesa's cliff: narrow under the cliff,
  /// opening into shallow valleys as they fall, and fading out.
  void flutes(_Still layer, _Mesa m, double topY, double baseY, Color color, int stream) {
    if (small) return;
    final footY = baseY - (baseY - topY) * m.height * (1 - m.cliff);
    final reach = (baseY - footY) * 0.9;
    final path = Path();
    final left = toPx(m.c - m.half - m.apronL * 0.4);
    final right = toPx(m.c + m.half + m.apronR * 0.4);
    var x = left + pick(stream, 0, 10) * s;
    var i = 0;
    while (x < right) {
      // Distance outside the plateau, as a share of the apron.
      final wxp = toWorld(x);
      final out = (((wxp - m.c).abs() - m.half).clamp(0.0, 1.0) / (wxp < m.c ? m.apronL : m.apronR)).clamp(0.0, 1.0);
      final apexY = footY + (baseY - footY) * (1 - math.pow(1 - out, 1.7).toDouble()) + 1.5 * s;
      final len = reach * pick(stream + 1, 0.4, 0.8, i) * (1 - out * 0.7);
      final lean = (wxp - m.c) / (m.half + 0.08) * len * 0.35;
      final wide = pick(stream + 2, 3, 6, i) * s;
      _poly(path, <double>[
        x - wide * 0.12, apexY, x + wide * 0.12, apexY, //
        x + lean * 0.5 + wide * 0.4, apexY + len * 0.5, x + lean + wide, apexY + len, x + lean - wide, apexY + len, x + lean * 0.5 - wide * 0.4, apexY + len * 0.5,
      ]);
      x += pick(stream + 3, 16, 34, i) * s;
      i++;
    }
    layer.add(path, fade(footY, footY + reach, _alpha(color, 0.24), _alpha(color, 0)));
  }

  void buildSahyadri() {
    // The far edge of the plateau: long tables, hazy.
    const farMesas = <_Mesa>[
      _Mesa(0.13, 0.13, 0.78, cliff: 0.13, apronL: 0.2, apronR: 0.16),
      _Mesa(0.4, 0.03, 0.56, cliff: 0.16, apronL: 0.1, apronR: 0.1),
      _Mesa(0.95, 0.15, 0.9, cliff: 0.13, apronL: 0.18, apronR: 0.2),
      _Mesa(-0.22, 0.1, 0.95, cliff: 0.13, apronL: 0.2, apronR: 0.2),
      _Mesa(1.32, 0.1, 0.7, cliff: 0.13, apronL: 0.2, apronR: 0.2),
    ];
    final farTop = yf(0.22);
    final farBase = yf(0.52);
    final far = mesaCrest(300, farMesas, farTop, farBase, floor: 0.22);

    // The fort hill: the Deccan traps weather into steps, so the hill rises
    // in tiers, each a band of cliff over a grassy bench: a citadel on top,
    // a broad bench under it and a wide base, with a pinnacle standing apart
    // and lower tables beside it. Seeds move and reshape the tiers and
    // decide whether the pinnacle stands, so that a list of routes here does
    // not repeat one picture.
    final hx = 0.62 + pick(310, -0.08, 0.07);
    final tilt = pick(312, -0.16, 0.16);
    final heroMesas = <_Mesa>[
      _Mesa(
        hx + pick(313, -0.07, 0.07),
        pick(311, 0.05, 0.085),
        0.97,
        cliff: pick(324, 0.12, 0.2),
        apronL: pick(325, 0.03, 0.07),
        apronR: pick(326, 0.03, 0.07),
        tilt: tilt,
      ),
      _Mesa(
        hx,
        pick(314, 0.12, 0.18),
        pick(315, 0.68, 0.76),
        cliff: pick(327, 0.1, 0.16),
        apronL: pick(328, 0.04, 0.11),
        apronR: pick(329, 0.04, 0.11),
        tilt: pick(330, -0.1, 0.1),
      ),
      _Mesa(hx + pick(321, -0.05, 0.05), pick(322, 0.2, 0.28), pick(323, 0.44, 0.52), cliff: pick(331, 0.08, 0.13), apronL: 0.15, apronR: 0.17),
      if (rnd(316) < 0.7) _Mesa(hx - pick(317, 0.36, 0.42), 0.007, pick(318, 0.46, 0.58), cliff: 0.42, apronL: 0.05, apronR: 0.05),
      _Mesa(hx + 0.52, 0.05, pick(319, 0.32, 0.42), cliff: 0.16, apronL: 0.12, apronR: 0.2),
      _Mesa(hx - 0.62, 0.08, 0.38, cliff: 0.18, apronL: 0.14, apronR: 0.1),
      _Mesa(hx + 0.8, 0.09, 0.48, cliff: 0.16, apronL: 0.16, apronR: 0.2),
    ];
    final heroTop = yf(0.04);
    final heroBase = yf(0.62);
    final hero = mesaCrest(320, heroMesas, heroTop, heroBase, floor: 0.14);
    placeSun(envelope(<Float32List>[far, hero]));

    final farSheet = sheet(0.05);
    ridgeFill(farSheet, far, pal.ridge(0.05), haze: 0.45, reach: farBase - farTop);
    cliffBands(farSheet, far, farMesas, farTop, farBase, 0.05, 330);
    birds();
    if (has(ScenicFeature.mist)) mist(0.2, yf(0.3), yf(0.5), strength: 0.7, stream: 1);

    final heroSheet = sheet(0.4);
    final heroColor = pal.ridge(0.4);
    final fortX = toPx(heroMesas.first.c);
    final fortLength = heroMesas.first.half * 2 * unit * 0.9;
    fort(heroSheet, hero, fortX, 0.4, length: fortLength);
    ridgeFill(heroSheet, hero, heroColor, haze: 0.3, reach: (heroBase - heroTop) * 0.95);
    flutes(heroSheet, heroMesas[2], heroTop, heroBase, pal.ridge(0.7), 340);
    cliffBands(heroSheet, hero, heroMesas, heroTop, heroBase, 0.4, 360);

    // Rolling middle ground with one small table, high on the left.
    const midMesas = <_Mesa>[_Mesa(0.2, 0.05, 0.86, cliff: 0.14, apronL: 0.12, apronR: 0.1)];
    final midTop = yf(0.48);
    final midBase = yf(0.78);
    final mid = mesaCrest(380, midMesas, midTop, midBase, floor: 0.42, tilt: -0.55);
    // The fall leaves the bench beside the citadel and drops over the
    // tiers below, as the monsoon falls of the Sahyadri do.
    final bench = heroMesas[1];
    final fallX = toPx(bench.c + bench.half * (heroMesas.first.c > bench.c ? -0.7 : 0.7));
    waterfall(heroSheet, fallX, crest(hero, fallX) + 1.5 * s, math.min(crest(mid, fallX) + 2, heroBase), 0.4);
    if (has(ScenicFeature.mist)) mist(0.5, yf(0.44), yf(0.64), stream: 2);

    final midSheet = sheet(0.6);
    ridgeFill(midSheet, mid, pal.ridge(0.6), haze: 0.36, reach: landH * 0.2);
    cliffBands(midSheet, mid, midMesas, midTop, midBase, 0.6, 390);
    // Woods in patches over the rolling ground, darker than the grass.
    final woodTop = highest(mid, 0, w);
    final woodColor = _mix(pal.ridge(0.6), pal.ridge(0.72), 0.75);
    midSheet.add(
      canopy(
        mid,
        radius: 3 * s,
        stream: 400,
        lift: -0.05,
        density: (double px) => _step(0.45, 0.6, noise(401, px / (40 * s))),
        under: landH * 0.07,
      ),
      fade(woodTop, midBase, woodColor, _mix(woodColor, pal.ridge(0.6), 0.6)),
    );

    // Nearer wooded ridge, high on the right.
    final near = sample(
      (double x) => 0.5 + 0.8 * (x - 0.5) + 0.5 * (fbm(420, x * 2.1, octaves: 3) - 0.5),
      yf(0.68),
      yf(0.94),
    );
    final foreCrest = knoll(460);
    final tarnW = w * 0.34;
    final tarnX = hollowLake(0.62, mid, near, foreCrest, from: w * 0.3, to: w * 0.7, width: tarnW);
    final templeX = toPx(0.76);
    if (has(ScenicFeature.temple)) ledge(near, templeX, 16 * fs);
    final nearSheet = sheet(0.82);
    final nearPaint = fade(highest(near, 0, w), yf(1), pal.ridge(0.82), _mix(pal.ridge(0.82), pal.haze, 0.1));
    final keep = has(ScenicFeature.temple) || tarnX != null
        ? clearings(<(double, double)>[
            if (has(ScenicFeature.temple)) (templeX, 22 * fs),
            if (tarnX != null) (tarnX, tarnW * 0.45),
          ])
        : null;
    nearSheet
      ..add(canopy(near, radius: 5.5 * s, stream: 430, lift: 0.5, density: keep), flat(_mix(pal.ridge(0.82), pal.haze, 0.22)))
      ..add(under(near), nearPaint)
      ..add(canopy(near, radius: 4.2 * s, stream: 440, density: keep), nearPaint);
    temple(nearSheet, near, templeX, 0.82);

    final fore = foreground(foreCrest, figureAt: 0.3, campAt: 0.6, stupaAt: 0.45);
    flowers(fore, sites.nearCrest!, 470);
  }
}
