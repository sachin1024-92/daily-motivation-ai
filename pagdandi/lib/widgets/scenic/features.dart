part of '../scenic.dart';

/// Places a biome offers to the optional features.
class _Sites {
  /// Crest of the nearest ridge and the sheet it is painted on.
  Float32List? nearCrest;
  _Still? nearSheet;

  /// Where on the nearest ridge a figure stands and a camp sits, as pixel x.
  double figureX = 0;
  double campX = 0;

  /// The shape the nearest ground took, and where on it a figure, a camp
  /// and a stupa find level footing, as fractions of the width. Null spots
  /// leave the choice to the biome.
  _Front front = _Front.knoll;
  (double, double, double)? spots;
}

/// Shapes the nearest ground can take. The seed picks one, so that the
/// figure, the camp and the path do not stand in the same place in every
/// picture.
enum _Front { knoll, saddle, rise, shelf }

// Daylight colours of the built things; each is graded for the hour.
const Color _stoneLit = Color(0xFFB9A486);
const Color _stoneDark = Color(0xFF8A775F);
const Color _limeLit = Color(0xFFF7F1E3);
const Color _limeDark = Color(0xFFCFC5B0);
const Color _gold = Color(0xFFE2A93B);
const Color _saffron = Color(0xFFE2702A);
const List<Color> _flagColors = <Color>[
  Color(0xFF3F6FAE),
  Color(0xFFF5F0E4),
  Color(0xFFC4472E),
  Color(0xFF4D8E58),
  Color(0xFFEDB631),
];
const List<(Color, Color)> _tentColors = <(Color, Color)>[
  (Color(0xFFD0603A), Color(0xFF93391F)),
  (Color(0xFFF0AE3A), Color(0xFFBE801F)),
  (Color(0xFFF1E8D3), Color(0xFFC8BA9B)),
];

extension _Features on _SceneBuilder {
  /// Size of built things and figures. They shrink with the picture, but not
  /// below the point where a thumbnail can still show them.
  double get fs => math.max(s, 0.46);

  // --- sky -----------------------------------------------------------------

  /// A few birds over the far ridges. They stay below the calm sky of tall
  /// formats.
  void birds() {
    if (!has(ScenicFeature.birds)) return;
    final count = tiny ? 2 : 5;
    final size = 6.2 * fs;
    final cx = w * pick(501, 0.56, 0.7);
    final cy = tall ? landTop + landH * 0.05 : math.max(h * 0.2, landTop + landH * 0.06);
    final list = <_Bird>[];
    // A loose V: each bird trails the leader a little lower and further back.
    const order = <(double, double)>[(0, 0), (-1.5, 0.75), (-2.9, 1.7), (-1.9, -0.9), (-4.1, -1.5)];
    for (var i = 0; i < count; i++) {
      final (ox, oy) = order[i];
      final k = size * pick(502, 0.72, 1.1, i);
      list.add(
        _Bird(
          cx + ox * size * 2.3 + pick(503, -1, 1, i) * size,
          cy + oy * size * 1.25 + pick(504, -1, 1, i) * size * 0.4,
          _birdShape(k),
          rnd(505, i),
        ),
      );
    }
    final reach = size * 12;
    land.add(
      _Flock(
        0.1,
        list,
        flat(_alpha(pal.ink, pal.isNight ? 0.55 : 0.82)),
        left: -pad - reach,
        span: w + 2 * pad + reach * 2,
        home: 0,
      ),
    );
  }

  // --- foreground ----------------------------------------------------------

