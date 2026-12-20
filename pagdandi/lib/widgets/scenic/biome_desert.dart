part of '../scenic.dart';

// Daylight colours of the cold desert: the beds of rock that fold through
// its mountains, scree, the gravel of the valley floor and glacial water.
const List<Color> _strata = <Color>[
  Color(0xFFC9955A),
  Color(0xFF8E6479),
  Color(0xFFA9A487),
  Color(0xFFB86A4B),
  Color(0xFFDCBC8A),
];
const Color _screeDay = Color(0xFFD8C6A0);
const Color _gravelDay = Color(0xFFDCCBA5);
const Color _bedDay = Color(0xFFE6DCC4);
const Color _glacialDay = Color(0xFF7CC2C6);
const Color _tsoDay = Color(0xFF2E8DB3);
const Color _tsoShallow = Color(0xFF6CC3BE);
const Color _poplarDay = Color(0xFF9DAE52);
const Color _stoneDay = Color(0xFF8E7D6B);

extension _Desert on _SceneBuilder {
  /// Summits for a bare range: broad, straight-flanked massifs rather than
  /// the needles of the high Himalaya.
  List<_Peak> massifs(int stream, List<(double, double)> slots, {required double width}) {
    final out = <_Peak>[];
    for (var i = 0; i < slots.length; i++) {
      final (c, hgt) = slots[i];
      final base = width * pick(stream, 0.85, 1.2, i);
      final lean = pick(stream + 1, 0.6, 0.9, i);
      final leftWide = rnd(stream + 2, i) < 0.5;
      // Scree lies at its angle of rest under steeper rock, so the flanks
      // sag: concave, never ruled straight.
      out.add(_Peak(c + pick(stream + 3, -0.03, 0.03, i), hgt * pick(stream + 4, 0.88, 1, i), leftWide ? base : base * lean, leftWide ? base * lean : base, pick(stream + 5, 1.3, 1.65, i)));
      // A long shoulder on the wide side, and a lesser top on the other.
      final side = leftWide ? -1.0 : 1.0;
      out
        ..add(_Peak(c + side * base * pick(stream + 6, 0.35, 0.55, i), hgt * pick(stream + 7, 0.55, 0.72, i), base * 0.5, base * 0.5, 1.25))
        ..add(_Peak(c - side * base * pick(stream + 8, 0.3, 0.45, i), hgt * pick(stream + 9, 0.6, 0.8, i), base * 0.32, base * 0.4, 1.4));
    }
    return out;
  }

  /// A bare range: its own rock colour, folded beds of other colours across
  /// it, erosion gullies down its faces and a shaded flank beside every
  /// summit.
  _Still rockRange(Float32List ys, double d, double topY, double baseY, int stream, {required int first, double tilt = 0.3, double beds = 0.62}) {
    final layer = sheet(d);
    final rock = pal.ridge(d);
    final top = highest(ys, -pad, w + pad);
    layer.add(under(ys), fade(top, baseY, rock, _mix(rock, pal.haze, 0.35)));
    if (!tiny) {
      // Beds of rock, folded into broad arches, crossing the range on a slant.
      final relief = baseY - topY;
      final gap = relief * pick(stream, 0.1, 0.14);
      // Over a very wide banner the slant would cross thousands of beds;
      // past twenty reliefs of rise the beds simply lie flatter.
      final slope = tilt.sign * math.min(tilt.abs(), relief * 20 / math.max(w, 1));
      final count = ((relief + w * slope.abs()) / gap).ceil() + 4;
      final paths = <Path>[for (var i = 0; i < 3; i++) Path()];
      final upper = Float32List(n);
      final lower = Float32List(n);
      final phase = rnd(stream + 4) * _tau;
      for (var b = 0; b < count; b++) {
        if (rnd(stream + 1, b) < 0.3) continue;
        final y0 = topY - w * slope.abs() - relief * 0.2 + b * gap;
        final thick = gap * pick(stream + 2, 0.4, 0.85, b);
        for (var k = 0; k < n; k++) {
          final fold = relief * 0.16 * math.sin(wx[k] * 5.5 + phase) + gap * 0.25 * (noise(stream + 3, wx[k] * 9 + b) - 0.5);
          final y = y0 + slope * xs[k] + fold;
          upper[k] = math.max(ys[k], y);
          lower[k] = y + thick;
        }
        paths[b % 3].addPath(between(upper, lower), Offset.zero);
      }
      for (var i = 0; i < 3; i++) {
        final bed = pal.accent(_strata[(first + i) % _strata.length], d, lit: 0.5);
        layer.add(paths[i], fade(top, baseY, _alpha(bed, beds), _alpha(bed, beds * 0.45)));
      }
    }
    final tops = summits(ys, window: 14 * s, drop: 6 * s);
    final shade = shadeEdge(ys, tops, stream + 10, size: 10 * s);
    final dark = _mix(pal.ridge(math.min(1, d + 0.45)), pal.ink, 0.3);
    layer.add(between(ys, shade), fade(top, baseY, _alpha(dark, 0.58), _alpha(dark, 0.36)));
    if (!small) {
      // Gullies: dark grooves that start under the crest and fade downhill.
      final gullies = Path();
      var x = -pad + pick(stream + 20, 2, 8) * s;
      var j = 0;
      while (x < w + pad) {
        final y0 = crest(ys, x) + 1.5 * s;
        final depth = (baseY - y0) * pick(stream + 21, 0.25, 0.6, j);
        if (depth > 6 * s) {
          final lean = pick(stream + 22, -0.12, 0.12, j) * depth;
          final half = pick(stream + 23, 0.5, 1.0, j) * s;
          _poly(gullies, <double>[x - half, y0, x + half, y0, x + lean + half * 0.3, y0 + depth, x + lean - half * 0.3, y0 + depth]);
        }
        x += pick(stream + 24, 6, 16, j) * s;
        j++;
      }
      layer.add(gullies, fade(top, baseY, _alpha(dark, 0.32), _alpha(dark, 0.05)));
    }
    return layer;
  }

