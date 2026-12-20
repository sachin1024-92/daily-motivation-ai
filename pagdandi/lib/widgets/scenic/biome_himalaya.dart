part of '../scenic.dart';

/// One sharp summit: a power-law flank on each side of a centre.
class _Peak {
  const _Peak(this.c, this.height, this.wl, this.wr, this.p);

  final double c;
  final double height;
  final double wl;
  final double wr;

  /// Above 1 the flanks are concave and the summit sharp.
  final double p;

  double at(double x) {
    final d = x < c ? (c - x) / wl : (x - c) / wr;
    if (d >= 1) return 0;
    return height * math.pow(1 - d, p);
  }
}

extension _Alpine on _SceneBuilder {
  /// Main summits at the given (world x, height) slots, each with one or two
  /// shoulders so that no peak is a plain triangle.
  List<_Peak> alpinePeaks(int stream, List<(double, double)> slots, {double width = 0.2}) {
    final peaks = <_Peak>[];
    for (var i = 0; i < slots.length; i++) {
      final (c0, h0) = slots[i];
      final c = c0 + pick(stream, -0.035, 0.035, i);
      final hgt = h0 * pick(stream + 1, 0.86, 1.0, i);
      final lean = pick(stream + 2, 0.62, 0.95, i);
      final leftWide = rnd(stream + 3, i) < 0.5;
      final base = width * math.pow(hgt, 0.75) * pick(stream + 4, 0.9, 1.2, i);
      peaks.add(
        _Peak(
          c,
          hgt,
          leftWide ? base : base * lean,
          leftWide ? base * lean : base,
          pick(stream + 5, 1.2, 1.7, i),
        ),
      );
      final shoulders = 1 + (rnd(stream + 6, i) < 0.6 ? 1 : 0);
      for (var j = 0; j < shoulders; j++) {
        final side = (j == 0) == leftWide ? -1.0 : 1.0;
        final off = base * pick(stream + 7, 0.3, 0.58, i * 4 + j);
        peaks.add(
          _Peak(
            c + side * off,
            hgt * pick(stream + 8, 0.52, 0.8, i * 4 + j),
            base * 0.46,
            base * 0.46,
            pick(stream + 9, 1.1, 1.5, i * 4 + j),
          ),
        );
      }
    }
    return peaks;
  }

  /// Height function of a jagged range built from [peaks].
  double Function(double) alpine(
    int stream,
    List<_Peak> peaks, {
    double jag = 0.1,
    double floor = 0.12,
    double rough = 26,
  }) {
    final octaves = s > 1.5 ? 4 : 3;
    final norm = 1 + jag * 0.9;
    return (double x) {
      var hgt = 0.0;
      for (final p in peaks) {
        final v = p.at(x);
        if (v > hgt) hgt = v;
      }
      final j = fbm(stream + 20, x * rough, octaves: octaves, angular: true) - 0.5;
      // Between the summits the range sags into rolling saddles; a hard
      // floor would rule them flat.
      // The saddles rise and fall between the summits, so that a range never
      // stands on a level plateau.
      final base = floor + 0.13 * noise(stream + 21, x * 3.4) + 0.2 * (fbm(stream + 22, x * 1.7, octaves: 2) - 0.5) + 0.05 * j;
      final v = hgt + jag * 2 * j * (0.3 + hgt);
      // A soft maximum rounds the foot of each peak into the saddle.
      const k = 0.04;
      final d = v - base;
      return (v + base + math.sqrt(d * d + k * k) - k) / 2 / norm;
    };
  }

  /// Column indices of the summits of a crest: points that are the highest
  /// within [window] pixels and from which the ground falls by [drop] on
  /// both sides.
  List<int> summits(Float32List ys, {required double window, required double drop}) {
    final dx = (w + 2 * pad) / (n - 1);
    final span = math.max(2, (window / dx).round());
    final out = <int>[];
    for (var i = 1; i < n - 1; i++) {
      final y = ys[i];
      var isTop = true;
      var left = y;
      var right = y;
      for (var k = 1; k <= span && isTop; k++) {
        final a = i - k;
        final b = i + k;
        if (a >= 0) {
          if (ys[a] < y) isTop = false;
          if (ys[a] > left) left = ys[a];
        }
        if (b < n) {
          if (ys[b] <= y) isTop = false;
          if (ys[b] > right) right = ys[b];
        }
      }
      if (isTop && left - y >= drop && right - y >= drop) out.add(i);
    }
    return out;
  }

