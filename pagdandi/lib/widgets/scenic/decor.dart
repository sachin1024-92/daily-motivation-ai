part of '../scenic.dart';

/// Vegetation that grows along a crest.
extension _Decor on _SceneBuilder {
  /// Round-crowned trees along a crest: the scalloped edge of broadleaf
  /// forest. [lift] raises the crowns above the crest, in radii.
  Path canopy(
    Float32List ys, {
    required double radius,
    required int stream,
    double lift = 0.25,
    double Function(double px)? density,
  }) {
    final path = Path();
    var x = -pad + rnd(stream) * radius;
    var i = 0;
    while (x < w + pad) {
      final r = radius * (0.55 + 0.75 * rnd(stream + 1, i));
      final keep = density == null ? 1.0 : density(x);
      if (rnd(stream + 2, i) < keep) {
        final cy = crest(ys, x) - r * (lift + 0.5 * rnd(stream + 3, i)) + r * 0.35;
        path.addOval(Rect.fromCircle(center: Offset(x, cy), radius: r));
      }
      x += r * (0.75 + 0.6 * rnd(stream + 4, i));
      i++;
    }
    return path;
  }

  /// Tufts of grass along a crest.
  Path grass(Float32List ys, {required double height, required int stream, double Function(double px)? density}) {
    final path = Path();
    var x = -pad + rnd(stream) * height;
    var i = 0;
    while (x < w + pad) {
      final keep = density == null ? 1.0 : density(x);
      if (rnd(stream + 1, i) < keep) {
        final blades = 2 + (rnd(stream + 2, i) * 3).floor();
        for (var b = 0; b < blades; b++) {
          final bx = x + (b - blades / 2) * height * 0.32;
          final hgt = height * pick(stream + 3, 0.5, 1.0, i * 8 + b);
          final lean = pick(stream + 4, -0.5, 0.5, i * 8 + b) * hgt;
          final y = crest(ys, bx) + 1;
          _poly(path, <double>[bx - height * 0.14, y, bx + lean, y - hgt, bx + height * 0.14, y]);
        }
      }
      x += height * pick(stream + 5, 1.2, 4.2, i);
      i++;
    }
    return path;
  }

  /// Drifts of small wildflowers on the slope below a crest.
  void flowers(_Still layer, Float32List ys, int stream) {
    if (small) return;
    const colors = <Color>[Color(0xFFF2B63C), Color(0xFFF7E9C6), Color(0xFFE58A5C)];
    final paths = <Path>[for (final _ in colors) Path()];
    final count = (w * 0.16).round().clamp(20, 90);
    for (var i = 0; i < count; i++) {
      // Flowers gather in patches rather than sprinkling evenly.
      final patch = (i * 5) ~/ count;
      final px = w * (rnd(stream, patch) * 1.1 - 0.05) + w * 0.09 * (rnd(stream + 1, i) - 0.5);
      final top = crest(ys, px);
      if (top > h - 4) continue;
      final depth = math.pow(rnd(stream + 2, i), 1.6).toDouble();
      final py = top + 3 * s + (h - top) * 0.6 * depth;
      final r = (0.75 + 0.9 * depth) * s * (0.8 + 0.4 * rnd(stream + 3, i));
      paths[(i + patch) % colors.length].addOval(Rect.fromCircle(center: Offset(px, py), radius: r));
    }
    for (var i = 0; i < colors.length; i++) {
      layer.add(paths[i], flat(_alpha(pal.accent(colors[i], 1, lit: 0.6), 0.9)));
    }
  }
}