  /// Fans of scree spilling from a range onto the valley floor at
  /// [floorY], below the given pixel positions: steep under the gully and
  /// flattening as they spread. Each fades in from nothing at its apex and
  /// thickens into the gravel, so it has no hard point against the rock.
  void screeFans(_Still layer, Float32List ys, List<double> at, double floorY, Color scree, Color gravel, int stream) {
    for (var i = 0; i < at.length; i++) {
      final x = at[i];
      final apexY = _lerp(crest(ys, x), floorY, pick(stream, 0.62, 0.74, i));
      final drop = floorY - apexY;
      if (drop < 4 * s) continue;
      final half = drop * pick(stream + 1, 1.9, 2.7, i);
      final lean = pick(stream + 2, -0.25, 0.25, i) * half;
      final foot = floorY + drop * 0.12;
      final path = Path()
        ..moveTo(x, apexY)
        ..quadraticBezierTo(x + lean * 0.5 + half * 0.12, foot - drop * 0.14, x + lean + half, foot)
        ..quadraticBezierTo(x + lean, foot + drop * 0.08, x + lean - half, foot)
        ..quadraticBezierTo(x + lean * 0.5 - half * 0.12, foot - drop * 0.14, x, apexY)
        ..close();
      layer.add(path, fade(apexY + drop * 0.15, floorY + 1, _alpha(scree, 0), gravel));
    }
  }

  /// A glacial river winding across the valley floor from ([farX], [farY])
  /// to the bottom edge. Its bends swing wider and its bed grows as it
  /// comes closer; near the viewer it splits around bars of gravel. Returns
  /// a function giving the centre of the water at [t] (0 far, 1 near).
  Offset Function(double t) meanderRiver(_Still layer, double farX, double farY, double nearX, Color bed, Color water, int stream) {
    const steps = 64;
    final phase = rnd(stream) * _tau;
    final drift = rnd(stream + 7) * _tau;
    final bends = pick(stream + 1, 1.6, 2.4);
    double yAt(double t) => _lerp(farY, h + 8 * s, math.pow(t, 1.8).toDouble());
    // Bends of uneven length and reach, as a river cuts them, rather than a
    // regular wave.
    double cxAt(double t) =>
        _lerp(farX, nearX, _smooth(t)) +
        w * 0.16 * math.pow(t, 1.3) * (0.7 + 0.6 * noise(stream + 8, t * 3.2)) * math.sin(t * bends * _tau + phase + 0.9 * math.sin(t * 1.3 * _tau + drift));
    double halfAt(double t) => w * (0.003 + 0.05 * math.pow(t, 1.5));
    // Banks of gravel a little wider than the water.
    Path band(double grow, double Function(double) jitter) {
      final left = <double>[];
      final right = <double>[];
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final y = yAt(t);
        final cx = cxAt(t);
        final hw = halfAt(t) * grow * jitter(t);
        left
          ..add(cx - hw)
          ..add(y);
        right
          ..add(cx + hw)
          ..add(y);
      }
      for (var i = right.length - 2; i >= 0; i -= 2) {
        left
          ..add(right[i])
          ..add(right[i + 1]);
      }
      final path = Path();
      _poly(path, left);
      return path;
    }