  /// Lower edge of the shaded flank beside every summit, as a crest: a
  /// lightning-bolt spine running from each summit away from the light. Where
  /// there is no shade it coincides with [ys].
  Float32List shadeEdge(Float32List ys, List<int> tops, int stream, {required double size}) {
    final edge = Float32List.fromList(ys);
    for (var t = 0; t < tops.length; t++) {
      final from = tops[t];
      final until = t + 1 < tops.length ? tops[t + 1] : n - 1;
      var col = from;
      for (var k = from; k <= until; k++) {
        if (ys[k] > ys[col]) col = k;
      }
      // The spine: alternating steep and shallow strokes, always to the right.
      final px = <double>[xs[from]];
      final py = <double>[ys[from]];
      var steep = true;
      var i = 0;
      while (py.last < h + 4 && px.length < 40) {
        final u = size * pick(stream, 0.7, 1.4, t * 64 + i);
        if (steep) {
          px.add(px.last + u * 0.5);
          py.add(py.last + u * 2.3);
        } else {
          px.add(px.last + u * 1.05);
          py.add(py.last + u * 0.7);
        }
        steep = !steep;
        i++;
      }
      // The next summit's sunlit flank cuts the shade off below the col.
      final colX = xs[col];
      final colY = ys[col];
      var seg = 0;
      for (var k = from; k <= col; k++) {
        final x = xs[k];
        while (seg < px.length - 2 && px[seg + 1] < x) {
          seg++;
        }
        final x0 = px[seg];
        final x1 = px[seg + 1];
        final f = x1 == x0 ? 0.0 : ((x - x0) / (x1 - x0)).clamp(0.0, 4.0);
        final spine = py[seg] + (py[seg + 1] - py[seg]) * f;
        final cut = colY + (colX - x) * 1.5;
        edge[k] = math.max(ys[k], math.min(spine, cut));
      }
    }
    return edge;
  }
}

extension _Himalaya on _SceneBuilder {
  void buildHimalaya() {
    // Two snow ranges and a bare rock ridge, each nearer, lower and darker.
    final giants = sample(
      alpine(
        100,
        alpinePeaks(100, const <(double, double)>[
          (0.62, 1.0),
          (0.25, 0.74),
          (0.99, 0.7),
          (-0.12, 0.66),
          (1.34, 0.7),
        ], width: 0.27),
        jag: 0.06,
        rough: 21,
      ),
      yf(0),
      yf(0.54),
    );
    final main = sample(
      alpine(
        140,
        alpinePeaks(140, const <(double, double)>[
          (0.4, 0.9),
          (0.85, 1.0),
          (0.07, 0.8),
          (1.22, 0.86),
          (-0.26, 0.8),
        ], width: 0.21),
        jag: 0.08,
      ),
      yf(0.21),
      yf(0.6),
    );
    final rocks = sample(
      alpine(
        180,
        alpinePeaks(180, const <(double, double)>[
          (0.02, 0.86),
          (0.22, 0.6),
          (0.5, 1.0),
          (0.7, 0.66),
          (0.95, 0.9),
          (-0.2, 0.8),
          (1.2, 0.8),
        ], width: 0.16),
        jag: 0.1,
        floor: 0.3,
      ),
      yf(0.41),
      yf(0.68),
    );
    placeSun(envelope(<Float32List>[giants, main, rocks]));

    _snowRange(giants, 0.0, 110, snowLine: yf(0.33), base: yf(0.54));
    _snowRange(main, 0.13, 150, snowLine: yf(0.4), base: yf(0.6));
    birds();
    final rockSheet = _snowRange(rocks, 0.32, 190, snowLine: yf(0.42), base: yf(0.7));

    // Two forested ridges crossing from opposite sides.
    final far = sample(
      (double x) => 0.5 - 0.7 * (x - 0.5) + 0.5 * (fbm(240, x * 2.3, octaves: 3) - 0.5),
      yf(0.55),
      yf(0.76),
    );
    final fallX = widestGap(rocks, far, w * 0.36, w * 0.82);
    waterfall(rockSheet, fallX, crest(rocks, fallX) + 5 * s, crest(far, fallX) + 2, 0.32, rock: pal.ridge(0.5));
    if (has(ScenicFeature.mist)) mist(0.45, yf(0.5), yf(0.66), stream: 1);

    final fortX = toPx(0.3);
    if (has(ScenicFeature.fort)) ledge(far, fortX, 34 * fs);
    final farSheet = forest(
      far,
      0.56,
      tree: 6.5 * s,
      stream: 250,
      reach: landH * 0.16,
      haze: 0.42,
      density: has(ScenicFeature.fort) ? clearings(<(double, double)>[(fortX, 52 * fs)]) : null,
    );
    fort(farSheet, far, fortX, 0.56);

    final near = sample(
      (double x) => 0.5 + 0.8 * (x - 0.5) + 0.5 * (fbm(260, x * 1.9, octaves: 3) - 0.5),
      yf(0.66),
      yf(0.9),
    );
    // A lake lies in a hollow of the near ridge, which dips and drops its
    // trees there so that the water shows. It goes where the most of that
    // hollow is clear of both the far ridge and the foreground knoll.
    final fore = knoll(280);
    final tarnW = w * 0.32;
    final tarnX = hollowLake(0.6, far, near, fore, from: w * 0.46, to: w * 0.86, width: tarnW);
    if (has(ScenicFeature.mist)) mist(0.7, yf(0.64), yf(0.8), strength: 0.8, stream: 2);

    final templeX = toPx(0.74);
    if (has(ScenicFeature.temple)) ledge(near, templeX, 16 * fs);
    final nearSheet = forest(
      near,
      0.8,
      tree: 13 * s,
      stream: 270,
      tiers: 3,
      reach: landH * 0.3,
      haze: 0.12,
      density: has(ScenicFeature.temple) || tarnX != null
          ? clearings(<(double, double)>[
              if (has(ScenicFeature.temple)) (templeX, 24 * fs),
              if (tarnX != null) (tarnX, tarnW * 0.5),
            ])
          : null,
    );
    temple(nearSheet, near, templeX, 0.8);

    // Foreground: a dark knoll on the left, where a figure stands against
    // the pale ranges.
    foreground(fore, figureAt: 0.3, campAt: 0.6, stupaAt: 0.45);
  }