  /// Paints a footpath along [centre], (x, y, half width) points from the
  /// near end to the far one. It fades out before the bottom edge, which
  /// stays one colour.
  void footpath(_Still layer, List<(double, double, double)> centre) {
    if (centre.length < 2) return;
    final left = <double>[];
    final right = <double>[];
    for (var i = 0; i < centre.length; i++) {
      final (x, y, half) = centre[i];
      final (ax, ay, _) = centre[math.max(0, i - 1)];
      final (bx, by, _) = centre[math.min(centre.length - 1, i + 1)];
      var dx = bx - ax;
      var dy = by - ay;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-6) {
        dx = 0;
        dy = -1;
      } else {
        dx /= len;
        dy /= len;
      }
      // Offsets go across the direction of travel, so legs that run
      // sideways keep their width.
      left
        ..add(x - dy * half)
        ..add(y + dx * half);
      right
        ..add(x + dy * half)
        ..add(y - dx * half);
    }
    final p = <double>[...left];
    for (var i = right.length - 2; i >= 0; i -= 2) {
      p
        ..add(right[i])
        ..add(right[i + 1]);
    }
    final path = Path();
    _poly(path, p);
    final c = pal.accent(const Color(0xFFE9D8B0), 1, lit: 0.5);
    layer.add(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h * 0.9),
          Offset(0, h * 0.985),
          <Color>[_alpha(c, 0.78), _alpha(c, 0)],
        ),
    );
  }

  /// Height on the slope under the crest at pixel [x]: [up] 0 is the bottom
  /// edge, 1 the crest itself.
  double _onSlope(Float32List ys, double x, double up) {
    final top = crest(ys, x);
    return top + (h - top) * (1 - up);
  }

  /// A path that comes up from the bottom edge at pixel [fromX] and bends
  /// once on its way to the crest at pixel [toX].
  List<(double, double, double)> swoosh(Float32List ys, double toX, double fromX, double sway) {
    const steps = 26;
    final out = <(double, double, double)>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      // Perspective: the path covers ground quickly near the crest.
      final up = 1 - math.pow(1 - t, 1.9).toDouble();
      final x = _lerp(fromX, toX, _smooth(t)) + math.sin(t * math.pi * 1.6 + 0.4) * (1 - t) * w * sway;
      out.add((x, _onSlope(ys, x, up), _lerp(7.5, 0.7, math.pow(t, 0.55).toDouble()) * fs));
    }
    return out;
  }

  /// A path that zigzags up a steep slope to the crest at pixel [toX]; the
  /// first leg starts out on [side] (-1 left, 1 right).
  List<(double, double, double)> switchback(Float32List ys, double toX, {required int legs, required double side}) {
    final reach = w * 0.14;
    // A zigzag with its corners rounded off: legs that run nearly straight,
    // joined by tight hairpins rather than sharp points.
    const bend = 0.8;
    final norm = math.asin(bend);
    final steps = 14 * legs;
    final out = <(double, double, double)>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      // Legs higher up are further away, so each climbs less of the picture
      // and reaches less far sideways.
      final up = 1 - math.pow(1 - t, 1.45).toDouble();
      final zig = math.asin(bend * math.cos(math.pi * legs * t)) / norm;
      final x = toX + side * reach * (1 - 0.7 * up) * (1 - t * t * t) * zig;
      out.add((x, _onSlope(ys, x, up), _lerp(6.2, 0.7, math.pow(up, 0.6).toDouble()) * fs));
    }
    return out;
  }

  /// A path that enters from the side edge ([side] -1 left, 1 right) low on
  /// the slope and climbs along under the crest to pixel [toX].
  List<(double, double, double)> traverse(Float32List ys, double toX, {required double side}) {
    final x0 = side < 0 ? -pad - 2 : w + pad + 2;
    const steps = 24;
    final out = <(double, double, double)>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = _lerp(x0, toX, t);
      // It wanders: up over a fold, down into the next, then the last pull
      // to the crest.
      final up = _lerp(0.28, 1, math.pow(t, 1.5).toDouble()) + 0.1 * math.sin(math.pi * 1.7 * t) * (1 - t);
      out.add((x, _onSlope(ys, x, up), _lerp(5.2, 0.7, math.pow(t, 0.8).toDouble()) * fs));
    }
    return out;
  }

  /// Where the hiker stands: on the figure spot, or a step back from it
  /// when the cyclist shares the ridge.
  double get _hikerX => sites.figureX - (has(ScenicFeature.cyclist) ? w * 0.07 : 0);

  /// Where the cyclist rides: on the figure spot, or a little ahead of the
  /// hiker.
  double get _cyclistX => sites.figureX + (has(ScenicFeature.hiker) ? w * 0.1 : 0);

  /// The hiker and the cyclist on the nearest ridge, on a sheet of their own
  /// so that they stand in front of everything else on it, prayer flags
  /// included.
  void figures() {
    final ys = sites.nearCrest;
    if (ys == null) return;
    final hiker = has(ScenicFeature.hiker);
    final cyclist = has(ScenicFeature.cyclist);
    if (!hiker && !cyclist) return;
    final layer = sheet(1);
    final ink = flat(pal.ink);
    if (hiker) {
      final x = _hikerX;
      final size = 23 * fs;
      final y = math.max(crest(ys, x - size * 0.14), crest(ys, x + size * 0.12)) + size * 0.015;
      final path = Path();
      _hiker(_Pen(path, x, y, size));
      layer.add(path, ink);
    }
    if (cyclist) {
      final x = _cyclistX;
      final size = 23 * fs;
      final y0 = crest(ys, x - size * 0.33);
      final y1 = crest(ys, x + size * 0.35);
      // Past a gentle grade a tilted rider reads as a fall, not a climb.
      final angle = math.atan2(y1 - y0, size * 0.68).clamp(-0.2, 0.2);
      final path = Path();
      final rings = Path()..fillType = PathFillType.evenOdd;
      // Origin under the bike's middle, on the line through both wheel feet.
      _cyclist(_Pen(path, x, (y0 + y1) / 2 + size * 0.01, size, angle: angle), rings);
      layer
        ..add(rings, ink)
        ..add(path, ink);
    }
  }

  /// Two or three small tents on the nearest ridge.
  void tents() {
    if (!has(ScenicFeature.tents)) return;
    final ys = sites.nearCrest;
    final layer = sites.nearSheet;
    if (ys == null || layer == null) return;
    final count = tiny ? 2 : 3;
    final size = 15 * fs;
    final night = pal.isNight || spec.time == ScenicTime.dusk;
    for (var i = 0; i < count; i++) {
      // Back to front: the middle tent is nearest and largest.
      final slot = const <int>[0, 2, 1][i];
      final k = size * const <double>[0.82, 1.0, 0.74][slot];
      final x = sites.campX + (slot - 1) * size * 1.18;
      final y = crest(ys, x) + k * 0.05;
      final (lit, dark) = _tentColors[slot % _tentColors.length];
      final glowing = night && slot == 1;
      final litC = glowing ? const Color(0xFFF8CE7A) : pal.accent(lit, 1, lit: 0.85);
      final darkC = glowing ? const Color(0xFFD9953F) : pal.accent(dark, 1, lit: 0.45);
      if (glowing && !tiny) {
        final centre = Offset(x, y - k * 0.25);
        layer.add(
          Path()..addOval(Rect.fromCircle(center: centre, radius: k * 1.6)),
          Paint()
            ..shader = ui.Gradient.radial(centre, k * 1.6, <Color>[
              const Color(0x66F8CE7A),
              const Color(0x00F8CE7A),
            ]),
        );
      }
      final body = Path();
      final side = Path();
      final door = Path();
      final pen = _Pen(body, x, y, k);
      pen.poly(<double>[-0.52, 0, -0.1, -0.62, 0.16, 0]);
      _Pen(side, x, y, k).poly(<double>[-0.1, -0.62, 0.52, 0, 0.16, 0]);
      _Pen(door, x, y, k).poly(<double>[-0.27, 0, -0.14, -0.33, -0.02, 0]);
      layer
        ..add(side, flat(darkC))
        ..add(body, flat(litC))
        ..add(door, flat(glowing ? const Color(0xFF8A4A1E) : _mix(darkC, pal.ink, 0.55)));
    }
  }

  /// A sagging string of five-colour flags across the foreground, from
  /// ([fromX], [fromY]) up to an anchor beyond the right edge.
  void prayerFlags({required double fromX, required double fromY, bool pole = true}) {
    if (!has(ScenicFeature.prayerFlags)) return;
    final layer = _Still(1);
    final size = fs * (tiny ? 0.8 : 1);
    final x1 = w + pad + 4;
    final y1 = math.max(fromY - h * (tall ? 0.07 : 0.2), landTop + landH * 0.04);
    final sag = (x1 - fromX) * 0.13;
    final cx = _lerp(fromX, x1, 0.46);
    final cy = (fromY + y1) / 2 + sag * 2;
    double bx(double t) => (1 - t) * (1 - t) * fromX + 2 * (1 - t) * t * cx + t * t * x1;
    double by(double t) => (1 - t) * (1 - t) * fromY + 2 * (1 - t) * t * cy + t * t * y1;
    if (pole) {
      final stick = Path();
      final ground = sites.nearCrest == null ? fromY + 24 * size : crest(sites.nearCrest!, fromX) + 2;
      _limb(stick, fromX, fromY - 1.5 * size, fromX - 0.5 * size, ground, 0.5 * size, 0.7 * size);
      layer.add(stick, flat(pal.ink));
    }
    layer.add(
      Path()
        ..moveTo(fromX, fromY)
        ..quadraticBezierTo(cx, cy, x1, y1),
      Paint()
        ..color = _alpha(pal.ink, 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, 0.6 * size),
    );
    final fw = 5.4 * size;
    final fh = 6.8 * size;
    final length = (x1 - fromX) * 1.05;
    final count = (length / (fw * 1.32)).floor();
    final paths = <Path>[for (final _ in _flagColors) Path()];
    for (var i = 0; i < count; i++) {
      final t0 = (i + 0.35) / count;
      final t1 = t0 + fw / length;
      final ax = bx(t0);
      final ay = by(t0);
      final ex = bx(t1);
      final ey = by(t1);
      // Flags hang straight down and flick slightly with the breeze.
      final flick = pick(520, -0.9, 0.9, i) * size;
      _poly(paths[i % paths.length], <double>[ax, ay, ex, ey, ex + flick, ey + fh, ax + flick, ay + fh]);
    }
    for (var i = 0; i < paths.length; i++) {
      layer.add(paths[i], flat(_alpha(pal.accent(_flagColors[i], 1, lit: 0.75), 0.96)));
    }
    land.add(layer);
  }

  // --- built things on ridges ----------------------------------------------

  /// A crenellated wall with a round bastion along a ridge top, centred on
  /// pixel [x] and [length] pixels long. Drawn behind [layer]'s own ridge so
  /// that the ground hides its footing.
  void fort(_Still layer, Float32List ys, double x, double d, {double? length}) {
    if (!has(ScenicFeature.fort)) return;
    final k = fs;
    final wallH = 5.6 * k;
    final merlon = 2.3 * k;
    final gap = 1.7 * k;
    final tooth = 1.7 * k;
    final len = length ?? 86 * k;
    final x0 = x - len * 0.5;
    final x1 = x + len * 0.5;
    final lit = pal.accent(_stoneLit, d, lit: 0.6);
    final dark = pal.accent(_stoneDark, d, lit: 0.2);

    final wall = <double>[];
    var cx = x0;
    var up = true;
    wall
      ..add(cx)
      ..add(crest(ys, cx) + 3);
    while (cx < x1) {
      final step = up ? merlon : gap;
      final nx = math.min(cx + step, x1);
      final top = up ? wallH + tooth : wallH;
      wall
        ..add(cx)
        ..add(crest(ys, cx) - top)
        ..add(nx)
        ..add(crest(ys, nx) - top);
      cx = nx;
      up = !up;
    }
    wall
      ..add(x1)
      ..add(crest(ys, x1) + 3);
    final wallPath = Path();
    _poly(wallPath, wall);

    // Round bastion: a drum that widens towards its foot, lit on one side.
    void drum(double bx, double bw, double bh, Path litPath, Path darkPath) {
      final foot = crest(ys, bx) + 3;
      final top = math.min(crest(ys, bx - bw / 2), crest(ys, bx + bw / 2)) - bh;
      final outline = <double>[bx - bw * 0.56, foot, bx - bw * 0.5, top];
      var tx = bx - bw * 0.5;
      var teeth = true;
      while (tx < bx + bw * 0.5 - 0.01) {
        final nx = math.min(tx + (teeth ? merlon : gap), bx + bw * 0.5);
        final ty = teeth ? top - tooth : top;
        outline
          ..add(tx)
          ..add(ty)
          ..add(nx)
          ..add(ty);
        tx = nx;
        teeth = !teeth;
      }
      outline
        ..add(bx + bw * 0.5)
        ..add(top)
        ..add(bx + bw * 0.56)
        ..add(foot);
      _poly(litPath, outline);
      _poly(darkPath, <double>[
        bx + bw * 0.12, top + 0.4, bx + bw * 0.5, top + 0.4, bx + bw * 0.56, foot, bx + bw * 0.16, foot,
      ]);
    }

    final litPath = Path();
    final darkPath = Path();
    drum(x + len * 0.2, 11.5 * k, 11.5 * k, litPath, darkPath);
    drum(x0 + 2.5 * k, 6.5 * k, 8.5 * k, litPath, darkPath);
    layer.fills
      ..insert(0, _Fill(darkPath, flat(dark)))
      ..insert(0, _Fill(litPath, flat(lit)))
      ..insert(0, _Fill(wallPath, flat(_mix(lit, dark, 0.45))));
  }

  /// A shikhara spire with its hall and a pennant, standing on a crest.
  void temple(_Still layer, Float32List ys, double x, double d, {double scale = 1}) {
    if (!has(ScenicFeature.temple)) return;
    // A temple on a far hill is smaller than one on the ridge in front.
    final k = 30 * fs * scale * (0.45 + 0.55 * _clamp01(d));
    final y = math.max(crest(ys, x - k * 0.5), crest(ys, x + k * 0.3)) + k * 0.03;
    final lit = pal.accent(const Color(0xFFE6D6B8), d, lit: 0.7);
    final dark = pal.accent(const Color(0xFFB7A283), d, lit: 0.25);
    final body = Path();
    final shade = Path();
    final pen = _Pen(body, x, y, k);
    // Plinth, hall with its low roof, sanctum.
    pen
      ..poly(<double>[-0.72, 0, 0.3, 0, 0.3, -0.07, -0.72, -0.07])
      ..poly(<double>[-0.66, -0.07, -0.24, -0.07, -0.24, -0.3, -0.66, -0.3])
      ..poly(<double>[-0.71, -0.3, -0.45, -0.46, -0.19, -0.3])
      ..poly(<double>[-0.23, -0.07, 0.23, -0.07, 0.23, -0.36, -0.23, -0.36]);
    // The curved tower.
    final tower = Path()
      ..moveTo(pen.x(-0.23, -0.36), pen.y(-0.23, -0.36))
      ..quadraticBezierTo(pen.x(-0.21, -0.68), pen.y(-0.21, -0.68), pen.x(-0.065, -0.86), pen.y(-0.065, -0.86))
      ..lineTo(pen.x(0.065, -0.86), pen.y(0.065, -0.86))
      ..quadraticBezierTo(pen.x(0.21, -0.68), pen.y(0.21, -0.68), pen.x(0.23, -0.36), pen.y(0.23, -0.36))
      ..close();
    body
      ..addPath(tower, Offset.zero)
      ..addOval(Rect.fromCenter(center: Offset(pen.x(0, -0.885), pen.y(0, -0.885)), width: 0.2 * k, height: 0.075 * k));
    pen
      ..dot(0, -0.935, 0.032)
      ..limb(0, -0.93, 0, -1.2, 0.009);
    // Shaded side of tower and sanctum.
    final shadePen = _Pen(shade, x, y, k);
    final towerShade = Path()
      ..moveTo(shadePen.x(0.05, -0.36), shadePen.y(0.05, -0.36))
      ..quadraticBezierTo(shadePen.x(0.06, -0.7), shadePen.y(0.06, -0.7), shadePen.x(0.02, -0.86), shadePen.y(0.02, -0.86))
      ..lineTo(shadePen.x(0.065, -0.86), shadePen.y(0.065, -0.86))
      ..quadraticBezierTo(shadePen.x(0.21, -0.68), shadePen.y(0.21, -0.68), shadePen.x(0.23, -0.36), shadePen.y(0.23, -0.36))
      ..close();
    shade.addPath(towerShade, Offset.zero);
    shadePen
      ..poly(<double>[0.05, -0.07, 0.23, -0.07, 0.23, -0.36, 0.05, -0.36])
      ..poly(<double>[-0.45, -0.46, -0.19, -0.3, -0.4, -0.3])
      ..poly(<double>[-0.52, -0.07, -0.42, -0.07, -0.42, -0.2, -0.47, -0.235, -0.52, -0.2]);
    final flag = Path();
    _Pen(flag, x, y, k).poly(<double>[0, -1.2, 0.19, -1.15, 0, -1.09]);
    layer
      ..add(body, flat(lit))
      ..add(shade, flat(dark))
      ..add(flag, flat(pal.accent(_saffron, d, lit: 0.9)));
  }

  /// A whitewashed chorten standing on a crest.
  void stupa(_Still layer, Float32List ys, double x, double d, {double scale = 1}) {
    if (!has(ScenicFeature.stupa)) return;
    final k = 17 * fs * scale;
    final y = math.max(crest(ys, x - k * 0.5), crest(ys, x + k * 0.5)) + k * 0.04;
    final lit = pal.accent(_limeLit, d, lit: 0.85);
    final dark = pal.accent(_limeDark, d, lit: 0.35);
    final body = Path();
    final shade = Path();
    final spire = Path();
    final pen = _Pen(body, x, y, k);
    pen
      ..poly(<double>[-0.5, 0, 0.5, 0, 0.5, -0.14, -0.5, -0.14])
      ..poly(<double>[-0.41, -0.14, 0.41, -0.14, 0.41, -0.27, -0.41, -0.27])
      ..poly(<double>[-0.32, -0.27, 0.32, -0.27, 0.32, -0.4, -0.32, -0.4])
      ..poly(<double>[-0.11, -0.8, 0.11, -0.8, 0.11, -0.92, -0.11, -0.92]);
    // The vase: narrow at its foot, swelling to rounded shoulders.
    body.addPath(
      Path()
        ..moveTo(pen.x(-0.22, -0.4), pen.y(-0.22, -0.4))
        ..cubicTo(pen.x(-0.4, -0.58), pen.y(-0.4, -0.58), pen.x(-0.36, -0.82), pen.y(-0.36, -0.82), pen.x(0, -0.82), pen.y(0, -0.82))
        ..cubicTo(pen.x(0.36, -0.82), pen.y(0.36, -0.82), pen.x(0.4, -0.58), pen.y(0.4, -0.58), pen.x(0.22, -0.4), pen.y(0.22, -0.4))
        ..close(),
      Offset.zero,
    );
    final sp = _Pen(shade, x, y, k);
    sp
      ..poly(<double>[0.14, 0, 0.5, 0, 0.5, -0.14, 0.14, -0.14])
      ..poly(<double>[0.12, -0.14, 0.41, -0.14, 0.41, -0.27, 0.12, -0.27])
      ..poly(<double>[0.1, -0.27, 0.32, -0.27, 0.32, -0.4, 0.1, -0.4])
      ..poly(<double>[0.03, -0.8, 0.11, -0.8, 0.11, -0.92, 0.03, -0.92]);
    shade.addPath(
      Path()
        ..moveTo(sp.x(0.07, -0.4), sp.y(0.07, -0.4))
        ..cubicTo(sp.x(0.14, -0.58), sp.y(0.14, -0.58), sp.x(0.12, -0.8), sp.y(0.12, -0.8), sp.x(0.04, -0.82), sp.y(0.04, -0.82))
        ..cubicTo(sp.x(0.36, -0.82), sp.y(0.36, -0.82), sp.x(0.4, -0.58), sp.y(0.4, -0.58), sp.x(0.22, -0.4), sp.y(0.22, -0.4))
        ..close(),
      Offset.zero,
    );
    _Pen(spire, x, y, k)
      ..poly(<double>[-0.075, -0.92, 0.075, -0.92, 0.022, -1.4, -0.022, -1.4])
      ..dot(0, -1.45, 0.045);
    layer
      ..add(body, flat(lit))
      ..add(shade, flat(dark))
      ..add(spire, flat(pal.accent(_gold, d, lit: 0.9)));
  }

  // --- water ---------------------------------------------------------------

  /// One to three thin falls on [layer], from [top] to [foot] at pixel [x],
  /// with a dark rock face behind them and a little mist where they land.
  void waterfall(_Still layer, double x, double top, double foot, double d, {Color? rock}) {
    if (!has(ScenicFeature.waterfall)) return;
    final k = fs;
    final drop = foot - top;
    if (drop < 4 * k) return;
    final water = pal.accent(const Color(0xFFF8FAF6), d, lit: 0.95);
    if (rock != null) {
      // A ragged face, widest at its foot.
      final face = <double>[];
      final half = math.max(7.5 * k, drop * 0.2);
      const cuts = 7;
      for (var i = 0; i <= cuts; i++) {
        final t = i / cuts;
        face
          ..add(x - half * (0.55 + 0.5 * t) + pick(535, -1, 1, i) * k)
          ..add(top - 1.5 * k + (drop + 3 * k) * t);
      }
      for (var i = cuts; i >= 0; i--) {
        final t = i / cuts;
        face
          ..add(x + half * (0.6 + 0.55 * t) + pick(536, -1, 1, i) * k)
          ..add(top - 1.5 * k + (drop + 3 * k) * t);
      }
      final facePath = Path();
      _poly(facePath, face);
      layer.add(facePath, fade(top, foot, rock, _alpha(rock, 0.25)));
    }
    final path = Path();
    final count = tiny ? 1 : (rnd(531) < 0.45 ? 3 : 2);
    for (var i = 0; i < count; i++) {
      final fx = x + (i - (count - 1) / 2) * 5.2 * k + pick(532, -1, 1, i) * k;
      final t0 = top + drop * (i == 0 ? 0 : pick(533, 0.08, 0.26, i));
      final t1 = foot - drop * (i == 0 ? 0 : pick(534, 0, 0.12, i));
      final half = (i == 0 ? 1.25 : 0.8) * k;
      // A fall is narrow at the lip and spreads as it drops.
      _poly(path, <double>[
        fx - half * 0.55, t0, fx + half * 0.55, t0, fx + half * 1.6, t1, fx - half * 1.6, t1,
      ]);
    }
    layer.add(path, flat(_alpha(water, 0.95)));
    if (!tiny) {
      final centre = Offset(x, foot);
      final r = math.max(drop * 0.34, 7 * k);
      layer.add(
        Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
        Paint()
          ..shader = ui.Gradient.radial(centre, r, <Color>[_alpha(water, 0.75), _alpha(water, 0)]),
      );
    }
  }

  /// Places a lake in a hollow of the ridge [front], where the most of it
  /// shows between the ridge behind it ([back]) and the foreground
  /// ([fore]), between pixels [from] and [to]. Unless [sink] is false the
  /// ridge dips there so that the water shows. The lake is painted at depth
  /// [d]: call this after
  /// painting [back] and before painting [front]. Returns the lake's pixel
  /// x, or null when the picture has no lake.
  double? hollowLake(
    double d,
    Float32List back,
    Float32List front,
    Float32List fore, {
    required double from,
    required double to,
    required double width,
    bool sink = true,
  }) {
    if (!has(ScenicFeature.lake)) return null;
    final depth = _tarnDepth(width);
    var best = (from + to) / 2;
    var room = -double.infinity;
    void search(double a, double b) {
      for (var i = 0; i <= 24; i++) {
        final x = _lerp(a, b, i / 24);
        final y = crest(front, x);
        final r = math.min(crest(fore, x) - y, y - crest(back, x));
        if (r > room) {
          room = r;
          best = x;
        }
      }
    }

    search(from, to);
    // In a thumbnail the foreground can cover the whole hollow and leave a
    // sliver of water that no one would call a lake; then any clear stretch
    // of the ridge inside the frame will do.
    final edge = width * 0.5 + w * 0.02;
    if (room < depth * 1.5 && edge < w - edge) search(edge, w - edge);
    final dip = sink ? math.min(landH * 0.06, math.max(0.0, room * 0.5)) : 0.0;
    for (var k = 0; k < n && dip > 0; k++) {
      final t = (xs[k] - best) / (width * 0.75);
      if (t.abs() < 1) front[k] += dip * math.pow(1 - t * t, 2);
    }
    tarn(d, best, crest(front, best) - depth * 0.55, width);
    return best;
  }

  /// Depth of a tarn [width] wide. A thumbnail gets a rounder one, since a
  /// lens of water a few pixels thin reads as a line and not as a lake.
  double _tarnDepth(double width) => math.max(width * (small ? 0.22 : 0.14), 3.0);

  /// A small sheet of still water at [y], [width] wide around pixel [x]. The
  /// next ridge is expected to overlap its near shore.
  void tarn(double d, double x, double y, double width) {
    if (!has(ScenicFeature.lake)) return;
    final layer = sheet(d);
    final half = width / 2;
    final depth = _tarnDepth(width);
    final path = Path()
      ..moveTo(x - half, y)
      ..quadraticBezierTo(x - half * 0.4, y - depth * 0.28, x, y - depth * 0.22)
      ..quadraticBezierTo(x + half * 0.5, y - depth * 0.3, x + half, y + depth * 0.1)
      ..quadraticBezierTo(x + half * 0.7, y + depth, x, y + depth * 1.05)
      ..quadraticBezierTo(x - half * 0.7, y + depth, x - half, y)
      ..close();
    // Pale with the sky it mirrors at the far shore, deepening to its own
    // blue near the viewer, so that it reads as water even under a pale
    // horizon.
    final water = pal.accent(const Color(0xFF3F7F95), d, lit: 0.3);
    final far = _mix(pal.skyAt(0.7), water, 0.4);
    final near = _mix(pal.skyAt(0.15), water, 0.78);
    layer.add(path, fade(y - depth * 0.3, y + depth, far, near));
    if (!tiny) {
      // A bright edge where the far shore meets the water.
      final rim = Path()
        ..moveTo(x - half, y)
        ..quadraticBezierTo(x - half * 0.4, y - depth * 0.28, x, y - depth * 0.22)
        ..quadraticBezierTo(x + half * 0.5, y - depth * 0.3, x + half, y + depth * 0.1);
      layer.add(
        rim,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.6, 0.8 * fs)
          ..color = _alpha(_mix(pal.skyAt(1), pal.disc, 0.3), 0.75),
      );
    }
    if (!small) {
      final ripples = Path();
      for (var i = 0; i < 3; i++) {
        final ry = y + depth * (0.18 + 0.24 * i);
        final rw = half * pick(541, 0.25, 0.5, i);
        final rx = x + pick(542, -0.4, 0.4, i) * half;
        ripples.addRRect(
          RRect.fromLTRBR(rx - rw, ry - 0.45 * fs, rx + rw, ry + 0.45 * fs, Radius.circular(fs)),
        );
      }
      layer.add(ripples, flat(_alpha(pal.skyAt(1), 0.55)));
    }
  }

  // --- trees and the foreground --------------------------------------------

  /// Flattens a crest into a small ledge around pixel [x] so that something
  /// can stand there.
  void ledge(Float32List ys, double x, double half) {
    final level = crest(ys, x);
    for (var k = 0; k < n; k++) {
      final dist = (xs[k] - x).abs() / half;
      if (dist >= 2) continue;
      final hold = dist <= 1 ? 1.0 : 1 - _smooth(dist - 1);
      ys[k] = _lerp(ys[k], level, hold * 0.92);
    }
  }

  /// A few tall conifers at the right edge of the foreground, and a smaller
  /// one at the left, framing the view.
  void bigPines(_Still layer, Float32List ys) {
    // The cold desert grows poplars by its streams instead; see desert.
    if (!has(ScenicFeature.pines) || tiny || spec.biome == ScenicBiome.desert) return;
    final path = Path();
    final base = math.min(landH * 0.62, 96 * s);
    const spots = <(double, double)>[(0.985, 1.0), (0.905, 0.74), (0.955, 0.52), (0.012, 0.6), (0.075, 0.4)];
    for (var i = 0; i < spots.length; i++) {
      final (fx, fh) = spots[i];
      final x = w * (fx + pick(551, -0.012, 0.012, i));
      final hgt = base * fh * pick(552, 0.9, 1.08, i);
      _conifer(
        path,
        x,
        math.min(crest(ys, x) + hgt * 0.1, h + hgt * 0.2),
        hgt,
        hgt * 0.2,
        tiers: hgt > 40 ? 8 : 6,
        v: rnd(553, i),
      );
    }
    layer.add(path, flat(_mix(pal.ridge(1), pal.ink, 0.45)));
  }

  /// Coconut palms leaning in from the edges of the foreground.
  void palms(_Still layer, Float32List ys) {
    // Palms have no place in the high mountains or the cold desert.
    if (!has(ScenicFeature.palms) || spec.biome == ScenicBiome.himalaya || spec.biome == ScenicBiome.desert) return;
    final trunks = Path();
    final fronds = Path();
    final base = math.min(landH * 0.72, 104 * s);
    final spots = tiny
        ? const <(double, double, double)>[(0.86, 1.0, -0.16)]
        : const <(double, double, double)>[(0.9, 1.0, -0.2), (0.985, 0.74, -0.1), (0.045, 0.66, 0.2)];
    for (var i = 0; i < spots.length; i++) {
      final (fx, fh, lean) = spots[i];
      final x = w * (fx + pick(561, -0.015, 0.015, i));
      final hgt = base * fh * pick(562, 0.92, 1.06, i);
      _palm(trunks, fronds, x, math.min(crest(ys, x), h) + hgt * 0.04, hgt, lean, rnd(563, i));
    }
    final c = _mix(pal.ridge(1), pal.ink, 0.5);
    layer
      ..add(trunks, flat(c))
      ..add(fronds, flat(c));
  }

  /// Tree density that drops to nothing around the given (pixel x, half
  /// width) zones.
  double Function(double) clearings(List<(double, double)> zones) => (double px) {
    var keep = 1.0;
    for (final (x, half) in zones) {
      keep *= _step(half * 0.75, half * 1.2, (px - x).abs());
    }
    return keep;
  };

  /// The pixel x between [x0] and [x1] where [upper] shows the most height
  /// above [lower].
  double widestGap(Float32List upper, Float32List lower, double x0, double x1) {
    var best = x0;
    var gap = -double.infinity;
    for (var i = 0; i <= 24; i++) {
      final x = _lerp(x0, x1, i / 24);
      final g = crest(lower, x) - crest(upper, x);
      if (g > gap) {
        gap = g;
        best = x;
      }
    }
    return best;
  }

  /// Paints the nearest slope and everything that lives on it. Positions are
  /// fractions of the width.
  _Still foreground(
    Float32List ys, {
    required double figureAt,
    required double campAt,
    required double stupaAt,
    bool path = true,
    bool grassy = true,
    Color? color,
    Color? ground,
  }) {
    final (figureSpot, campSpot, stupaSpot) = sites.spots ?? (figureAt, campAt, stupaAt);
    sites
      ..figureX = w * figureSpot
      ..campX = w * campSpot;
    // Each figure gets level footing of its own; side by side they stand
    // too far apart to share one.
    final footing = <(double, double)>[
      if (has(ScenicFeature.hiker)) (_hikerX, 13 * fs),
      if (has(ScenicFeature.cyclist)) (_cyclistX, 15 * fs),
    ];
    for (final (x, half) in footing) {
      ledge(ys, x, half);
    }
    if (has(ScenicFeature.tents)) ledge(ys, sites.campX, 20 * fs);
    final stupaX = w * stupaSpot;
    if (has(ScenicFeature.stupa)) ledge(ys, stupaX, 10 * fs);

    final layer = sheet(1);
    final top = highest(ys, 0, w);
    final c = color ?? _mix(pal.ridge(1), pal.ridge(0.75), 0.45);
    final paint = fade(top, top + (h - top) * 0.6, c, ground ?? pal.ground);
    layer.add(under(ys), paint);
    if (grassy && !small) {
      final bare = footing.isEmpty ? <(double, double)>[(sites.figureX, 14 * fs)] : <(double, double)>[for (final (x, half) in footing) (x, half + fs)];
      layer.add(grass(ys, height: 3.2 * s, stream: 570, density: clearings(bare)), paint);
    }
    sites
      ..nearCrest = ys
      ..nearSheet = layer;
    if (path && !tiny) {
      final way = route(ys);
      if (way != null) footpath(layer, way);
    }
    bigPines(layer, ys);
    palms(layer, ys);
    stupa(layer, ys, stupaX, 1);
    tents();
    if (has(ScenicFeature.prayerFlags)) {
      final withStupa = has(ScenicFeature.stupa);
      final rise = withStupa ? 17 * fs * 1.42 : 27 * fs;
      prayerFlags(fromX: stupaX, fromY: crest(ys, stupaX) - rise, pole: !withStupa);
    }
    figures();
    return layer;
  }

  /// The way up to the figure: a path that suits the shape of the ground,
  /// or none at all on some seeds.
  List<(double, double, double)>? route(Float32List ys) {
    final roll = rnd(580);
    final toX = sites.figureX;
    final v = toX / w;
    switch (sites.front) {
      case _Front.knoll:
        if (roll < 0.55) {
          return swoosh(ys, toX, w * pick(581, 0.5, 0.68), pick(582, 0.05, 0.1) * (rnd(583) < 0.7 ? 1 : -1));
        }
        return roll < 0.82 ? switchback(ys, toX, legs: 3, side: 1) : null;
      case _Front.saddle:
        return roll < 0.6
            ? switchback(ys, toX, legs: tall ? 4 : 3, side: -1)
            : swoosh(ys, toX, w * pick(581, 0.38, 0.52), pick(582, 0.04, 0.07));
      case _Front.rise:
        if (roll >= 0.72) return null;
        final from = v < 0.5 ? pick(581, 0.68, 0.84) : pick(581, 0.16, 0.32);
        return swoosh(ys, toX, w * from, pick(582, -0.03, 0.03));
      case _Front.shelf:
        return roll < 0.72 ? traverse(ys, toX, side: -1) : null;
    }
  }

  /// Crest of the foreground. The seed picks one of four shapes: a knoll in
  /// the left third that falls away to the right, a saddle between two
  /// humps, a broad rise, or a long spur that falls away at one end. The
  /// biome sets how high it stands ([top]) and how low it falls ([low]).
  Float32List knoll(int stream, {double top = 0.68, double low = 1.06, double shoulder = 0.34}) {
    final ys = Float32List(n);
    final y0 = yf(top + pick(stream + 1, -0.025, 0.03));
    final y1 = yf(low);
    final roll = rnd(stream + 4);
    final front = roll < 0.34
        ? _Front.knoll
        : roll < 0.56
        ? _Front.saddle
        : roll < 0.78
        ? _Front.rise
        : _Front.shelf;
    // Soft hill of radius [r] around [c], 1 at its top.
    double hill(double v, double c, double r) => 0.5 + 0.5 * math.cos(math.pi * ((v - c) / r).clamp(-1.0, 1.0));
    final knee = shoulder + pick(stream + 2, -0.05, 0.06);
    final fall = pick(stream + 3, 0.7, 1.0);
    final a = pick(stream + 5, -0.04, 0.04);
    final b = pick(stream + 6, -0.05, 0.05);
    sites
      ..front = front
      ..spots = switch (front) {
        _Front.knoll => null,
        _Front.saddle => (0.76 + b + 0.03, 0.22 + a, 0.66 + b),
        _Front.rise => (0.5 + b * 2, 0.5 + b * 2 + (b < 0 ? 0.3 : -0.3), 0.5 + b * 2 + (b < 0 ? -0.15 : 0.15)),
        _Front.shelf => (0.66 + b, 0.27 + a, 0.46 + a),
      };
    for (var k = 0; k < n; k++) {
      final v = xs[k] / w;
      var f = switch (front) {
        _Front.knoll => 1 - math.pow(_step(knee, 1.04, v), fall).toDouble() - 0.16 * _step(0.16, -0.12, v),
        _Front.saddle => 0.5 + 0.5 * math.max(0.8 * hill(v, 0.22 + a, 0.32), hill(v, 0.76 + b, 0.36)),
        _Front.rise => 0.86 * (0.22 + 0.78 * hill(v, 0.5 + b * 2, 0.8)),
        // A long spur that climbs gently to a rounded brow, then falls away.
        _Front.shelf => (0.6 + 0.2 * _smooth(_clamp01(v / (0.7 + b)))) * (1 - 0.8 * math.pow(_step(0.66 + b, 1.02 + b, v), 0.85).toDouble()),
      };
      f += 0.05 * (fbm(stream, wx[k] * 3.1, octaves: 2) - 0.5);
      ys[k] = y1 - (y1 - y0) * f;
    }
    return ys;
  }
}