    layer
      ..add(band(1.9, (double t) => 0.85 + 0.3 * noise(stream + 2, t * 7)), flat(bed))
      ..add(band(1.0, (double t) => 0.8 + 0.4 * noise(stream + 3, t * 11)), flat(water));
    Offset centre(double t) => Offset(cxAt(t), yAt(t));
    if (tiny) return centre;
    // Bars of gravel in the wide near reaches.
    final bars = Path();
    for (var i = 0; i < 3; i++) {
      final t = pick(stream + 4, 0.55, 0.95, i);
      final hw = halfAt(t);
      final cx = cxAt(t) + pick(stream + 5, -0.4, 0.4, i) * hw;
      final y = yAt(t);
      bars.addOval(Rect.fromCenter(center: Offset(cx, y), width: hw * pick(stream + 6, 0.5, 0.9, i), height: math.max(1.2, hw * 0.12)));
    }
    layer.add(bars, flat(bed));
    return centre;
  }

  /// A village's fields of barley beside the river at [at]: a patchwork of
  /// green and ripening gold on the grey valley floor, the oasis that
  /// tells a cold desert from a bare one. [size] is the width of the
  /// patchwork.
  void fields(_Still layer, Offset at, double size, int stream) {
    const day = <Color>[Color(0xFF93A653), Color(0xFFB9B45C), Color(0xFFD5B865), Color(0xFF7E9A4E)];
    final paths = <Path>[for (final _ in day) Path()];
    final rows = 2 + (rnd(stream) * 2).floor();
    final rowH = size * 0.075;
    for (var r = 0; r < rows; r++) {
      // Nearer rows are deeper and wider, and each is offset from the last.
      final grow = 1 + 0.25 * r;
      final y = at.dy - rowH * (rows - 1) * 0.5 + r * rowH * 1.05 * grow;
      var x = at.dx - size * 0.5 * grow + pick(stream + 1, -0.1, 0.1, r) * size;
      final end = at.dx + size * 0.5 * grow;
      var i = 0;
      while (x < end) {
        final len = size * pick(stream + 2, 0.14, 0.3, r * 16 + i);
        final x1 = math.min(end, x + len);
        if (x1 - x > size * 0.06 && rnd(stream + 3, r * 16 + i) < 0.86) {
          final slant = rowH * grow * pick(stream + 4, -0.5, 0.5, r * 16 + i);
          final top = y;
          final bottom = y + rowH * grow * 0.9;
          _poly(paths[(rnd(stream + 5, r * 16 + i) * day.length).floor() % day.length], <double>[
            x + slant, top, x1 + slant, top, x1, bottom, x, bottom,
          ]);
        }
        x = x1 + size * 0.012;
        i++;
      }
    }
    for (var i = 0; i < day.length; i++) {
      layer.add(paths[i], flat(pal.accent(day[i], 0.62, lit: 0.65)));
    }
  }

  /// Narrow, upright poplars in a grove, the trees Ladakh plants along its
  /// streams.
  void poplars(_Still layer, double x, double y, double d, int stream, {required double height}) {
    final lit = Path();
    final shade = Path();
    final count = tiny ? 2 : 7;
    for (var i = 0; i < count; i++) {
      final tx = x + (i - count / 2) * height * 0.22 + pick(stream, -0.08, 0.08, i) * height;
      final ty = y + pick(stream + 1, 0, 0.12, i) * height;
      final hgt = height * pick(stream + 2, 0.7, 1.1, i);
      final r = Rect.fromCenter(center: Offset(tx, ty - hgt * 0.55), width: hgt * 0.22, height: hgt * 0.95);
      lit.addOval(r);
      shade.addOval(Rect.fromLTRB(r.center.dx, r.top + hgt * 0.05, r.right, r.bottom));
    }
    final c = pal.accent(_poplarDay, d, lit: 0.6);
    layer
      ..add(lit, flat(c))
      ..add(shade, flat(_tone(c, dl: -0.08)));
  }

  void buildDesert() {
    // The high range behind, with snow on its summits.
    final giants = sample(
      alpine(
        1200,
        alpinePeaks(1200, const <(double, double)>[
          (0.22, 0.8),
          (0.5, 0.66),
          (0.86, 0.92),
          (-0.14, 0.76),
          (1.24, 0.84),
        ], width: 0.3),
        jag: 0.04,
        rough: 14,
        floor: 0.2,
      ),
      yf(0.0),
      yf(0.36),
    );
    // The great bare massif right of centre. Wind and frost wear these
    // ranges round, so their tops are blunt where the snow peaks are sharp.
    final mx = 0.64 + pick(1239, -0.05, 0.05);
    final mid = soften(sample(
      alpine(
        1240,
        massifs(1240, <(double, double)>[(mx, 1.0), (mx - 0.5, 0.7), (mx + 0.52, 0.78), (mx - 1.0, 0.74)], width: 0.34),
        jag: 0.035,
        floor: 0.2,
        rough: 10,
      ),
      yf(0.12),
      yf(0.6),
    ), unit * 0.03);
    // Low spurs at both sides, leaving the valley open in the middle.
    final near = soften(sample(
      alpine(
        1280,
        massifs(1280, const <(double, double)>[(0.06, 1.0), (1.04, 0.92), (-0.4, 0.9), (1.5, 0.9)], width: 0.3),
        jag: 0.05,
        floor: 0.0,
        rough: 14,
      ),
      yf(0.36),
      yf(0.68),
    ), unit * 0.035);
    placeSun(envelope(<Float32List>[giants, mid, near]));

    _snowRange(giants, 0.0, 1210, snowLine: yf(0.1), base: yf(0.36));
    birds();
    if (has(ScenicFeature.mist)) mist(0.15, yf(0.22), yf(0.4), strength: 0.5, stream: 1);
    final midSheet = rockRange(mid, 0.26, yf(0.12), yf(0.62), 1250, first: 1, tilt: -0.12);
    final templeX = toPx(mx - 0.27);
    if (has(ScenicFeature.temple)) ledge(mid, templeX, 12 * fs);
    temple(midSheet, mid, templeX, 0.26);
    if (has(ScenicFeature.mist)) mist(0.35, yf(0.42), yf(0.58), strength: 0.45, stream: 2);
    final fortX = toPx(0.13);
    if (has(ScenicFeature.fort)) ledge(near, fortX, 28 * fs);
    final nearSheet = rockRange(near, 0.46, yf(0.36), yf(0.68), 1290, first: 0, tilt: 0.24);
    fort(nearSheet, near, fortX, 0.46);
    final fallX = toPx(0.92);
    waterfall(nearSheet, fallX, crest(near, fallX) + 6 * s, yf(0.62), 0.46, rock: _mix(pal.ridge(0.46), pal.ink, 0.3));

    // The valley floor: gravel, cones of scree and a braided river.
    final floorY = yf(0.6);
    final plain = sheet(0.6);
    final gravel = pal.accent(_gravelDay, 0.6, lit: 0.65);
    final plainCrest = Float32List(n);
    for (var k = 0; k < n; k++) {
      // Low terraces and moraines break the far edge of the plain.
      plainCrest[k] = floorY + landH * 0.022 * (fbm(1300, wx[k] * 5, octaves: 3) - 0.5) + 0.6 * s * (noise(1301, wx[k] * 20) - 0.5);
    }
    // Dust hangs at the feet of the ranges, so they stand on the plain
    // instead of being cut off by it.
    final dustTop = floorY - landH * 0.09;
    plain
      ..add(Path()..addRect(Rect.fromLTRB(-pad, dustTop, w + pad, floorY + landH * 0.02)), fade(dustTop, floorY + landH * 0.02, _alpha(pal.haze, 0), _alpha(_mix(pal.haze, gravel, 0.4), 0.75)))
      ..add(under(plainCrest), fade(highest(plainCrest, 0, w), h, _mix(gravel, pal.haze, 0.25), _mix(gravel, pal.ridge(0.9), 0.3)));
    if (!tiny) {
      // Bands of coarser and finer gravel, wider the nearer they lie.
      final bands = Path();
      for (var b = 0; b < 4; b++) {
        final t0 = pick(1302, 0.08, 0.2, b) + b * 0.2;
        final y0 = floorY + (h - floorY) * math.pow(t0, 1.6);
        final thick = (h - floorY) * 0.05 * (1 + b);
        final top = Float32List(n);
        final bottom = Float32List(n);
        for (var k = 0; k < n; k++) {
          final wave = landH * 0.01 * (1 + b) * (fbm(1303 + b, wx[k] * 3, octaves: 2) - 0.5);
          top[k] = y0 + wave;
          bottom[k] = y0 + wave + thick * _step(0.25, 0.6, noise(1307 + b, wx[k] * 2.2));
        }
        bands.addPath(between(top, bottom), Offset.zero);
      }
      plain.add(bands, flat(_alpha(_tone(gravel, dl: -0.05), 0.5)));
    }
    final fans = <double>[
      for (var i = 0; i < 4; i++)
        if (rnd(1312, i) < 0.75) toPx(_lerp(-0.1, 1.1, (i + 0.5 + pick(1310, -0.3, 0.3, i)) / 4)),
    ];
    final scree = _mix(pal.accent(_screeDay, 0.5, lit: 0.5), gravel, 0.5);
    screeFans(plain, envelope(<Float32List>[mid, near]), fans, floorY, scree, gravel, 1311);
    final night = pal.isNight || spec.time == ScenicTime.dusk;
    final glacial = pal.accent(_glacialDay, 0.7, lit: 0.8);
    final riverC = night ? _mix(glacial, pal.skyAt(0.6), 0.5) : glacial;
    final lake = has(ScenicFeature.lake);
    if (lake) {
      // A long lake down the valley: one end tapers out on the floor, the
      // other runs out of the picture. Deep blue, pale in the shallows
      // along its near shore.
      final fromLeft = rnd(1324) < 0.5;
      final endX = w * pick(1325, 0.18, 0.34);
      final y0 = floorY + 1.5 * s;
      final shoreY = floorY + landH * 0.12;
      final farShore = Float32List(n);
      final nearShore = Float32List(n);
      for (var k = 0; k < n; k++) {
        final along = fromLeft ? xs[k] : w - xs[k];
        // 0 beyond the tapered end, 1 where the lake is full width.
        final open = _step(endX, endX + w * 0.3, along);
        final mid = (y0 + shoreY) / 2;
        final reach = (shoreY - y0) / 2 * open;
        farShore[k] = math.max(mid - reach, y0) + landH * 0.006 * (noise(1326, wx[k] * 8) - 0.5) * open;
        nearShore[k] = mid + reach + landH * 0.02 * (fbm(1323, wx[k] * 3, octaves: 3) - 0.5) * open;
      }
      final deep = pal.accent(_tsoDay, 0.6, lit: 0.5);
      final shallow = pal.accent(_tsoShallow, 0.6, lit: 0.7);
      final shallows = Float32List(n);
      for (var k = 0; k < n; k++) {
        shallows[k] = nearShore[k] - (nearShore[k] - farShore[k]) * 0.26;
      }
      plain
        ..add(between(farShore, nearShore), fade(y0, shoreY, _mix(deep, pal.skyAt(1), 0.25), deep))
        ..add(between(shallows, nearShore), fade(shoreY - (shoreY - y0) * 0.3, shoreY, _alpha(shallow, 0), _alpha(shallow, 0.9)));
    } else {
      final river = meanderRiver(plain, toPx(0.5 + pick(1320, -0.08, 0.08)), floorY + 1, w * pick(1321, 0.35, 0.65), pal.accent(_bedDay, 0.65, lit: 0.7), riverC, 1322);
      if (!small) {
        // One village by the river, on whichever bank has room.
        final t = pick(1327, 0.18, 0.3);
        final c = river(t);
        final size = w * pick(1328, 0.14, 0.2);
        final side = c.dx < w * 0.5 ? 1.0 : -1.0;
        fields(plain, Offset(c.dx + side * size * 0.75, c.dy), size, 1329);
      }
    }
    if (has(ScenicFeature.pines)) {
      poplars(plain, w * pick(1330, 0.62, 0.74), floorY + landH * (lake ? 0.18 : 0.08), 0.62, 1331, height: 16 * s);
    }

    final fore = foreground(
      knoll(1340, top: 0.8, low: 1.1),
      figureAt: 0.28,
      campAt: 0.56,
      stupaAt: 0.42,
      grassy: false,
      color: _mix(pal.ridge(1), pal.ridge(0.8), 0.35),
    );
    if (!small) {
      // Scattered stones on the bare slope, kept clear of figures and tents.
      final stones = Path();
      final ys = sites.nearCrest!;
      for (var i = 0; i < 14; i++) {
        final x = w * (0.02 + 0.6 * rnd(1350, i));
        if ((x - sites.figureX).abs() < 14 * fs || (has(ScenicFeature.tents) && (x - sites.campX).abs() < 30 * fs)) continue;
        final y = crest(ys, x) + (h - crest(ys, x)) * math.pow(rnd(1351, i), 1.5) * 0.7 + 2 * s;
        final r = pick(1352, 0.8, 2.4, i) * s * (0.6 + (y - crest(ys, x)) / landH);
        stones.addOval(Rect.fromCenter(center: Offset(x, y), width: r * 2.4, height: r * 1.4));
      }
      fore.add(stones, flat(_alpha(pal.accent(_stoneDay, 1, lit: 0.3), 0.8)));
    }
  }
}