  /// One snow-capped range: rock, a shaded flank beside every summit, and
  /// snow above a ragged line.
  _Still _snowRange(Float32List ys, double d, int stream, {required double snowLine, required double base}) {
    final layer = sheet(d);
    final rock = pal.ridge(d);
    final top = highest(ys, -pad, w + pad);
    final foot = _mix(rock, pal.haze, 0.55);
    layer.add(under(ys), fade(top, base, rock, foot));

    final tops = summits(ys, window: 15 * s, drop: 8 * s);
    final shade = shadeEdge(ys, tops, stream + 1, size: 9 * s);
    final rockShade = _mix(rock, pal.ridge(math.min(1, d + 0.4)), 0.5);
    layer.add(between(ys, shade), fade(top, base, rockShade, foot));

    // The snow line wanders and sends fingers down the gullies.
    final line = Float32List(n);
    final teeth = 30 / s.clamp(0.7, 1.5);
    for (var k = 0; k < n; k++) {
      final x = wx[k];
      final ragged = noise(stream + 2, x * teeth, angular: true) - 0.5;
      final drift = noise(stream + 3, x * 4) - 0.5;
      line[k] = snowLine + landH * (0.1 * ragged + 0.05 * drift);
    }
    final snowShadeLine = Float32List(n);
    for (var k = 0; k < n; k++) {
      snowShadeLine[k] = math.min(line[k], shade[k]);
    }
    final farness = 1 - d * 2;
    layer
      ..add(between(ys, line), flat(_mix(pal.snow, pal.skyAt(0.7), 0.1 * farness)))
      ..add(between(ys, snowShadeLine), flat(_mix(pal.snowShade, pal.skyAt(0.7), 0.1 * farness)));
    return layer;
  }

  /// A wooded ridge: a paler back row of trees, the body, and a front row.
  _Still forest(
    Float32List ys,
    double d, {
    required double tree,
    required int stream,
    int tiers = 0,
    double haze = 0.3,
    double? reach,
    double Function(double px)? density,
  }) {
    final color = pal.ridge(d);
    final top = highest(ys, 0, w);
    final paint = fade(top, top + (reach ?? landH * 0.2), color, _mix(color, pal.haze, haze));
    final layer = sheet(d);
    if (!tiny) {
      final lifted = Float32List(n);
      for (var k = 0; k < n; k++) {
        lifted[k] = ys[k] - tree * 0.12;
      }
      layer.add(
        conifers(lifted, step: tree * 0.62, height: tree * 1.05, stream: stream + 40, tiers: tiers, density: density),
        flat(_mix(color, pal.haze, 0.3)),
      );
    }
    layer.add(under(ys), paint);
    if (!tiny) {
      layer.add(
        conifers(ys, step: tree * 0.46, height: tree, stream: stream, tiers: tiers, density: density),
        paint,
      );
    }
    return layer;
  }

  /// A row of conifers standing along a crest.
  Path conifers(
    Float32List ys, {
    required double step,
    required double height,
    required int stream,
    int tiers = 0,
    double slim = 0.3,
    double Function(double px)? density,
  }) {
    final path = Path();
    var x = -pad + rnd(stream) * step;
    var i = 0;
    while (x < w + pad) {
      final v = rnd(stream + 1, i);
      final keep = density == null ? 1.0 : density(x);
      if (rnd(stream + 2, i) < keep) {
        final tall = rnd(stream + 3, i) > 0.88 ? 0.4 : 0.0;
        final hgt = height * (0.5 + 0.8 * v * v + tall);
        _conifer(
          path,
          x,
          crest(ys, x) + hgt * 0.08 + 0.6,
          hgt,
          hgt * slim * (0.85 + 0.3 * rnd(stream + 4, i)),
          tiers: hgt > 10 ? tiers : 0,
          v: v,
        );
      }
      x += step * (0.55 + 0.9 * rnd(stream + 5, i));
      i++;
    }
    return path;
  }
}
