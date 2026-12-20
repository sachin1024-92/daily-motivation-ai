part of '../scenic.dart';

/// Adds a closed polygon given as x0, y0, x1, y1, ... to [path], always wound
/// clockwise on screen. Shapes that share a path overlap freely, and a
/// consistent winding makes them union instead of cancelling out.
void _poly(Path path, List<double> p) {
  final m = p.length ~/ 2;
  if (m < 3) return;
  var area = 0.0;
  for (var i = 0; i < m; i++) {
    final j = (i + 1) % m;
    area += p[i * 2] * p[j * 2 + 1] - p[j * 2] * p[i * 2 + 1];
  }
  if (area >= 0) {
    path.moveTo(p[0], p[1]);
    for (var i = 1; i < m; i++) {
      path.lineTo(p[i * 2], p[i * 2 + 1]);
    }
  } else {
    path.moveTo(p[(m - 1) * 2], p[(m - 1) * 2 + 1]);
    for (var i = m - 2; i >= 0; i--) {
      path.lineTo(p[i * 2], p[i * 2 + 1]);
    }
  }
  path.close();
}

/// A straight limb from (x0, y0) to (x1, y1), [r0] and [r1] thick at its
/// ends, with rounded caps.
void _limb(Path path, double x0, double y0, double x1, double y1, double r0, double r1) {
  final dx = x1 - x0;
  final dy = y1 - y0;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len < 1e-6) {
    path.addOval(Rect.fromCircle(center: Offset(x0, y0), radius: math.max(r0, r1)));
    return;
  }
  final nx = -dy / len;
  final ny = dx / len;
  _poly(path, <double>[
    x0 + nx * r0, y0 + ny * r0,
    x1 + nx * r1, y1 + ny * r1,
    x1 - nx * r1, y1 - ny * r1,
    x0 - nx * r0, y0 - ny * r0,
  ]);
  path
    ..addOval(Rect.fromCircle(center: Offset(x0, y0), radius: r0))
    ..addOval(Rect.fromCircle(center: Offset(x1, y1), radius: r1));
}

/// A conifer with its foot at (x, y). Without [tiers] it is a plain spike,
/// which is all a distant tree is; with tiers it gets drooping branches.
/// [v] in 0..1 varies the outline from tree to tree.
void _conifer(
  Path path,
  double x,
  double y,
  double height,
  double halfW, {
  int tiers = 0,
  double v = 0.5,
}) {
  final top = y - height;
  if (tiers < 2) {
    _poly(path, <double>[x, top, x + halfW, y + 1, x - halfW, y + 1]);
    return;
  }
  final crown = height * 0.9;
  final outY = List<double>.filled(tiers + 1, 0);
  final outW = List<double>.filled(tiers + 1, 0);
  for (var i = 1; i <= tiers; i++) {
    final t = i / tiers;
    outY[i] = top + crown * math.pow(t, 0.9);
    outW[i] = halfW * math.pow(t, 0.78) * (1 + 0.15 * math.sin(i * 2.4 + v * 30));
  }
  final rise = crown / tiers * 0.2;
  final trunk = math.max(halfW * 0.13, 0.5);
  final p = <double>[x, top];
  for (var i = 1; i <= tiers; i++) {
    p
      ..add(x + outW[i])
      ..add(outY[i]);
    if (i < tiers) {
      p
        ..add(x + outW[i] * 0.42)
        ..add(outY[i] - rise);
    }
  }
  p.addAll(<double>[x + trunk, outY[tiers] - rise, x + trunk, y + 1, x - trunk, y + 1, x - trunk, outY[tiers] - rise]);
  for (var i = tiers; i >= 1; i--) {
    p
      ..add(x - outW[i])
      ..add(outY[i]);
    if (i > 1) {
      p
        ..add(x - outW[i - 1] * 0.42)
        ..add(outY[i - 1] - rise);
    }
  }
  _poly(path, p);
}

/// Draws shapes given in unit coordinates around an origin, scaled by [k]
/// and optionally tilted to sit on a slope.
class _Pen {
  _Pen(this.path, this.ox, this.oy, this.k, {double angle = 0})
    : _c = math.cos(angle),
      _s = math.sin(angle);

  final Path path;
  final double ox;
  final double oy;
  final double k;
  final double _c;
  final double _s;

  double x(double u, double v) => ox + (u * _c - v * _s) * k;

  double y(double u, double v) => oy + (u * _s + v * _c) * k;

  void limb(double u0, double v0, double u1, double v1, double r0, [double? r1]) =>
      _limb(path, x(u0, v0), y(u0, v0), x(u1, v1), y(u1, v1), r0 * k, (r1 ?? r0) * k);

