part of '../scenic.dart';

/// One filled shape. Paths and paints are built once and only replayed.
class _Fill {
  const _Fill(this.path, this.paint);

  final Path path;
  final Paint paint;
}

/// A sheet of the picture at one distance. Sheets slide sideways with
/// parallax in proportion to [depth] (0 = sky, 1 = nearest ground).
abstract class _Layer {
  _Layer(this.depth);

  final double depth;

  /// [phase] is the loop position in 0..1, [shift] the parallax travel of the
  /// nearest sheet in pixels.
  void paint(Canvas canvas, double phase, double shift);
}

/// Shapes that never move on their own.
class _Still extends _Layer {
  _Still(super.depth);

  final List<_Fill> fills = <_Fill>[];

  bool get isEmpty => fills.isEmpty;

  void add(Path path, Paint paint) => fills.add(_Fill(path, paint));

  void _draw(Canvas canvas, double dx, double dy) {
    final moved = dx != 0 || dy != 0;
    if (moved) {
      canvas.save();
      canvas.translate(dx, dy);
    }
    for (final fill in fills) {
      canvas.drawPath(fill.path, fill.paint);
    }
    if (moved) canvas.restore();
  }

  @override
  void paint(Canvas canvas, double phase, double shift) =>
      _draw(canvas, depth * shift, 0);
}

/// Clouds: one slow pass across the picture per loop, wrapping off-screen.
class _Drift extends _Still {
  _Drift(super.depth, {required this.left, required this.span, required this.home});

  /// The track runs from [left] for [span] pixels; the shapes were built
  /// with their left edge at [home].
  final double left;
  final double span;
  final double home;

  @override
  void paint(Canvas canvas, double phase, double shift) {
    final at = left + ((home - left) + phase * span) % span;
    _draw(canvas, depth * shift + at - home, 0);
  }
}

/// Mist: sways a little and breathes.
class _Sway extends _Still {
  _Sway(super.depth, {required this.reach, required this.offset});

  final double reach;
  final double offset;

  @override
  void paint(Canvas canvas, double phase, double shift) {
    // Zero at phase 0 so that the still picture and the first frame agree.
    final a = _tau * (phase + offset);
    final dx = reach * (math.sin(a) - math.sin(_tau * offset));
    _draw(canvas, depth * shift + dx, 0);
  }
}

/// A group of stars that brightens and dims together.
class _Twinkle extends _Layer {
  _Twinkle(super.depth, this.path, this.color, {required this.cycles, required this.offset});

  final Path path;
  final Color color;
  final int cycles;
  final double offset;
  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, double phase, double shift) {
    final wave = 0.5 + 0.5 * math.cos(_tau * (cycles * phase + offset));
    _paint.color = color.withValues(alpha: color.a * (0.25 + 0.75 * wave));
    final dx = depth * shift;
    if (dx != 0) {
      canvas.save();
      canvas.translate(dx, 0);
    }
    canvas.drawPath(path, _paint);
    if (dx != 0) canvas.restore();
  }
}

class _Bird {
  const _Bird(this.x, this.y, this.path, this.beat);

  final double x;
  final double y;
  final Path path;

  /// Where in the wing beat this bird is at phase 0.
  final double beat;
}

/// A few birds that cross the sky once per loop, beating their wings.
class _Flock extends _Layer {
  _Flock(super.depth, this.birds, this.paintStyle, {required this.left, required this.span, required this.home});

  final List<_Bird> birds;
  final Paint paintStyle;
  final double left;
  final double span;
  final double home;

  static const int _beats = 22;

  @override
  void paint(Canvas canvas, double phase, double shift) {
    final at = left + ((home - left) + phase * span) % span;
    final dx = depth * shift + at - home;
    final bob = math.sin(_tau * 3 * phase);
    for (final bird in birds) {
      final wing = 0.5 + 0.5 * math.sin(_tau * (_beats * phase + bird.beat));
      canvas.save();
      canvas.translate(bird.x + dx, bird.y + bob * 1.5);
      canvas.scale(1, 0.3 + 0.7 * wing);
      canvas.drawPath(bird.path, paintStyle);
      canvas.restore();
    }
  }
}

/// A finished picture for one spec at one size: an ordered list of sheets.
class _Scene {
  _Scene({
    required this.width,
    required this.height,
    required this.flip,
    required this.travel,
    required this.layers,
  });

  final double width;
  final double height;

  /// Half of all seeds are mirrored, which doubles the variety for free.
  final bool flip;

  /// Sideways travel of the nearest sheet at parallax 1.
  final double travel;
  final List<_Layer> layers;

  void paint(Canvas canvas, Size size, double phase, double parallax) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final sx = size.width / width;
    final sy = size.height / height;
    if (sx != 1 || sy != 1) canvas.scale(sx, sy);
    var shift = parallax.clamp(-1.0, 1.0) * travel;
    if (flip) {
      canvas.translate(width, 0);
      canvas.scale(-1, 1);
      shift = -shift;
    }
    final p = phase - phase.floorToDouble();
    for (final layer in layers) {
      layer.paint(canvas, p, shift);
    }
    canvas.restore();
  }
}

typedef _SceneKey = (int, int, int, int, int, int);

int _featureMask(Set<ScenicFeature> features) {
  var mask = 0;
  for (final f in features) {
    mask |= 1 << f.index;
  }
  return mask;
}

bool _sameSpec(ScenicSpec a, ScenicSpec b) =>
    identical(a, b) ||
    (a.seed == b.seed &&
        a.biome == b.biome &&
        a.time == b.time &&
        _featureMask(a.features) == _featureMask(b.features));

/// Snaps a length to a grid of about 2 percent so that a box that is being
/// resized (a collapsing header) reuses scenes instead of rebuilding per pixel.
int _quantise(double v) {
  if (v <= 64) return math.max(1, v.round());
  var step = 2;
  while (v >= step * 64) {
    step *= 2;
  }
  return (v / step).round() * step;
}

/// Most-recently-used store of built scenes, shared by every painter.
abstract final class _SceneCache {
  static const int capacity = 40;
  static final LinkedHashMap<_SceneKey, _Scene> _scenes =
      LinkedHashMap<_SceneKey, _Scene>();
  static int builds = 0;

  static _Scene obtain(ScenicSpec spec, Size size) {
    final w = _quantise(size.width);
    final h = _quantise(size.height);
    final _SceneKey key = (
      spec.seed,
      spec.biome.index,
      spec.time.index,
      _featureMask(spec.features),
      w,
      h,
    );
    final hit = _scenes.remove(key);
    if (hit != null) {
      _scenes[key] = hit;
      return hit;
    }
    final scene = _SceneBuilder(spec, w.toDouble(), h.toDouble()).build();
    builds++;
    _scenes[key] = scene;
    if (_scenes.length > capacity) _scenes.remove(_scenes.keys.first);
    return scene;
  }

  static void clear() => _scenes.clear();
}
