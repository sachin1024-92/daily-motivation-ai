part of '../scenic.dart';

// Daylight colours of an Indian city: plastered walls in cream, sand, rose,
// grey, pale sage and white; terracotta tiles on the old houses; black tanks
// on the new ones; lit windows after dark; the greens of its parks.
const List<Color> _walls = <Color>[
  Color(0xFFEFE2C8),
  Color(0xFFE3B97E),
  Color(0xFFDDA68E),
  Color(0xFFCAC4B8),
  Color(0xFFBFC9AE),
  Color(0xFFF1ECE2),
];
const Color _roofTile = Color(0xFFA9553A);
const Color _domeDay = Color(0xFFF3EEE4);
const Color _tankDay = Color(0xFF3B3B3E);
const Color _windowLit = Color(0xFFF8CF73);
const Color _lampLit = Color(0xFFFFE2A0);
const Color _parkGreen = Color(0xFF4A7A45);
const Color _lawnGreen = Color(0xFF6F9A52);
const Color _gulmohar = Color(0xFFD9562F);

/// Paths of one row of buildings, gathered by paint so that a whole row is a
/// handful of fills.
class _Row {
  _Row(int walls) : faces = <Path>[for (var i = 0; i < walls; i++) Path()];

  final List<Path> faces;
  final Path sides = Path();
  final Path rims = Path();
  final Path tiles = Path();
  final Path tanks = Path();
  final Path recess = Path();
  final Path windowsOff = Path();
  final Path windowsOn = Path();
  final Path trees = Path();
  final Path domes = Path();
}

extension _City on _SceneBuilder {
  /// Whether the walls facing the viewer are lit: by day only. A low sun
  /// stands behind the town and leaves them in their own shade.
  bool get _frontLit => spec.time == ScenicTime.day;

