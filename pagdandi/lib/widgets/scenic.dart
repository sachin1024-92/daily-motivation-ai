import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:pagdandi/core/scenic_spec.dart';

export 'package:pagdandi/core/scenic_spec.dart';

part 'scenic/biome_city.dart';
part 'scenic/biome_coast.dart';
part 'scenic/biome_desert.dart';
part 'scenic/biome_ghats.dart';
part 'scenic/biome_himalaya.dart';
part 'scenic/biome_lakeside.dart';
part 'scenic/biome_sahyadri.dart';
part 'scenic/biome_satpura.dart';
part 'scenic/builder.dart';
part 'scenic/decor.dart';
part 'scenic/features.dart';
part 'scenic/math.dart';
part 'scenic/palette.dart';
part 'scenic/scene.dart';
part 'scenic/shapes.dart';

/// A vector landscape painted from a [ScenicSpec]. It fills the box it is
/// given and composes itself for that shape, from a thumbnail to a full
/// screen.
///
/// Pagdandi has no photographs; this is every picture in the app.
class ScenicArt extends StatefulWidget {
  const ScenicArt({
    super.key,
    required this.spec,
    this.animate = false,
    this.parallax = 0,
    this.semanticLabel,
  });

  final ScenicSpec spec;

  /// Gentle endless motion: drifting clouds and mist, birds, twinkling stars.
  /// Ignored while the platform asks for reduced motion.
  final bool animate;

  /// From -1 to 1: slides the layers sideways by depth, the nearest most.
  final double parallax;

  /// Describes the picture to screen readers. Without it the picture is
  /// decoration and is hidden from them.
  final String? semanticLabel;

  /// Length of one pass of the animation loop.
  static const Duration loop = Duration(seconds: 40);

  /// Whether text laid over the upper part of the picture should be light.
  static bool hasDarkSky(ScenicSpec spec) => _Palette.of(spec).darkSky;

  /// Colour at the very top of the sky, to continue behind a status bar.
  static Color skyColor(ScenicSpec spec) => _Palette.of(spec).skyTop;

  /// Colour along the bottom edge, for content below to blend into.
  static Color groundColor(ScenicSpec spec) => _Palette.of(spec).ground;

  @override
  State<ScenicArt> createState() => _ScenicArtState();
}

/// Size taken along a side that the parent leaves unbounded: a card's.
const Size _fallbackSize = Size(372, 210);

class _ScenicArtState extends State<ScenicArt> with SingleTickerProviderStateMixin {
  AnimationController? _loop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoop();
  }

  @override
  void didUpdateWidget(ScenicArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLoop();
  }

  void _syncLoop() {
    final run = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (run) {
      final loop = _loop ??= AnimationController(vsync: this, duration: ScenicArt.loop);
      if (!loop.isAnimating) loop.repeat();
    } else {
      // Freeze where it is rather than jump back to the first frame.
      _loop?.stop();
    }
  }

  @override
  void dispose() {
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget art = RepaintBoundary(
      // In a list or a row, where one side is unbounded, the picture takes a
      // card's length along that side instead of failing layout.
      child: LimitedBox(
        maxWidth: _fallbackSize.width,
        maxHeight: _fallbackSize.height,
        child: CustomPaint(
          painter: ScenicPainter(widget.spec, parallax: widget.parallax, animation: _loop),
          isComplex: true,
          willChange: _loop?.isAnimating ?? false,
          size: Size.infinite,
        ),
      ),
    );
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: art);
    return Semantics(label: label, image: true, child: art);
  }
}

/// Paints the landscape for [spec]. The shapes are built once per spec and
/// size and cached; painting only replays them.
class ScenicPainter extends CustomPainter {
  /// [animation], when given, drives the loop without rebuilding the widget:
  /// its value is added to [phase].
  ScenicPainter(this.spec, {this.phase = 0, this.parallax = 0, Animation<double>? animation})
    : _animation = animation,
      super(repaint: animation);

  final ScenicSpec spec;

  /// Position in the animation loop, 0..1. 0 and 1 look the same.
  final double phase;

  /// From -1 to 1; see [ScenicArt.parallax].
  final double parallax;

  final Animation<double>? _animation;

  /// Number of scenes built since start, for tests of the cache.
  @visibleForTesting
  static int get debugBuildCount => _SceneCache.builds;

  /// Drops every cached scene.
  @visibleForTesting
  static void debugClearCache() => _SceneCache.clear();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.isFinite) return;
    _SceneCache.obtain(spec, size).paint(canvas, size, phase + (_animation?.value ?? 0), parallax);
  }

  @override
  bool shouldRepaint(ScenicPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.parallax != parallax ||
      oldDelegate._animation != _animation ||
      !_sameSpec(oldDelegate.spec, spec);
}