  void dot(double u, double v, double r) =>
      path.addOval(Rect.fromCircle(center: Offset(x(u, v), y(u, v)), radius: r * k));

  void poly(List<double> uv) {
    final p = List<double>.filled(uv.length, 0);
    for (var i = 0; i < uv.length; i += 2) {
      p[i] = x(uv[i], uv[i + 1]);
      p[i + 1] = y(uv[i], uv[i + 1]);
    }
    _poly(path, p);
  }
}

/// A walker with a rucksack and a pole, mid-stride, one unit tall with the
/// feet at the origin, facing +x.
void _hiker(_Pen p) {
  // Head and neck.
  p
    ..dot(0.035, -0.925, 0.068)
    ..limb(0.02, -0.87, 0.012, -0.81, 0.03)
    // Torso, leaning into the slope a little.
    ..poly(<double>[
      0.03, -0.85, 0.085, -0.81, 0.097, -0.66, 0.075, -0.5, 0.066, -0.44, //
      -0.062, -0.44, -0.078, -0.6, -0.07, -0.8, -0.03, -0.845,
    ])
    // Rucksack with a rolled mat on top.
    ..poly(<double>[
      -0.06, -0.835, -0.185, -0.815, -0.225, -0.74, -0.22, -0.57, -0.17, -0.5, -0.06, -0.52,
    ])
    ..limb(-0.19, -0.855, -0.075, -0.87, 0.034)
    // Leading leg.
    ..limb(0.02, -0.47, 0.115, -0.25, 0.06, 0.048)
    ..limb(0.115, -0.25, 0.088, -0.035, 0.046, 0.036)
    ..limb(0.085, -0.02, 0.165, -0.014, 0.027)
    // Trailing leg, heel lifting.
    ..limb(-0.012, -0.47, -0.05, -0.245, 0.06, 0.046)
    ..limb(-0.05, -0.245, -0.16, -0.065, 0.044, 0.034)
    ..limb(-0.172, -0.058, -0.105, -0.014, 0.026)
    // Arm and pole.
    ..limb(0.05, -0.79, 0.125, -0.645, 0.036, 0.03)
    ..limb(0.125, -0.645, 0.215, -0.62, 0.03, 0.026)
    ..limb(0.205, -0.72, 0.275, 0.0, 0.011);
}

/// A rider on a bicycle, about one unit tall with the wheels resting on the
/// origin line, facing +x. Wheels are returned separately as rings.
void _cyclist(_Pen p, Path rings) {
  const rear = -0.33;
  const front = 0.35;
  const axle = -0.205;
  for (final cx in <double>[rear, front]) {
    final centre = Offset(p.x(cx, axle), p.y(cx, axle));
    rings
      ..addOval(Rect.fromCircle(center: centre, radius: 0.205 * p.k))
      ..addOval(Rect.fromCircle(center: centre, radius: 0.17 * p.k))
      ..addOval(Rect.fromCircle(center: centre, radius: 0.03 * p.k));
  }
  const t = 0.013;
  p
    // Frame.
    ..limb(rear, axle, -0.04, -0.19, t)
    ..limb(-0.04, -0.19, -0.145, -0.555, t)
    ..limb(rear, axle, -0.13, -0.5, t)
    ..limb(-0.13, -0.5, 0.21, -0.52, t)
    ..limb(-0.04, -0.19, 0.235, -0.44, t)
    ..limb(0.2, -0.585, 0.235, -0.44, t)
    ..limb(0.235, -0.44, front, axle, t)
    ..limb(0.2, -0.585, 0.275, -0.6, 0.016)
    ..limb(-0.2, -0.565, -0.1, -0.56, 0.02)
    // Cranks.
    ..limb(-0.04, -0.19, 0.02, -0.1, t)
    ..limb(-0.04, -0.19, -0.1, -0.28, t)
    // Rider: torso, head with helmet, arm, legs.
    ..limb(-0.13, -0.6, 0.1, -0.82, 0.07, 0.066)
    ..limb(0.1, -0.83, 0.16, -0.875, 0.032)
    ..dot(0.19, -0.905, 0.066);
  p.path.addOval(
    Rect.fromCenter(
      center: Offset(p.x(0.192, -0.935), p.y(0.192, -0.935)),
      width: 0.17 * p.k,
      height: 0.105 * p.k,
    ),
  );
  p
    ..limb(0.09, -0.8, 0.175, -0.69, 0.033, 0.028)
    ..limb(0.175, -0.69, 0.265, -0.615, 0.028, 0.024)
    ..limb(-0.13, -0.6, 0.05, -0.4, 0.06, 0.046)
    ..limb(0.05, -0.4, 0.02, -0.11, 0.044, 0.034)
    ..limb(-0.01, -0.095, 0.075, -0.1, 0.024)
    ..limb(-0.13, -0.6, 0.0, -0.46, 0.054, 0.042)
    ..limb(0.0, -0.46, -0.1, -0.285, 0.04, 0.032);
}