  /// A row of buildings standing on [baseY] with roofs between [lowY] and
  /// [highY], drawn on [layer]. [detail] 0 is plain silhouettes, 1 adds
  /// roof clutter, 2 windows and balconies as well. Returns the skyline.
  Float32List cityRow(
    _Still layer, {
    required double baseY,
    required double lowY,
    required double highY,
    required double d,
    required int stream,
    required double minW,
    required double maxW,
    int detail = 2,
    double haze = 0,
    double treeShare = 0.12,
    double towerShare = 0.12,
    double oldShare = 0.14,
    double Function(double px)? keep,
  }) {
    final sky = level(h + 2);
    final row = _Row(_walls.length);
    final night = pal.isNight;
    final dusk = spec.time == ScenicTime.dusk;
    final relief = baseY - highY;
    // Where the tall buildings gather: one or two clusters per picture.
    final centre = pick(stream + 30, 0.3, 0.75);
    var x = -pad - rnd(stream) * maxW;
    var i = 0;
    while (x < w + pad) {
      final kindRoll = rnd(stream + 1, i);
      final cluster = math.exp(-math.pow((toWorld(x) - centre) / 0.28, 2)) * 0.6 + 0.4 * noise(stream + 2, toWorld(x) * 6);
      final t = _clamp01(0.1 + 0.75 * cluster + 0.35 * (rnd(stream + 3, i) - 0.5));
      var bw = pick(stream + 4, minW, maxW, i);
      var top = _lerp(lowY, highY, math.pow(t, 1.25).toDouble());
      final hold = keep == null ? 1.0 : keep(x + bw / 2);
      if (hold < 0.5) {
        x += bw * 0.6;
        i++;
        continue;
      }
      if (kindRoll < treeShare) {
        // Trees between the blocks: a few round crowns from the street.
        final r = math.max(1.2, math.min(bw * 0.42, relief * pick(stream + 5, 0.22, 0.34, i)));
        final count = 2 + (rnd(stream + 6, i) * 2).floor();
        for (var j = 0; j < count; j++) {
          final cx = x + bw * (j + 0.5) / count + pick(stream + 7, -0.15, 0.15, i * 4 + j) * r;
          final cr = r * pick(stream + 8, 0.75, 1.15, i * 4 + j);
          final cy = baseY - cr * pick(stream + 9, 0.7, 1.2, i * 4 + j);
          row.trees.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: cr));
          for (var k = indexOf(cx - cr); k <= indexOf(cx + cr); k++) {
            if (cy - cr < sky[k]) sky[k] = cy - cr * 0.8;
          }
        }
        x += bw;
        i++;
        continue;
      }
      final c = (i * 7 + (rnd(stream + 10, i) * _walls.length).floor()) % _walls.length;
      final tower = kindRoll < treeShare + towerShare;
      final old = !tower && kindRoll < treeShare + towerShare + oldShare;
      if (tower) {
        bw = math.max(minW, bw * 0.75);
        top = math.max(highY - relief * 0.35, baseY - (baseY - top) * pick(stream + 11, 1.25, 1.6, i));
      } else if (old) {
        top = baseY - (baseY - top) * pick(stream + 12, 0.45, 0.7, i);
        bw *= 1.15;
      }
      final x1 = x + bw;
      row.faces[c].addRect(Rect.fromLTRB(x, top, x1 + 0.3, baseY + 2));
      final side = bw * pick(stream + 13, 0.14, 0.26, i);
      row.sides.addRect(Rect.fromLTRB(x1 - side, top, x1 + 0.3, baseY + 2));
      var roofTop = top;
      final edge = math.max(0.5, 0.55 * fs);
      if (old) {
        // A tiled roof, hipped at both ends.
        final rh = math.min(bw * 0.34, (baseY - top) * 0.6);
        _poly(row.tiles, <double>[x - bw * 0.04, top + 0.4, x1 + bw * 0.04, top + 0.4, x1 - bw * 0.22, top - rh, x + bw * 0.22, top - rh]);
        roofTop = top - rh;
      } else {
        row.rims.addRect(Rect.fromLTRB(x, top, x1 - side, top + edge));
        if (tower && detail >= 1) {
          // A narrower crown and a mast.
          final cw = bw * pick(stream + 14, 0.45, 0.7, i);
          final ch = (baseY - top) * pick(stream + 15, 0.06, 0.1, i);
          final cx = x + (bw - side - cw) * 0.5;
          row.faces[c].addRect(Rect.fromLTRB(cx, top - ch, cx + cw, top + 0.5));
          row.sides.addRect(Rect.fromLTRB(cx + cw * 0.75, top - ch, cx + cw, top + 0.5));
          roofTop = top - ch;
          if (rnd(stream + 16, i) < 0.6) {
            final mx = cx + cw * 0.3;
            row.tanks.addRect(Rect.fromLTRB(mx - 0.3 * fs, roofTop - ch * 1.6, mx + 0.3 * fs, roofTop + 0.5));
            roofTop -= ch * 1.6;
          }
        } else if (detail >= 1 && !small) {
          final clutter = rnd(stream + 17, i);
          if (clutter < 0.35) {
            // A stair room, plastered like the block below.
            final rw = math.min(bw * 0.28, 6.5 * fs);
            final rx = x + bw * pick(stream + 18, 0.12, 0.5, i);
            row.faces[c].addRect(Rect.fromLTRB(rx, top - rw * 0.75, rx + rw, top + 0.5));
            row.rims.addRect(Rect.fromLTRB(rx, top - rw * 0.75, rx + rw, top - rw * 0.75 + edge));
            roofTop = top - rw * 0.75;
          } else if (clutter < 0.75) {
            // Black water tanks.
            final tw = math.max(1.2 * fs, math.min(bw * 0.1, 2.6 * fs));
            final tx = x + bw * pick(stream + 19, 0.1, 0.55, i);
            final th = tw * 0.95;
            row.tanks.addRRect(RRect.fromLTRBR(tx, top - th, tx + tw, top + 0.5, Radius.circular(tw * 0.3)));
            if (clutter < 0.55) {
              row.tanks.addRRect(RRect.fromLTRBR(tx + tw * 1.3, top - th, tx + tw * 2.3, top + 0.5, Radius.circular(tw * 0.3)));
            }
            roofTop = top - th;
          }
        }
      }
      if (detail >= 2 && !small) _windows(row, x, x1 - side, top, baseY, stream, i, tower: tower, old: old, night: night, dusk: dusk);
      for (var k = indexOf(x); k <= indexOf(x1); k++) {
        if (roofTop < sky[k]) sky[k] = roofTop;
      }
      // Now and then a lane between two blocks; otherwise they share a wall.
      // The overlap never eats a whole block, or a tiny picture would stall.
      x = x1 + (rnd(stream + 20, i) < 0.22 ? pick(stream + 21, 0.6, 2.2, i) * s : -math.min(0.3, bw * 0.25));
      i++;
    }
    _paintRow(layer, row, d, highY, baseY, haze, detail);
    return sky;
  }

  void _windows(
    _Row row,
    double x0,
    double x1,
    double top,
    double baseY,
    int stream,
    int i, {
    required bool tower,
    required bool old,
    required bool night,
    required bool dusk,
  }) {
    final gy = (tower ? 3.6 : 4.3) * fs;
    final balconies = !tower && !old && rnd(stream + 22, i) < 0.5;
    final litShare = night ? 0.45 : (dusk ? 0.25 : 0.0);
    var wy = top + gy * (old ? 0.55 : 0.65);
    var r = 0;
    while (wy < baseY - gy * 0.15) {
      if (balconies) {
        // Recessed balconies run the width of the face, floor after floor.
        row.recess.addRect(Rect.fromLTRB(x0 + 0.8 * fs, wy, x1 - 0.8 * fs, wy + gy * 0.42));
        if (litShare > 0) {
          var bx = x0 + 1.4 * fs;
          var c = 0;
          while (bx + 1.4 * fs < x1 - 1.0 * fs) {
            if (rnd(stream + 23, i * 4096 + r * 64 + c) < litShare) {
              row.windowsOn.addRect(Rect.fromLTWH(bx, wy + gy * 0.06, 1.4 * fs, gy * 0.32));
            }
            bx += 3.4 * fs;
            c++;
          }
        }
      } else {
        final ww = (tower ? 1.0 : 1.2) * fs;
        final wh = gy * 0.36;
        final gx = (tower ? 2.4 : 3.4) * fs;
        var wx0 = x0 + gx * 0.55;
        var c = 0;
        while (wx0 + ww < x1 - gx * 0.25) {
          final lit = rnd(stream + 24, i * 4096 + r * 64 + c) < litShare;
          (lit ? row.windowsOn : row.windowsOff).addRect(Rect.fromLTWH(wx0, wy, ww, wh));
          wx0 += gx;
          c++;
        }
      }
      wy += gy;
      r++;
    }
  }

  void _paintRow(_Still layer, _Row row, double d, double highY, double baseY, double haze, int detail) {
    final lit = _frontLit ? 0.65 : 0.2;
    // Backlit walls fall a step darker than the haze behind them, so that
    // a town against a low sun still reads as a town.
    final back = _frontLit ? 0.0 : -0.1 * (1 - haze) * (1 - haze);
    Color wall(Color c) => _tone(_mix(pal.accent(c, d, lit: lit), pal.haze, haze), dl: back);
    for (var c = 0; c < _walls.length; c++) {
      final colour = wall(_walls[c]);
      layer.add(row.faces[c], fade(highY, baseY, colour, _mix(colour, pal.haze, 0.2)));
    }
    final shade = _tone(wall(_walls[3]), dl: -0.12);
    layer
      ..add(row.sides, flat(_alpha(shade, 0.62)))
      ..add(row.tiles, flat(wall(_roofTile)))
      ..add(row.trees, flat(_mix(pal.accent(_parkGreen, d, lit: 0.3), pal.haze, haze)));
    if (detail >= 1) {
      // The lit edge of every parapet: white in the noon sun, a warm rim
      // against a low one.
      final rim = _frontLit ? _alpha(_mix(pal.light, wall(_walls[5]), 0.3), 0.8) : _alpha(pal.light, 0.55 * (1 - haze));
      layer
        ..add(row.rims, flat(rim))
        ..add(row.tanks, flat(_mix(pal.accent(_tankDay, d), pal.haze, 0.15 + haze)));
    }
    if (detail >= 2) {
      final recess = _alpha(_tone(wall(_walls[3]), dl: -0.18), pal.isNight ? 0.6 : 0.45);
      layer
        ..add(row.recess, flat(recess))
        ..add(row.windowsOff, flat(_alpha(_tone(wall(_walls[3]), dl: -0.16), pal.isNight ? 0.55 : 0.4)));
      if (pal.isNight || spec.time == ScenicTime.dusk) layer.add(row.windowsOn, flat(_windowLit));
    }
  }

  /// A white dome on a drum between two slim minarets, standing on [baseY]
  /// at pixel [x], [k] pixels tall. Returns its outline's top.
  double domed(_Still layer, double x, double baseY, double k, double d, {double haze = 0}) {
    final lit = pal.accent(_domeDay, d, lit: _frontLit ? 0.8 : 0.3);
    final c = _tone(_mix(lit, pal.haze, haze), dl: _frontLit ? 0 : -0.05);
    final shade = _tone(c, dl: -0.12);
    final body = Path();
    final dark = Path();
    final hall = k * 0.55;
    // The hall and the drum.
    body.addRect(Rect.fromLTRB(x - k * 0.42, baseY - hall * 0.62, x + k * 0.42, baseY + 2));
    body.addRect(Rect.fromLTRB(x - k * 0.22, baseY - hall, x + k * 0.22, baseY - hall * 0.6));
    dark.addRect(Rect.fromLTRB(x + k * 0.2, baseY - hall * 0.62, x + k * 0.42, baseY + 2));
    // The dome swells past the drum and draws to a point.
    final domeBase = baseY - hall;
    final r = k * 0.26;
    final dome = Path()
      ..moveTo(x - r * 0.86, domeBase + 0.4)
      ..cubicTo(x - r * 1.25, domeBase - r * 0.9, x - r * 0.3, domeBase - r * 1.45, x, domeBase - r * 1.75)
      ..cubicTo(x + r * 0.3, domeBase - r * 1.45, x + r * 1.25, domeBase - r * 0.9, x + r * 0.86, domeBase + 0.4)
      ..close();
    body.addPath(dome, Offset.zero);
    final finial = Path();
    _limb(finial, x, domeBase - r * 1.7, x, domeBase - r * 2.15, math.max(0.3, k * 0.012), math.max(0.25, k * 0.008));
    // Minarets with their small cupolas.
    for (final side in <double>[-1, 1]) {
      final mx = x + side * k * 0.4;
      final mw = math.max(0.8, k * 0.05);
      final mt = baseY - k * 1.0;
      body.addRect(Rect.fromLTRB(mx - mw, mt, mx + mw, baseY + 2));
      body.addOval(Rect.fromCenter(center: Offset(mx, mt), width: mw * 2.6, height: mw * 2.6));
      body.addRect(Rect.fromLTRB(mx - mw * 1.5, mt + k * 0.2, mx + mw * 1.5, mt + k * 0.2 + math.max(0.6, k * 0.025)));
      _limb(finial, mx, mt - mw, mx, mt - mw * 2.6, math.max(0.25, mw * 0.25), math.max(0.2, mw * 0.18));
      dark.addRect(Rect.fromLTRB(mx + mw * 0.2, mt + mw, mx + mw, baseY + 2));
    }
    layer
      ..add(body, flat(c))
      ..add(dark, flat(_alpha(shade, 0.85)))
      ..add(finial, flat(pal.accent(_gold, d, lit: 0.6)));
    return domeBase - r * 2.15;
  }

  /// A clock tower: a slim shaft, a clock stage and a pyramid cap.
  double clockTower(_Still layer, double x, double baseY, double k, double d, {double haze = 0}) {
    final wall = _tone(_mix(pal.accent(const Color(0xFFD9B68C), d, lit: _frontLit ? 0.7 : 0.25), pal.haze, haze), dl: _frontLit ? 0 : -0.05);
    final shade = _tone(wall, dl: -0.12);
    final half = k * 0.08;
    final stage = baseY - k * 0.78;
    final body = Path()
      ..addRect(Rect.fromLTRB(x - half, stage, x + half, baseY + 2))
      ..addRect(Rect.fromLTRB(x - half * 1.3, stage - half * 2.4, x + half * 1.3, stage + 0.5));
    _poly(body, <double>[x - half * 1.45, stage - half * 2.4, x + half * 1.45, stage - half * 2.4, x, baseY - k]);
    final dark = Path()
      ..addRect(Rect.fromLTRB(x + half * 0.3, stage, x + half, baseY + 2))
      ..addRect(Rect.fromLTRB(x + half * 0.45, stage - half * 2.4, x + half * 1.3, stage));
    _poly(dark, <double>[x, stage - half * 2.4, x + half * 1.45, stage - half * 2.4, x, baseY - k]);
    final face = Path()..addOval(Rect.fromCircle(center: Offset(x - half * 0.15, stage - half * 1.2), radius: half * 0.75));
    layer
      ..add(body, flat(wall))
      ..add(dark, flat(_alpha(shade, 0.8)))
      ..add(face, flat(pal.isNight || spec.time == ScenicTime.dusk ? _windowLit : _mix(pal.accent(_domeDay, d, lit: 0.6), pal.haze, haze)));
    return baseY - k;
  }

  /// An overhead water tank: a concrete shaft carrying a drum with a conical
  /// floor and a shallow domed roof, the tallest thing in most Indian
  /// neighbourhoods. Its right side is in shade.
  void waterTower(_Still layer, double x, double baseY, double topY, double d, {double haze = 0}) {
    final k = baseY - topY;
    final lit = _tone(_mix(pal.accent(const Color(0xFFDCD4C4), d, lit: _frontLit ? 0.65 : 0.2), pal.haze, haze), dl: _frontLit ? 0 : -0.05);
    final dark = _tone(lit, dl: -0.13);
    final col = k * 0.055;
    final half = k * 0.17;
    final domeY = topY + k * 0.07;
    final coneY = domeY + k * 0.14;
    final footY = coneY + k * 0.1;
    final split = half * 0.3;
    final body = Path();
    final shade = Path();
    _poly(body, <double>[x - col * 1.2, baseY + 2, x - col, footY, x + col, footY, x + col * 1.2, baseY + 2]);
    _poly(body, <double>[x - half, domeY, x + half, domeY, x + half, coneY, x + col * 1.3, footY, x - col * 1.3, footY, x - half, coneY]);
    final dome = <double>[];
    final domeShade = <double>[x + split, domeY + 0.5];
    const steps = 10;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final px = x - half + 2 * half * t;
      final py = domeY - (domeY - topY) * 4 * t * (1 - t);
      dome
        ..add(px)
        ..add(py);
      if (px >= x + split - 0.01) {
        domeShade
          ..add(px)
          ..add(py);
      }
    }
    dome
      ..add(x + half)
      ..add(domeY + 0.5)
      ..add(x - half)
      ..add(domeY + 0.5);
    _poly(body, dome);
    body.addRect(Rect.fromLTRB(x - col * 0.45, topY - k * 0.035, x + col * 0.45, topY + 0.5));
    _poly(shade, domeShade);
    _poly(shade, <double>[x + split, domeY, x + half, domeY, x + half, coneY, x + col * 1.3, footY, x + col * 0.3, footY, x + split, coneY]);
    _poly(shade, <double>[x + col * 0.3, footY, x + col, footY, x + col * 1.2, baseY + 2, x + col * 0.35, baseY + 2]);
    final seams = Path()
      ..addRect(Rect.fromLTRB(x - half, domeY, x + half, domeY + k * 0.012))
      ..addRect(Rect.fromLTRB(x - half, coneY - k * 0.012, x + half, coneY));
    layer
      ..add(body, flat(lit))
      ..add(shade, flat(dark))
      ..add(seams, flat(_alpha(dark, 0.8)));
  }

  /// A park tree: a short trunk under a round crown of a few lobes, lit on
  /// the side towards the light, the rain trees and banyans that shade
  /// Indian parks. Lobes go into [lit] and [dark], the trunk into [trunks].
  void parkTree(Path trunks, Path lit, Path dark, double x, double groundY, double height, double v) {
    final trunkTop = groundY - height * 0.5;
    _limb(trunks, x, groundY + 1, x + height * 0.05 * (v - 0.5), trunkTop, height * 0.05, height * 0.035);
    final r = height * (0.3 + 0.06 * v);
    final cy = groundY - height + r * 1.05;
    // The shaded mass first, a little lower and to the side away from the
    // light, then the lit lobes over it.
    dark
      ..addOval(Rect.fromCircle(center: Offset(x + r * 0.22, cy + r * 0.2), radius: r * 0.86))
      ..addOval(Rect.fromCircle(center: Offset(x - r * 0.6, cy + r * 0.32), radius: r * 0.6))
      ..addOval(Rect.fromCircle(center: Offset(x + r * 0.78, cy + r * 0.34), radius: r * 0.58));
    lit
      ..addOval(Rect.fromCircle(center: Offset(x - r * 0.24, cy - r * 0.12), radius: r * 0.7))
      ..addOval(Rect.fromCircle(center: Offset(x + r * 0.2, cy - r * 0.34), radius: r * 0.55))
      ..addOval(Rect.fromCircle(center: Offset(x - r * 0.66, cy + r * 0.12), radius: r * 0.42));
  }

  /// Lamp posts beside the park path; their lamps glow after dark. They
  /// stand a little behind the figures and are twice their height.
  void lamps(_Still layer, Float32List ys, List<double> at) {
    if (small) return;
    final posts = Path();
    final heads = Path();
    final glow = pal.isNight || spec.time == ScenicTime.dusk;
    for (final x in at) {
      final y = crest(ys, x) + 1.5 * fs;
      final hgt = 23 * fs * 1.9;
      _limb(posts, x, y + 1, x, y - hgt, 0.55 * fs, 0.4 * fs);
      _limb(posts, x, y - hgt, x + 3.4 * fs, y - hgt - 0.5 * fs, 0.4 * fs, 0.35 * fs);
      final lamp = Offset(x + 3.6 * fs, y - hgt + 0.9 * fs);
      heads.addOval(Rect.fromCenter(center: lamp, width: 2.6 * fs, height: 1.5 * fs));
      if (glow) {
        layer.add(
          Path()..addOval(Rect.fromCircle(center: lamp, radius: 12 * fs)),
          Paint()
            ..shader = ui.Gradient.radial(lamp, 12 * fs, <Color>[
              _alpha(_lampLit, 0.5),
              _alpha(_lampLit, 0),
            ]),
        );
      }
    }
    layer
      ..add(posts, flat(pal.ink))
      ..add(heads, flat(glow ? _lampLit : pal.ink));
  }

  void buildCity() {
    // Hills on the far side of town, one of them carrying a fort.
    final hillTop = yf(0.1);
    final hillBase = yf(0.52);
    final hillAt = 0.22 + pick(1601, -0.08, 0.08);
    final hills = blueRange(1600, hillTop, hillBase, peakAt: hillAt, peakW: 0.14, freq: 2.4);
    final hillSheet = sheet(0.02);
    // By day a hazy blue-green, a step darker than the plastered town in
    // front, so that the town stands out against them.
    final hillColor = pal.isDay ? const Color(0xFF8DAAB2) : pal.ridge(0.0);
    ridgeFill(hillSheet, hills, hillColor, haze: 0.35, reach: hillBase - hillTop);
    final fortX = toPx(hillAt);
    if (has(ScenicFeature.fort)) ledge(hills, fortX, 26 * fs);
    fort(hillSheet, hills, fortX, 0.0);

    // Three rows of town, farther ones smaller and paler.
    final farBase = yf(0.58);
    final midBase = yf(0.66);
    final nearBase = yf(0.75);
    final farSheet = sheet(0.1);
    final farSky = tiny
        ? level(h + 2)
        : cityRow(farSheet, baseY: farBase, lowY: yf(0.54), highY: yf(0.43), d: 0.1, stream: 1610, minW: 9 * s, maxW: 24 * s, detail: 0, haze: 0.5, treeShare: 0.1, towerShare: 0.05, oldShare: 0);
    final domeX = toPx(pick(1640, 0.5, 0.7));
    var landmarks = farSky;
    if (!small) {
      final domeTop = domed(farSheet, domeX, farBase, (farBase - yf(0.38)), 0.1, haze: 0.45);
      landmarks = envelope(<Float32List>[farSky, _spike(domeX, domeTop, (farBase - domeTop) * 0.5)]);
    }

    final midSheet = sheet(0.2);
    final midSky = cityRow(midSheet, baseY: midBase, lowY: yf(0.61), highY: yf(0.47), d: 0.2, stream: 1620, minW: 12 * s, maxW: 32 * s, detail: 1, haze: 0.26, towerShare: 0.08, oldShare: 0.1);
    final clockX = toPx(pick(1641, 0.08, 0.3));
    var clockTop = h + 2;
    if (!small) clockTop = clockTower(midSheet, clockX, midBase, (midBase - yf(0.38)), 0.2, haze: 0.22);
    final midTowerX = toPx(pick(1651, 0.8, 0.95));
    final midTowerTop = midBase - math.min(landH * 0.26, 54 * s);
    if (!small) waterTower(midSheet, midTowerX, midBase, midTowerTop, 0.2, haze: 0.22);

    final nearSheet = sheet(0.32);
    final templeX = toPx(pick(1652, 0.62, 0.78));
    final keepTemple = has(ScenicFeature.temple) ? clearings(<(double, double)>[(templeX, 20 * fs)]) : null;
    final nearSky = cityRow(nearSheet, baseY: nearBase, lowY: yf(0.69), highY: yf(0.52), d: 0.32, stream: 1630, minW: 15 * s, maxW: 40 * s, towerShare: 0.08, keep: keepTemple);
    final towerX = toPx(pick(1650, 0.34, 0.46));
    final towerTop = nearBase - math.min(landH * 0.36, 72 * s);
    waterTower(nearSheet, towerX, nearBase, towerTop, 0.32);
    temple(nearSheet, level(nearBase), templeX, 0.32, scale: 1.45);

    placeSun(envelope(<Float32List>[
      hills,
      landmarks,
      midSky,
      nearSky,
      _spike(towerX, towerTop, (nearBase - towerTop) * 0.2),
      if (!small) _spike(clockX, clockTop, 4 * s),
      if (!small) _spike(midTowerX, midTowerTop, (midBase - midTowerTop) * 0.2),
    ]));
    birds();
    if (has(ScenicFeature.mist)) {
      mist(0.15, yf(0.46), yf(0.6), strength: 0.75, stream: 1);
      mist(0.26, yf(0.56), yf(0.68), strength: 0.5, stream: 2);
    }

    // The park in front of the town: a lawn, a dense belt of trees along
    // its far edge that hides the streets, and single trees on the grass.
    final foreCrest = knoll(1690, top: 0.84, low: 1.08);
    final parkSheet = sheet(0.6);
    final green = pal.accent(_parkGreen, 0.6, lit: 0.3);
    final lawn = pal.accent(_lawnGreen, 0.7, lit: 0.4);
    final litGreen = _frontLit ? _tone(_mix(green, lawn, 0.35), dl: 0.04) : _mix(green, pal.light, 0.12 * pal.castAt(0.6));
    final beltY = yf(0.755);
    parkSheet.add(under(level(beltY)), fade(beltY, yf(0.95), _mix(green, lawn, 0.55), lawn));
    final belt = sample((double x) => 0.5 + 0.5 * fbm(1660, x * 4, octaves: 2), yf(0.7), yf(0.745));
    final beltPaint = flat(_mix(green, pal.haze, 0.16));
    parkSheet
      ..add(canopy(belt, radius: 5.5 * s, stream: 1661, lift: 0.3, squash: 1.15), beltPaint)
      ..add(between(belt, level(beltY + 1)), beltPaint)
      ..add(canopy(belt, radius: 4 * s, stream: 1662, lift: -0.1, squash: 1.2), flat(_mix(_mix(green, pal.haze, 0.16), litGreen, 0.5)));
    // A pond on the lawn, where the near ground leaves the most of it in
    // view; the single trees stand around it, not in it.
    var pondX = w * 0.55;
    if (has(ScenicFeature.lake)) {
      var low = -double.infinity;
      for (var i = 0; i <= 20; i++) {
        final x = _lerp(w * 0.25, w * 0.8, i / 20);
        if (crest(foreCrest, x) > low) {
          low = crest(foreCrest, x);
          pondX = x;
        }
      }
      tarn(0.61, pondX, yf(0.79), w * 0.36);
    }
    final treeSheet = sheet(0.62);
    if (!tiny) {
      final trunks = Path();
      final lit = Path();
      final dark = Path();
      final bloomLit = Path();
      final bloomDark = Path();
      // Single trees stand at different depths: the far ones first.
      final trees = <(double, double, double)>[];
      var x = -pad + rnd(1670) * 30 * s;
      var i = 0;
      while (x < w + pad) {
        final depth = rnd(1671, i);
        final hold = keepTemple == null ? 1.0 : keepTemple(x);
        final inPond = has(ScenicFeature.lake) && (x - pondX).abs() < w * 0.2 && depth > 0.15;
        if (hold > 0.5 && !inPond) trees.add((x, depth, rnd(1674, i)));
        x += 30 * s * pick(1675, 0.7, 1.4, i);
        i++;
      }
      trees.sort((a, b) => a.$2.compareTo(b.$2));
      final bloomAt = rnd(1676) < 0.7 && !pal.isNight ? (rnd(1677) * trees.length).floor() : -1;
      for (var j = 0; j < trees.length; j++) {
        final (tx, depth, v) = trees[j];
        final groundY = _lerp(yf(0.77), yf(0.84), depth);
        final hgt = _lerp(22, 34, depth) * s * (0.85 + 0.3 * v);
        final bloom = j == bloomAt;
        parkTree(trunks, bloom ? bloomLit : lit, bloom ? bloomDark : dark, tx, groundY, hgt, v);
      }
      final flame = pal.accent(_gulmohar, 0.7, lit: 0.5);
      treeSheet
        ..add(trunks, flat(_tone(green, dl: -0.12)))
        ..add(dark, flat(_tone(green, dl: -0.02)))
        ..add(lit, flat(litGreen))
        ..add(bloomDark, flat(_mix(flame, green, 0.45)))
        ..add(bloomLit, flat(flame));
    }
    if (has(ScenicFeature.mist)) mist(0.5, yf(0.7), yf(0.8), strength: 0.45, stream: 3);

    final fore = foreground(
      foreCrest,
      figureAt: 0.3,
      campAt: 0.6,
      stupaAt: 0.45,
      color: _mix(lawn, pal.ridge(1), 0.35),
    );
    final lampXs = <double>[w * 0.12, w * 0.5, w * 0.88];
    lamps(fore, sites.nearCrest!, <double>[
      for (final x in lampXs)
        if ((x - sites.figureX).abs() > 18 * fs &&
            (!has(ScenicFeature.tents) || (x - sites.campX).abs() > 30 * fs) &&
            (!has(ScenicFeature.lake) || (x - pondX).abs() > w * 0.2))
          x,
    ]);
  }

  /// A crest that is [h + 2] everywhere except a narrow spike of [half]
  /// pixels either side of [x] at height [top]: a landmark's place in a
  /// skyline.
  Float32List _spike(double x, double top, double half) {
    final ys = level(h + 2);
    for (var k = indexOf(x - half); k <= indexOf(x + half); k++) {
      ys[k] = top;
    }
    return ys;
  }
}
