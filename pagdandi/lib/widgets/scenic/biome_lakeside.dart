part of '../scenic.dart';

// Daylight colours of a hill lake: its own blue-green and the woods on the
// far shore.
const Color _lakeDay = Color(0xFF5E93A0);
const Color _woodDay = Color(0xFF3F6B4C);

extension _Lakeside on _SceneBuilder {
  /// Colour of still water at [t]: 0 at the far shore, 1 at the bottom edge.
  /// It mirrors the sky upside down, a shade deeper.
  Color waterAt(double t) {
    final sky = pal.skyAt(1 - 0.75 * _clamp01(t));
    final own = pal.accent(_lakeDay, 0.5 + 0.4 * t, lit: 0.3);
    return _tone(_mix(sky, own, 0.28 + 0.22 * t), dl: -0.04);
  }

  /// Mirror image of a crest in water whose surface is at [waterY], squashed
  /// a little. Columns where the crest is under water lie on the surface.
  Float32List mirror(Float32List ys, double waterY, {double squash = 0.88}) {
    final out = Float32List(n);
    for (var k = 0; k < n; k++) {
      out[k] = ys[k] < waterY ? waterY + (waterY - ys[k]) * squash : waterY;
    }
    return out;
  }

  /// A hill's reflection: its shape upside down below [waterY], in its own
  /// colour softened towards the water and a little darker.
  void reflect(Float32List ys, double d, double waterY, Color color, {double soften = 0.32}) {
    final layer = sheet(d);
    final m = mirror(ys, waterY);
    final reach = math.max(1.0, lowest(m, 0, w) - waterY);
    layer.add(
      between(level(waterY), m),
      fade(
        waterY,
        waterY + reach,
        _tone(_mix(color, waterAt(0.05), soften), dl: -0.03),
        _tone(_mix(color, waterAt(reach / (h - waterY)), soften + 0.2), dl: -0.02),
      ),
    );
  }

  /// Thin horizontal ripples drawn in the water's colour, so they cut through
  /// the reflections, sparse near the far shore and longer near the viewer.
  void ripples(double waterY, int stream) {
    if (tiny) return;
    final layer = sheet(0.55);
    final count = small ? 5 : 12;
    final depth = h - waterY;
    for (var i = 0; i < count; i++) {
      final t = math.pow((i + 0.6 + rnd(stream, i) * 0.4) / count, 1.5).toDouble();
      final y = waterY + depth * t;
      final len = w * pick(stream + 1, 0.08, 0.3, i) * (0.5 + t);
      final x = -pad + rnd(stream + 2, i) * (w + 2 * pad - len);
      final th = math.max(0.6, (0.4 + 1.2 * t) * s);
      layer.add(
        Path()..addRRect(RRect.fromLTRBR(x, y - th / 2, x + len, y + th / 2, Radius.circular(th / 2))),
        flat(_alpha(_mix(waterAt(t), pal.skyAt(1), 0.35), 0.85)),
      );
    }
  }

