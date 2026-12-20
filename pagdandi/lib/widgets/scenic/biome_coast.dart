part of '../scenic.dart';

// Daylight colours of the Konkan shore.
const Color _sand = Color(0xFFEFD9A8);
const Color _wetSand = Color(0xFFC9AE84);
const Color _laterite = Color(0xFFAE5D3B);
const Color _lateriteDark = Color(0xFF6A3826);
const Color _seaDeep = Color(0xFF3A8390);
const Color _seaFar = Color(0xFF86B6BE);
const Color _foam = Color(0xFFF8F6EE);
const Color _scrub = Color(0xFF4F7F48);
const Color _grove = Color(0xFF2E5B3A);
const Color _dune = Color(0xFFC4B37A);
const Color _hull = Color(0xFF4A3A30);
const Color _hullBand = Color(0xFFB5452A);

extension _Coast on _SceneBuilder {
  /// Colour of the sea at [t]: 0 at the horizon, 1 at the near shore. Far
  /// water mirrors the sky; near water shows its own colour.
  Color seaAt(double t) {
    final own = pal.accent(_mix(_seaFar, _seaDeep, _clamp01(t * 1.5)), 0.25 + 0.6 * t, lit: 0.35);
    final mirror = pal.skyAt(1 - 0.5 * t);
    // In low light the water is mostly sky.
    final share = switch (spec.time) {
          ScenicTime.day => 0.3,
          ScenicTime.dawn => 0.62,
          ScenicTime.golden => 0.55,
          _ => 0.5,
        } *
        (1 - 0.7 * t);
    return _mix(own, mirror, share);
  }

  /// Short horizontal flecks on water: the glitter under a low sun or the
  /// moon, a narrow column at the horizon that widens towards the viewer.
  /// Flecks are scattered, crowding the axis and thinning out to the sides,
  /// so that they never line up in rows.
  Path glitter(double x, double y0, double y1, int stream, {required double width}) {
    final path = Path();
    final count = tiny ? 5 : (small ? 14 : 46);
    for (var i = 0; i < count; i++) {
      final t = math.pow(rnd(stream, i), 0.8).toDouble();
      final y = _lerp(y0, y1, math.pow(t, 1.5).toDouble());
      final spread = width * (0.35 + 1.4 * t);
      // The sum of three draws piles up near the middle.
      final off = (rnd(stream + 1, i) + rnd(stream + 2, i) + rnd(stream + 3, i) - 1.5) / 1.5;
      final cx = x + off * spread;
      final half = spread * pick(stream + 4, 0.06, 0.3, i) * (1 - 0.6 * off.abs());
      final th = math.max(0.5, (0.35 + 1.0 * t) * s * pick(stream + 5, 0.7, 1.2, i));
      path.addRRect(RRect.fromLTRBR(cx - half, y - th / 2, cx + half, y + th / 2, Radius.circular(th / 2)));
    }
    return path;
  }

  /// A band of foam along [line] between columns [from] and [to] that swells
  /// and thins along its length. With [gaps] above 0 it breaks into separate
  /// tapering crests, the way waves break in sets.
  Path foam(Float32List line, int from, int to, int stream, {required double thick, double gaps = 0, double dy = 0}) {
    final upper = Float32List(n);
    final lower = Float32List(n);
    for (var k = 0; k < n; k++) {
      final v = noise(stream, wx[k] * 9 / span) * 0.7 + noise(stream + 1, wx[k] * 23 / span) * 0.3;
      final f = gaps <= 0 ? 0.3 + 0.7 * v : _clamp01((v - gaps) / (1 - gaps));
      upper[k] = line[k] + dy - thick * f * 0.45;
      lower[k] = line[k] + dy + thick * f * 0.55;
    }
    return between(upper, lower, from: from, to: to);
  }

