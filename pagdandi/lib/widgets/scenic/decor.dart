part of '../scenic.dart';

/// Vegetation that grows along a crest.
extension _Decor on _SceneBuilder {
  /// Round-crowned trees along a crest: the scalloped edge of broadleaf
  /// forest. [lift] raises the crowns above the crest, in radii; [squash]
  /// widens them, for the broad crowns of old forest.
  Path canopy(
    Float32List ys, {
    required double radius,
    required int stream,
    double lift = 0.25,
    double squash = 1,
    double Function(double px)? density,
    double under = 0,
  }) {
    final path = Path();
    var x = -pad + rnd(stream) * radius;
    var i = 0;
    while (x < w + pad) {
      final r = radius * (0.55 + 0.75 * rnd(stream + 1, i));
      final keep = density == null ? 1.0 : density(x);
      if (rnd(stream + 2, i) < keep) {
        final cy = crest(ys, x) - r * (lift + 0.5 * rnd(stream + 3, i)) + r * 0.35;
        path.addOval(Rect.fromCenter(center: Offset(x, cy), width: 2 * r * squash, height: 2 * r));
      }
      x += r * squash * (0.75 + 0.6 * rnd(stream + 4, i));
      i++;
    }
    if (under > 0) {
      // The wood carries on down the slope below its crown line, so a patch
      // of trees reads as a wood and not as a string of beads along the
      // crest. Its lower edge is ragged.
      final upper = Float32List(n);
      final lower = Float32List(n);
      for (var k = 0; k < n; k++) {
        final keep = density == null ? 1.0 : density(xs[k]);
        upper[k] = ys[k] + 0.4;
        lower[k] = upper[k] + under * _step(0.35, 0.8, keep) * (0.55 + 0.45 * noise(stream + 5, xs[k] / (radius * 2.2)));
      }
      path.addPath(between(upper, lower), Offset.zero);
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

  /// Drifts of small wildflowers on the slope below a crest. Each drift is
  /// one kind of flower, thickest in its middle and wider the nearer it
  /// lies.
  void flowers(_Still layer, Float32List ys, int stream) {
    if (small) return;
    // Monsoon flowers of the western hills: yellow sonki, mauve karvi and
    // pink balsam, the yellow by far the commonest.
    const colors = <Color>[Color(0xFFF2B63C), Color(0xFFB384C4), Color(0xFFE88FA0)];
    final paths = <Path>[for (final _ in colors) Path()];
    final drifts = 3 + (rnd(stream + 9) * 3).floor();
    for (var p = 0; p < drifts; p++) {
      final roll = rnd(stream + 4, p);
      final kind = roll < 0.6 ? 0 : (roll < 0.82 ? 1 : 2);
      final cx = w * (rnd(stream, p) * 1.1 - 0.05);
      final top = crest(ys, cx);
      if (top > h - 6 * s) continue;
      final depth = pick(stream + 2, 0.06, 0.6, p);
      final cy = top + 4 * s + (h - top) * 0.55 * depth;
      final spread = w * (0.035 + 0.05 * depth);
      final count = (14 + 30 * depth).round();
      for (var i = 0; i < count; i++) {
        final key = p * 64 + i;
        // Differences of two draws gather the flowers towards the middle.
        final u = rnd(stream + 5, key) - rnd(stream + 6, key);
        final v = rnd(stream + 7, key) - rnd(stream + 8, key);
        final x = cx + u * spread * 2;
        final y = math.max(cy + v * spread * 0.32, crest(ys, x) + 2.5 * s);
        final r = (0.6 + 1.1 * depth) * s * (0.75 + 0.5 * rnd(stream + 3, key));
        paths[kind].addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
      }
    }
    for (var i = 0; i < colors.length; i++) {
      layer.add(paths[i], flat(_alpha(pal.accent(colors[i], 1, lit: 0.6), 0.9)));
    }
  }

  /// Vertical joints down a rock face between [top] and [bottom], from pixel
  /// [x0] to [x1]. The spacing is uneven and most stop part of the way
  /// down, so the face weathers instead of standing in a row like a fence.
  /// [gap] scales the spacing.
  Path joints(Float32List top, Float32List bottom, double x0, double x1, int stream, {double gap = 1}) {
    final reach = Float32List.fromList(bottom);
    final runs = <(int, int)>[];
    var x = x0 + pick(stream, 1, 6) * s * gap;
    var j = 0;
    while (x < x1) {
      final a = indexOf(x);
      final b = indexOf(x + pick(stream + 1, 0.8, 2, j) * s);
      if (b > a) {
        final share = rnd(stream + 3, j) < 0.3 ? 1.0 : pick(stream + 4, 0.3, 0.75, j);
        for (var k = a; k <= b; k++) {
          reach[k] = top[k] + (bottom[k] - top[k]) * share;
        }
        runs.add((a, b));
      }
      x += pick(stream + 2, 3.5, 15, j) * s * gap;
      j++;
    }
    final path = Path();
    for (final (a, b) in runs) {
      path.addPath(between(top, reach, from: a, to: b), Offset.zero);
    }
    return path;
  }
}