  void buildLakeside() {
    final water = yf(0.52);

    // The far range, one bare peak of the kind a hill fort sits on, and a
    // line of wooded hills along the far shore in front of its foot.
    final farTop = yf(0.04);
    final far = blueRange(1400, farTop, water, peakAt: 0.3 + pick(1401, -0.08, 0.08), peakW: 0.2, freq: 2.2);
    final px = 0.66 + pick(1410, -0.05, 0.05);
    final peakTop = yf(0.08);
    // The peak leans: a long ridge climbs to it from one side, a steep face
    // drops on the other, a shoulder breaks the long side and a rocky knob
    // crowns it, so that it never reads as a plain cone.
    final lean = rnd(1412) < 0.5 ? -1.0 : 1.0;
    final peak = sample(
      alpine(
        1410,
        <_Peak>[
          _Peak(px, 1.0, lean < 0 ? 0.27 : 0.16, lean < 0 ? 0.16 : 0.27, pick(1414, 1.6, 2.0)),
          _Peak(px - lean * pick(1415, 0.1, 0.14), pick(1416, 0.66, 0.76), 0.1, 0.1, 1.3),
          _Peak(px + lean * 0.03, 0.94, 0.035, 0.035, 0.8),
          _Peak(px - lean * 0.42, 0.5, 0.2, 0.2, 1.4),
          _Peak(px + lean * 0.4, 0.46, 0.18, 0.18, 1.4),
        ],
        jag: 0.06,
        floor: 0.0,
        rough: 16,
      ),
      peakTop,
      water,
    );
    final woodsTop = yf(0.28);
    final woods = sample(
      (double x) => 0.32 + 0.26 * fbm(1411, x * 3.2, octaves: 3) + 0.2 * math.exp(-math.pow((x - px + 0.3) / 0.12, 2)),
      woodsTop,
      water,
    );
    placeSun(envelope(<Float32List>[far, peak, woods]), horizon: water);

    final farSheet = sheet(0.03);
    final farColor = pal.ridge(0.03);
    ridgeFill(farSheet, far, farColor, haze: 0.4, reach: water - farTop);
    birds();

    final fortX = toPx(px);
    if (has(ScenicFeature.fort)) ledge(peak, fortX, 22 * fs);
    final peakSheet = sheet(0.18);
    final peakColor = pal.ridge(0.18);
    final peakHigh = highest(peak, 0, w);
    fort(peakSheet, peak, fortX, 0.18, length: 44 * fs);
    peakSheet.add(under(peak), fade(peakHigh, water, peakColor, _mix(peakColor, pal.haze, 0.35)));
    final peakShade = shadeEdge(peak, summits(peak, window: 16 * s, drop: 8 * s), 1413, size: 9 * s);
    final shadeC = _mix(pal.ridge(0.6), pal.ink, 0.2);
    peakSheet.add(between(peak, peakShade), fade(peakHigh, water, _alpha(shadeC, 0.4), _alpha(shadeC, 0.15)));
    final fallX = toPx(px - 0.06);
    waterfall(peakSheet, fallX, crest(peak, fallX) + 3 * s, crest(woods, fallX), 0.18, rock: _mix(peakColor, pal.ink, 0.25));

    final woodsSheet = sheet(0.32);
    final mainColor = pal.ridge(0.32);
    final woodsPaint = fade(highest(woods, 0, w), water, mainColor, _mix(mainColor, pal.haze, 0.3));
    woodsSheet
      ..add(under(woods), woodsPaint)
      ..add(canopy(woods, radius: 2.2 * s, stream: 1420, lift: 0.1, squash: 1.3), woodsPaint);

    // A wooded spur running down into the water from the right.
    final spurTop = yf(0.3);
    final spur = sample((double x) {
      final rise = _step(0.62, 1.0, x);
      return 0.12 + 0.75 * rise + 0.12 * (fbm(1430, x * 4, octaves: 3) - 0.5);
    }, spurTop, water + 2 * s);
    final spurSheet = sheet(0.5);
    final wood = pal.accent(_woodDay, 0.5, lit: 0.2);
    final templeX = toPx(0.86);
    if (has(ScenicFeature.temple)) ledge(spur, templeX, 12 * fs);
    final spurKeep = has(ScenicFeature.temple) ? clearings(<(double, double)>[(templeX, 18 * fs)]) : null;
    spurSheet
      ..add(under(spur), fade(highest(spur, 0, w), water, wood, _mix(wood, pal.haze, 0.15)))
      ..add(
        conifers(
          spur,
          step: 3.4 * s,
          height: 7 * s,
          stream: 1440,
          // No trees stand in the water itself.
          density: (double px) => crest(spur, px) < water - 3 * s ? (spurKeep?.call(px) ?? 1) : 0,
        ),
        flat(wood),
      );
    temple(spurSheet, spur, templeX, 0.5);

    // The water, the hills' reflections and the light on it.
    final lake = sheet(0.5);
    lake.add(Path()..addRect(Rect.fromLTRB(-pad - 2, water, w + pad + 2, h + 2)), fade(water, h, waterAt(0), waterAt(1)));
    reflect(far, 0.03, water, farColor, soften: 0.4);
    reflect(peak, 0.18, water, peakColor, soften: 0.36);
    reflect(woods, 0.32, water, mainColor);
    reflect(spur, 0.5, water, wood, soften: 0.22);
    if (sunY < water) {
      final glow = sheet(0.4);
      final c = pal.isNight ? pal.disc : _mix(pal.disc, pal.glow, 0.3);
      final mirrorY = water + (water - sunY) * 0.88;
      if (mirrorY < h + sunR) {
        // The sun's own reflection, broken into strips by the ripples.
        final strips = Path();
        final rows = tiny ? 2 : 5;
        for (var i = 0; i < rows; i++) {
          final y = mirrorY - sunR + sunR * 2 * (i + 0.15) / rows;
          final half = sunR * math.sqrt(math.max(0.0, 1 - math.pow((y - mirrorY) / sunR, 2))) * pick(1450, 0.8, 1.15, i);
          strips.addRect(Rect.fromLTRB(sunX - half, y, sunX + half, y + sunR * 1.4 / rows));
        }
        glow.add(strips, flat(_alpha(c, pal.isDay ? 0.45 : 0.7)));
      }
      glow.add(glitter(sunX, water + 2 * s, h - landH * 0.05, 1451, width: sunR), flat(_alpha(c, pal.isDay ? 0.3 : 0.55)));
    }
    ripples(water, 1460);
    // A rowing boat out on the still water, and its reflection.
    if (!tiny) {
      final boatY = water + (h - water) * 0.22;
      final boatX = w * pick(1465, 0.4, 0.5);
      final len = 15 * fs;
      final hull = Path();
      final band = Path();
      boat(hull, band, boatX, boatY, len, 1);
      // The rower: a head and a hunched back over the oars.
      _Pen(hull, boatX - len * 0.05, boatY - len * 0.13, len)
        ..poly(<double>[-0.09, 0, 0.09, 0, 0.06, -0.2, -0.05, -0.21])
        ..dot(0.01, -0.27, 0.055)
        ..limb(-0.02, -0.12, 0.3, 0.05, 0.012);
      final flip = Float64List.fromList(<double>[1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 2 * boatY, 0, 1]);
      final boats = sheet(0.55);
      final ink = _mix(pal.ink, waterAt(0.3), 0.15);
      boats
        ..add(hull.transform(flip), flat(_alpha(ink, 0.28)))
        ..add(hull, flat(ink))
        ..add(band, flat(pal.accent(const Color(0xFFB5452A), 0.55, lit: 0.6)));
    }
    // Light catches the water's edge along the far shore in broken strokes
    // that fade in and out, never as one ruled line.
    final shoreLine = sheet(0.32);
    final edge = _mix(pal.skyAt(1), pal.disc, 0.3);
    final thick = math.max(0.8, 0.9 * s);
    var sx = -pad + pick(1455, 0, 0.08) * w;
    for (var i = 0; sx < w + pad && i < 24; i++) {
      final len = w * pick(1456, 0.05, 0.22, i);
      final strong = pick(1457, 0.35, 0.75, i);
      shoreLine.add(
        Path()..addRect(Rect.fromLTRB(sx, water - 0.5, sx + len, water - 0.5 + thick)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(sx, 0),
            Offset(sx + len, 0),
            <Color>[_alpha(edge, 0), _alpha(edge, strong), _alpha(edge, strong), _alpha(edge, 0)],
            const <double>[0, 0.25, 0.75, 1],
          ),
      );
      sx += len + w * pick(1458, 0.01, 0.08, i);
    }
    if (has(ScenicFeature.mist)) {
      mist(0.35, water - landH * 0.12, water + landH * 0.02, strength: 0.85, stream: 1);
      mist(0.6, water + landH * 0.1, water + landH * 0.22, strength: 0.5, stream: 2);
    }

    final fore = foreground(knoll(1470, top: 0.74, low: 1.12), figureAt: 0.3, campAt: 0.58, stupaAt: 0.45);
    if (!small) {
      // A few clumps of reeds where the near shore meets the water.
      final reeds = Path();
      final ys = sites.nearCrest!;
      for (var c = 0; c < 4; c++) {
        final x = w * (0.42 + 0.14 * c + pick(1480, -0.04, 0.04, c));
        final top = crest(ys, x);
        if (top > h - 2 || top < water || (x - sites.figureX).abs() < 16 * fs) continue;
        final blades = 5 + (rnd(1483, c) * 4).floor();
        for (var b = 0; b < blades; b++) {
          final f = b / (blades - 1) - 0.5;
          final hgt = pick(1481, 6, 11, c * 16 + b) * s * (1 - f.abs());
          final bx = x + f * 4 * s;
          final lean = f * hgt * 0.5 + pick(1482, -0.6, 0.6, c * 16 + b) * s;
          _poly(reeds, <double>[bx - 0.45 * s, top + 1.5, bx + lean, top - hgt, bx + 0.45 * s, top + 1.5]);
        }
      }
      fore.add(reeds, flat(_mix(pal.ridge(1), pal.ink, 0.3)));
    }
  }
}