/// A gliding bird one unit from body to wing tip, wings raised.
Path _birdShape(double size) {
  final k = size;
  return Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(-0.35 * k, -0.55 * k, -1.0 * k, -0.22 * k)
    ..quadraticBezierTo(-0.42 * k, -0.34 * k, 0, 0.17 * k)
    ..quadraticBezierTo(0.42 * k, -0.34 * k, 1.0 * k, -0.22 * k)
    ..quadraticBezierTo(0.35 * k, -0.55 * k, 0, 0)
    ..close();
}

/// A coconut palm with its foot at (x, y): a slender curved trunk and a crown
/// of drooping fronds. [lean] tilts it (as a fraction of its height).
void _palm(Path trunks, Path fronds, double x, double y, double height, double lean, double v) {
  final topX = x + lean * height;
  final topY = y - height;
  final midX = x + lean * height * 0.18;
  final midY = y - height * 0.56;
  // Trunk: a tapering band along a quadratic curve.
  const steps = 10;
  final left = <double>[];
  final right = <double>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final a = (1 - t) * (1 - t);
    final b = 2 * (1 - t) * t;
    final c = t * t;
    final px = a * x + b * midX + c * topX;
    final py = a * y + b * midY + c * topY;
    final tx = 2 * (1 - t) * (midX - x) + 2 * t * (topX - midX);
    final ty = 2 * (1 - t) * (midY - y) + 2 * t * (topY - midY);
    final len = math.sqrt(tx * tx + ty * ty);
    final half = height * _lerp(0.03, 0.014, t);
    left
      ..add(px - ty / len * half)
      ..add(py + tx / len * half);
    right
      ..add(px + ty / len * half)
      ..add(py - tx / len * half);
  }
  final outline = <double>[...left];
  for (var i = right.length - 2; i >= 0; i -= 2) {
    outline
      ..add(right[i])
      ..add(right[i + 1]);
  }
  _poly(trunks, outline);

  // Fronds: leaf blades that rise from the crown and droop at their tips.
  const angles = <double>[168, 140, 112, 84, 58, 30, 4, -24, 196];
  final feather = height > 70;
  for (var i = 0; i < angles.length; i++) {
    final a = (angles[i] + (v - 0.5) * 16 + math.sin(i * 1.7 + v * 9) * 7) * math.pi / 180;
    final len = height * (0.36 + 0.07 * math.sin(i * 2.3 + v * 20));
    final dx = math.cos(a);
    final dy = -math.sin(a);
    final c1x = topX + dx * len * 0.5;
    final c1y = topY + dy * len * 0.5 - len * 0.16;
    final tipX = topX + dx * len;
    final tipY = topY + dy * len + len * (0.3 + 0.25 * dx.abs());
    final blade = <double>[];
    final under = <double>[];
    // Close up, a frond is a rib hung with separate leaflets: deep, narrow
    // gaps between long fingers that sweep towards the tip. Far off it is
    // one blade.
    final cuts = feather ? 22 : 12;
    (double, double) rib(double t) {
      final qa = (1 - t) * (1 - t);
      final qb = 2 * (1 - t) * t;
      final qc = t * t;
      return (qa * topX + qb * c1x + qc * tipX, qa * topY + qb * c1y + qc * tipY);
    }

    for (var j = 0; j <= cuts; j++) {
      final t = j / cuts;
      final (px, py) = rib(t);
      blade
        ..add(px)
        ..add(py);
      // The blade hangs below its rib, widest in the middle.
      final drop = len * (feather ? 0.19 : 0.15) * math.pow(math.sin(math.pi * t), 0.7);
      if (feather) {
        if (j == cuts) continue;
        final (qx, qy) = rib((j + 0.5) / cuts);
        under
          ..add(px + dx * drop * 0.05)
          ..add(py + drop * 0.12)
          ..add(qx + dx * drop * 0.55)
          ..add(qy + drop);
      } else {
        under
          ..add(px - dx * drop * 0.2)
          ..add(py + drop);
      }
    }
    for (var j = under.length - 2; j >= 0; j -= 2) {
      blade
        ..add(under[j])
        ..add(under[j + 1]);
    }
    _poly(fronds, blade);
  }
  fronds.addOval(Rect.fromCircle(center: Offset(topX, topY), radius: height * 0.03));
}