  /// A Konkan fishing boat with an upswept prow, [len] long, its keel at
  /// ([x], [y]). [facing] is 1 with the prow to the right, -1 to the left.
  void boat(Path hull, Path band, double x, double y, double len, double facing, {Path? sail}) {
    double px(double u) => x + u * len * facing;
    double py(double v) => y + v * len;
    _poly(hull, <double>[
      px(-0.5), py(-0.17),
      px(-0.43), py(-0.03),
      px(-0.2), py(0),
      px(0.22), py(0),
      px(0.44), py(-0.07),
      px(0.58), py(-0.31),
      px(0.4), py(-0.17),
      px(0), py(-0.14),
    ]);
    _poly(band, <double>[
      px(-0.48), py(-0.15),
      px(0), py(-0.125),
      px(0.42), py(-0.155),
      px(0.46), py(-0.11),
      px(0), py(-0.085),
      px(-0.46), py(-0.11),
    ]);
    if (sail != null) {
      // A lateen sail: a long slanting yard with the cloth hanging from it.
      _poly(sail, <double>[
        px(-0.3), py(-0.2),
        px(0.38), py(-0.2),
        px(0.18), py(-1.05),
      ]);
    }
  }

  void buildCoast() {
    final horizon = yf(0.3);
    final flat0 = level(horizon);

    // A low, hazy promontory far away on the left and the odd islet.
    final farHead = sample((double x) {
      final body = _step(0.16, -0.02, x) * (0.5 + 0.5 * fbm(1001, x * 4, octaves: 3));
      final isle = rnd(1003) < 0.6 ? 0.42 * math.max(0.0, 1 - math.pow((x - 0.4 - pick(1004, -0.04, 0.04)) / 0.035, 2)) : 0.0;
      return math.max(body, isle);
    }, yf(0.19), horizon);

    // The headland: a sheer laterite cliff out of the sea, then a plateau
    // that climbs gently inland and runs off the right edge.
    final hx = 0.6 + pick(1010, -0.05, 0.04);
    final headTop = yf(0.04);
    final headFoot = yf(0.44);
    final head = sample((double x) {
      final t = x - hx;
      if (t <= 0) return 0;
      final rise = math.pow(_clamp01(t / 0.03), 0.42).toDouble();
      final plateau = 0.6 + 0.4 * _smooth(_clamp01((t - 0.04) / 0.4)) + 0.06 * (fbm(1011, x * 5, octaves: 3) - 0.5);
      return rise * plateau;
    }, headTop, headFoot);
    placeSun(envelope(<Float32List>[farHead, head, flat0]), horizon: horizon);

    final farSheet = sheet(0.04);
    farSheet.add(under(farHead, bottom: horizon + 0.5), flat(_mix(pal.ridge(0.0), pal.skyAt(1), 0.35)));
    birds();

    // The sea, in bands that deepen towards the viewer.
    final seaSheet = sheet(0.1);
    const bands = 6;
    for (var b = 0; b < bands; b++) {
      final y0 = horizon + (h - horizon) * math.pow(b / bands, 1.7);
      final y1 = b == bands - 1 ? h + 2 : horizon + (h - horizon) * math.pow((b + 1) / bands, 1.7);
      seaSheet.add(
        Path()..addRect(Rect.fromLTRB(-pad - 2, y0 - 0.3, w + pad + 2, y1 + 0.3)),
        fade(y0, y1, seaAt(b / bands), seaAt((b + 0.85) / bands)),
      );
    }
    // Long, faint swell lines.
    if (!tiny) {
      final swell = Path();
      for (var i = 0; i < 9; i++) {
        final t = math.pow((i + 0.5) / 9, 1.6).toDouble();
        final y = horizon + (yf(0.8) - horizon) * t;
        final len = w * pick(1020, 0.12, 0.34, i) * (0.6 + t);
        final x = -pad + rnd(1021, i) * (w + 2 * pad - len);
        final th = math.max(0.5, (0.4 + 0.9 * t) * s);
        swell.addRRect(RRect.fromLTRBR(x, y - th / 2, x + len, y + th / 2, Radius.circular(th)));
      }
      seaSheet.add(swell, flat(_alpha(_mix(pal.skyAt(1), _foam, 0.5), 0.35)));
    }
    final night = pal.isNight;
    if (sunY < horizon) {
      final c = night ? pal.disc : _mix(pal.disc, pal.glow, 0.4);
      seaSheet.add(
        glitter(sunX, horizon + 1.5 * s, yf(0.78), 1030, width: sunR * (pal.isDay ? 0.9 : 1.4)),
        flat(_alpha(c, pal.isDay ? 0.4 : 0.75)),
      );
    }
    // A fishing boat under sail, out in the light on the water.
    if (!tiny) {
      final y = _lerp(horizon, headFoot, 0.5);
      final x = sunX + sunR * pick(1031, 0.6, 1.6);
      final len = 13 * fs;
      final hull = Path();
      final band = Path();
      final sail = Path();
      boat(hull, band, x, y, len, 1, sail: sail);
      final dark = _mix(pal.ink, seaAt(0.4), 0.25);
      final cloth = pal.isDay || spec.time == ScenicTime.dawn ? pal.accent(_foam, 0.5, lit: 1) : dark;
      seaSheet
        ..add(sail, flat(cloth))
        ..add(hull, flat(dark));
    }
    if (has(ScenicFeature.mist)) mist(0.08, horizon - landH * 0.1, horizon + landH * 0.05, strength: 0.7, stream: 1);

    // The headland.
    final headSheet = sheet(0.4);
    final green = pal.accent(_scrub, 0.4, lit: 0.4);
    final fortX = toPx(hx + 0.22);
    if (has(ScenicFeature.fort)) ledge(head, fortX, 34 * fs);
    final templeX = toPx(hx + 0.09);
    if (has(ScenicFeature.temple)) ledge(head, templeX, 12 * fs);
    fort(headSheet, head, fortX, 0.4);
    final tip = toPx(hx);
    // The headland ends at its tip; left of it nothing may be filled, not
    // even a hairline along the water.
    final base = Float32List(n);
    for (var k = 0; k < n; k++) {
      base[k] = xs[k] < tip ? head[k] : headFoot + 0.5;
    }
    final top = highest(head, 0, w + pad);
    final keep = clearings(<(double, double)>[
      if (has(ScenicFeature.fort)) (fortX, 50 * fs),
      if (has(ScenicFeature.temple)) (templeX, 16 * fs),
    ]);
    // Scrub grows in clumps on the plateau, the same colour as the ground
    // beneath it so that it reads as shape, not outline.
    double clumps(double px) {
      if (px < tip + 10 * s) return 0;
      return keep(px) * (noise(1041, px / (26 * s)) > 0.45 ? 1 : 0);
    }

    headSheet
      ..add(canopy(head, radius: 2.6 * s, stream: 1040, lift: 0.1, density: clumps), flat(green))
      ..add(between(head, base), fade(top, headFoot, green, _mix(green, pal.ridge(0.6), 0.35)));
    // Bare laterite: the whole face at the tip, a low band along the shore.
    final rockTop = Float32List(n);
    for (var k = 0; k < n; k++) {
      final dist = math.max(0.0, xs[k] - tip) / unit;
      final share = 0.22 + 0.78 * math.exp(-dist / 0.045) + 0.1 * (noise(1050, wx[k] * 40) - 0.5);
      rockTop[k] = math.max(head[k], headFoot - (headFoot - head[k]) * _clamp01(share));
    }
    final rockLit = pal.accent(_laterite, 0.45, lit: 0.7);
    final rockDark = pal.accent(_lateriteDark, 0.45, lit: 0.15);
    headSheet.add(between(rockTop, base), fade(top, headFoot, rockLit, _mix(rockLit, rockDark, 0.6)));
    if (!small) {
      // Vertical gullies down the laterite face.
      final joints = Path();
      var x = tip + 1.5 * s;
      var j = 0;
      while (x < w + pad) {
        final a = indexOf(x);
        final b = indexOf(x + pick(1051, 0.8, 1.7, j) * s);
        if (b > a) joints.addPath(between(rockTop, base, from: a, to: b), Offset.zero);
        x += pick(1052, 4, 11, j) * s;
        j++;
      }
      headSheet.add(joints, flat(_alpha(rockDark, 0.5)));
    }
    // A few palms on the plateau.
    if (!small) {
      final trunks = Path();
      final fronds = Path();
      for (var i = 0; i < 4; i++) {
        final x = toPx(hx + 0.05 + 0.45 * (i + rnd(1060, i)) / 4);
        if (keep(x) < 0.5) continue;
        final hgt = pick(1061, 9, 13, i) * s;
        _palm(trunks, fronds, x, crest(head, x) + 1, hgt, pick(1062, -0.15, 0.15, i), rnd(1063, i));
      }
      final c = _mix(green, pal.ridge(0.9), 0.45);
      headSheet
        ..add(trunks, flat(c))
        ..add(fronds, flat(c));
    }
    temple(headSheet, head, templeX, 0.4);
    waterfall(headSheet, tip + 6 * s, crest(head, tip + 6 * s) + 2 * s, headFoot, 0.4, rock: rockDark);
    // Its reflection and the surf along its foot.
    final mirror = Float32List(n);
    for (var k = 0; k < n; k++) {
      mirror[k] = xs[k] < tip ? headFoot : headFoot + math.max(0.0, headFoot - rockTop[k]) * 0.35;
    }
    final foamC = _alpha(_mix(_foam, pal.skyAt(1), pal.isDay ? 0.0 : 0.45), 0.9);
    headSheet
      ..add(between(level(headFoot + 0.5), mirror), flat(_alpha(rockDark, 0.25)))
      ..add(foam(level(headFoot), indexOf(tip - 3 * s), n - 1, 1070, thick: 1.8 * s, gaps: 0.42), flat(foamC))
      ..add(foam(level(headFoot), indexOf(tip - 3 * s), n - 1, 1071, thick: 1.1 * s, gaps: 0.55, dy: 1.6 * s), flat(_alpha(foamC, 0.55)));

    // The beach: a curve of sand from the near left to the headland's foot.
    final meet = tip + w * 0.12;
    final shore = Float32List(n);
    for (var k = 0; k < n; k++) {
      final u = _clamp01(xs[k] / meet);
      shore[k] = _lerp(yf(1.0), headFoot + 1.5 * s, math.pow(_smooth(u), 0.7).toDouble());
    }
    final beach = sheet(0.7);
    final sandC = pal.accent(_sand, 0.75, lit: 0.85);
    final wet = pal.accent(_wetSand, 0.75, lit: 0.45);
    beach.add(under(shore), fade(headFoot, h, sandC, _mix(sandC, wet, 0.35)));
    // Wet sand left by the last wave: wider where the beach is flatter.
    final wetLine = Float32List(n);
    for (var k = 0; k < n; k++) {
      wetLine[k] = shore[k] + (shore[k] - horizon) * (0.04 + 0.08 * noise(1081, wx[k] * 4)) + 0.6 * s;
    }
    beach.add(between(shore, wetLine), flat(_mix(wet, pal.skyAt(1), 0.3)));
    // Swash where the waves run up the sand, broken into tongues, and two
    // sets of breakers further out.
    beach
      ..add(foam(shore, 0, n - 1, 1080, thick: 1.8 * s, gaps: 0.25), flat(foamC))
      ..add(foam(wetLine, 0, n - 1, 1085, thick: 1.0 * s, gaps: 0.6, dy: -0.6 * s), flat(_alpha(foamC, 0.5)));
    for (var set = 0; set < 2; set++) {
      final breakers = Float32List(n);
      for (var k = 0; k < n; k++) {
        breakers[k] = shore[k] - (shore[k] - horizon) * (0.1 + 0.09 * set);
      }
      beach.add(foam(breakers, 0, indexOf(meet), 1090 + set * 3, thick: (2.2 - set * 0.6) * s, gaps: 0.5 + set * 0.1), flat(_alpha(foamC, 0.6 - set * 0.2)));
    }
    // The inner edge of the sand, where the grove begins: the beach swells
    // in the middle of its curve and narrows at both ends, a crescent.
    final back = Float32List(n);
    for (var k = 0; k < n; k++) {
      final u = _clamp01(xs[k] / meet);
      final wide = 0.7 + 1.5 * math.pow(math.sin(math.pi * _clamp01(u * 1.1)), 0.9) + 0.35 * (fbm(1086, wx[k] * 3, octaves: 2) - 0.5);
      back[k] = shore[k] + (shore[k] - horizon) * wide + 2 * s;
    }
    // Boats drawn up on the sand.
    if (!tiny) {
      final hull = Path();
      final band = Path();
      for (var i = 0; i < 2; i++) {
        final x = w * (0.4 + 0.11 * i + pick(1110, -0.03, 0.03, i));
        final top = crest(shore, x);
        final y = top + (crest(back, x) - top) * pick(1111, 0.3, 0.45, i);
        if (y > h - 4 * s) continue;
        final len = (y - horizon) * 0.28;
        boat(hull, band, x, y, len, i == 0 ? 1 : -1);
      }
      beach
        ..add(hull, flat(pal.accent(_hull, 0.75, lit: 0.2)))
        ..add(band, flat(pal.accent(_hullBand, 0.75, lit: 0.6)));
    }
    final lagoonX = meet - w * 0.08;
    final lagoonShore = crest(shore, lagoonX);
    tarn(0.72, lagoonX, lagoonShore + (crest(back, lagoonX) - lagoonShore) * 0.5, w * 0.1);

    // A coconut grove along the back of the beach, nearer palms taller.
    final grove = sheet(0.8);
    final groveC = pal.accent(_grove, 0.8, lit: 0.3);
    final edge = Float32List(n);
    for (var k = 0; k < n; k++) {
      edge[k] = back[k] - (back[k] - horizon) * 0.05;
    }
    final groveTop = highest(edge, 0, w);
    final shade = _mix(groveC, pal.ink, 0.3);
    final body = fade(groveTop, h, groveC, shade);
    // Sun catches the tops of the mango and cashew trees along the edge of
    // the grove, so it reads as trees and not as a dark wall.
    final litEdge = Float32List(n);
    for (var k = 0; k < n; k++) {
      litEdge[k] = edge[k] - 1.2 * s;
    }
    final groveLit = _mix(groveC, pal.accent(_scrub, 0.8, lit: 0.7), 0.55);
    grove
      ..add(canopy(edge, radius: 3 * s, stream: 1120, lift: 0.2), body)
      ..add(under(edge), body)
      ..add(canopy(litEdge, radius: 2.2 * s, stream: 1126, lift: -0.1, density: (double px) => _step(0.35, 0.6, noise(1127, px / (30 * s)))), fade(groveTop, h, groveLit, _alpha(groveLit, 0)));
    if (!tiny) {
      // Palms line the back of the beach, small by the headland and large
      // where the beach comes close.
      final trunks = Path();
      final fronds = Path();
      var x = meet - w * 0.03;
      var i = 0;
      while (x < w + pad && i < 40) {
        final foot = crest(back, x);
        final hgt = (math.min(foot, h + 20 * s) - horizon) * pick(1121, 0.3, 0.64, i);
        _palm(trunks, fronds, x, foot + hgt * 0.04, hgt, pick(1122, -0.3, 0.18, i), rnd(1123, i));
        // Palms stand in loose clumps with gaps between them.
        x += hgt * (rnd(1125, i) < 0.35 ? pick(1124, 0.12, 0.24, i) : pick(1124, 0.42, 0.9, i));
        i++;
      }
      final c = _mix(groveC, pal.ink, 0.35);
      grove
        ..add(trunks, flat(c))
        ..add(fronds, flat(c));
    }

    // The near ground: dry scrub on the red laterite of the Konkan plateau.
    final scrubC = _mix(pal.accent(_dune, 0.95, lit: 0.4), pal.accent(_scrub, 0.95, lit: 0.3), 0.5);
    foreground(
      knoll(1100, top: 0.8, low: 1.12),
      figureAt: 0.26,
      campAt: 0.5,
      stupaAt: 0.4,
      color: scrubC,
      ground: _mix(pal.accent(_lateriteDark, 1, lit: 0.25), pal.ridge(1), 0.35),
    );
  }
}
