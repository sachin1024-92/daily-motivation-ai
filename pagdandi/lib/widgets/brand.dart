import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// The geometry of the Pagdandi logo on a 100 x 100 grid: a footpath that
/// climbs in two switchbacks towards a dot, the place you are walking to.
///
/// The widget below and the Android launcher vectors
/// (`res/drawable/ic_launcher_foreground.xml` and `_monochrome.xml`) are both
/// drawn from these numbers; a test keeps the XML in step with [trailPathData].
abstract final class BrandGlyph {
  /// Side of the design grid.
  static const double grid = 100;

  /// The destination dot, on the line the last leg is climbing along.
  static const Offset dotCenter = Offset(67.5, 20.5);

  /// Radius of the destination dot.
  static const double dotRadius = 6.5;

  // Three legs, each a shallow sag between two turns. The path narrows as it
  // climbs, so it reads as leading away from you rather than as a letter, but
  // never below 7.5 units, which is still almost two pixels at 24 px. The
  // upper turn opens upwards instead of mirroring the lower one: two mirrored
  // turns read as a "<" beside a ">", while this one sends the last leg up
  // towards the dot. The first leg's tail stays inside the adaptive icon's
  // safe circle (radius 45.8 on this grid).
  static const List<_Leg> _legs = <_Leg>[
    _Leg(Offset(21.5, 76.5), Offset(49, 76), Offset(78.5, 65), 6.5, 5.5),
    _Leg(Offset(78.5, 65), Offset(56.5, 56.5), Offset(36, 52), 5.5, 4.5),
    _Leg(Offset(36, 52), Offset(46.1, 45.55), Offset(55.5, 33.5), 4.5, 3.75),
  ];

  // Built once: the painter would otherwise rebuild the outline every frame.
  static final Path _trail = trail();

  /// The trail as one closed fill path on the grid.
  static Path trail() {
    final path = Path();
    for (final leg in _legs) {
      final o = leg.outline();
      path
        ..moveTo(o.startNear.dx, o.startNear.dy)
        ..quadraticBezierTo(
          o.controlNear.dx,
          o.controlNear.dy,
          o.endNear.dx,
          o.endNear.dy,
        )
        ..arcToPoint(o.tip, radius: Radius.circular(leg.rb), clockwise: false)
        ..arcToPoint(
          o.endFar,
          radius: Radius.circular(leg.rb),
          clockwise: false,
        )
        ..quadraticBezierTo(
          o.controlFar.dx,
          o.controlFar.dy,
          o.startFar.dx,
          o.startFar.dy,
        )
        ..arcToPoint(o.tail, radius: Radius.circular(leg.ra), clockwise: false)
        ..arcToPoint(
          o.startNear,
          radius: Radius.circular(leg.ra),
          clockwise: false,
        )
        ..close();
    }
    return path;
  }

  /// A number for path data: two decimals at most, no trailing zeros.
  static String _n(double v) {
    final text = v.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// The same outline as [trail] in SVG / Android `pathData` syntax, two
  /// decimals, one sub-path per leg.
  static String get trailPathData {
    String p(Offset o) => '${_n(o.dx)} ${_n(o.dy)}';
    final out = StringBuffer();
    for (final leg in _legs) {
      final o = leg.outline();
      final ra = _n(leg.ra);
      final rb = _n(leg.rb);
      if (out.isNotEmpty) out.write(' ');
      out.write(
        'M${p(o.startNear)} '
        'Q${p(o.controlNear)} ${p(o.endNear)} '
        'A$rb $rb 0 0 0 ${p(o.tip)} '
        'A$rb $rb 0 0 0 ${p(o.endFar)} '
        'Q${p(o.controlFar)} ${p(o.startFar)} '
        'A$ra $ra 0 0 0 ${p(o.tail)} '
        'A$ra $ra 0 0 0 ${p(o.startNear)} Z',
      );
    }
    return out.toString();
  }

  /// The destination dot in the same syntax as [trailPathData]: a circle
  /// drawn as two half arcs.
  static String get dotPathData {
    final r = _n(dotRadius);
    final y = _n(dotCenter.dy);
    final left = _n(dotCenter.dx - dotRadius);
    final right = _n(dotCenter.dx + dotRadius);
    return 'M$left $y A$r $r 0 1 0 $right $y A$r $r 0 1 0 $left $y Z';
  }

  /// Tight bounds of trail and dot together, on the grid.
  static final Rect bounds = _trail.getBounds().expandToInclude(
    Rect.fromCircle(center: dotCenter, radius: dotRadius),
  );
}

/// One leg of the trail: a quadratic curve from [a] to [b] bent by [c], with
/// half-width [ra] at the start and [rb] at the end.
@immutable
class _Leg {
  const _Leg(this.a, this.c, this.b, this.ra, this.rb);
  final Offset a;
  final Offset c;
  final Offset b;
  final double ra;
  final double rb;

  static Offset _unit(Offset v) => v / v.distance;

  /// A quarter turn clockwise on screen.
  static Offset _turn(Offset v) => Offset(-v.dy, v.dx);

  static Offset _meet(Offset p, Offset pTo, Offset q, Offset qTo) {
    final d1 = pTo - p;
    final d2 = qTo - q;
    final cross = d1.dx * d2.dy - d1.dy * d2.dx;
    // A straight leg has parallel edges: fall back to the middle.
    if (cross.abs() < 1e-6) return (pTo + qTo) / 2;
    final w = q - p;
    final t = (w.dx * d2.dy - w.dy * d2.dx) / cross;
    return p + d1 * t;
  }

  _LegOutline outline() {
    final tA = _unit(c - a);
    final tB = _unit(b - c);
    final nA = _turn(tA);
    final nB = _turn(tB);
    final rm = (ra + rb) / 2;
    Offset control(double side) => _meet(
      a + nA * (side * ra),
      c + nA * (side * rm),
      b + nB * (side * rb),
      c + nB * (side * rm),
    );
    return _LegOutline(
      startNear: a + nA * ra,
      controlNear: control(1),
      endNear: b + nB * rb,
      tip: b + tB * rb,
      endFar: b - nB * rb,
      controlFar: control(-1),
      startFar: a - nA * ra,
      tail: a - tA * ra,
    );
  }
}

/// The points of a leg's outline, in drawing order.
@immutable
class _LegOutline {
  const _LegOutline({
    required this.startNear,
    required this.controlNear,
    required this.endNear,
    required this.tip,
    required this.endFar,
    required this.controlFar,
    required this.startFar,
    required this.tail,
  });
  final Offset startNear;
  final Offset controlNear;
  final Offset endNear;
  final Offset tip;
  final Offset endFar;
  final Offset controlFar;
  final Offset startFar;
  final Offset tail;
}

/// The Pagdandi logo.
///
/// The default constructor draws the full mark (ochre tile, ivory trail,
/// marigold dot), which looks the same on any background. [BrandMark.glyph]
/// draws only the trail and dot in one colour, for headers and watermarks.
class BrandMark extends StatelessWidget {
  /// The full-colour mark on its tile, [size] logical pixels square.
  const BrandMark({super.key, this.size = 40, this.semanticLabel = 'Pagdandi'})
    : color = null,
      _glyphOnly = false;

  /// The trail and dot alone, in [color] (the ambient icon colour by
  /// default), scaled to fill a [size] square the way an icon does.
  const BrandMark.glyph({
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel = 'Pagdandi',
  }) : _glyphOnly = true;

  final double size;

  /// Colour of the single-colour glyph. Ignored by the full mark.
  final Color? color;

  /// Read out by screen readers. Pass null where the mark is decoration next
  /// to the written name.
  final String? semanticLabel;

  final bool _glyphOnly;

  @override
  Widget build(BuildContext context) {
    final Color? glyphColor = _glyphOnly
        ? (color ?? IconTheme.of(context).color ?? context.pg.ink)
        : null;
    final paint = CustomPaint(
      size: Size.square(size),
      painter: BrandMarkPainter(glyphColor: glyphColor),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(label: semanticLabel, image: true, child: paint);
  }
}

/// Paints the logo into a square. With [glyphColor] it paints the bare
/// single-colour glyph; without, the full-colour tile.
class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter({this.glyphColor});

  final Color? glyphColor;

  /// Share of the box the bare glyph fills, like the live area of an icon.
  static const double _glyphFill = 0.9;

  /// Exponent of the tile's superellipse: rounder than a rounded rectangle,
  /// with no visible join where the corner starts.
  static const double _tileExponent = 5;

  /// The tile outline for a square of [side].
  static Path tilePath(double side) {
    const steps = 96;
    final r = side / 2;
    final path = Path();
    for (var i = 0; i < steps; i++) {
      final angle = 2 * math.pi * i / steps;
      final c = math.cos(angle);
      final s = math.sin(angle);
      final x = r + r * c.sign * math.pow(c.abs(), 2 / _tileExponent);
      final y = r + r * s.sign * math.pow(s.abs(), 2 / _tileExponent);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final fill = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    final glyph = glyphColor;
    if (glyph == null) {
      canvas.drawPath(tilePath(side), fill..color = PgColors.light.geru);
      canvas.scale(side / BrandGlyph.grid);
      canvas.drawPath(BrandGlyph._trail, fill..color = PgColors.light.bg);
      canvas.drawCircle(
        BrandGlyph.dotCenter,
        BrandGlyph.dotRadius,
        fill..color = PgColors.light.marigold,
      );
    } else {
      final bounds = BrandGlyph.bounds;
      final scale = side * _glyphFill / bounds.longestSide;
      canvas.translate(side / 2, side / 2);
      canvas.scale(scale);
      canvas.translate(-bounds.center.dx, -bounds.center.dy);
      fill.color = glyph;
      canvas.drawPath(BrandGlyph._trail, fill);
      canvas.drawCircle(BrandGlyph.dotCenter, BrandGlyph.dotRadius, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) =>
      oldDelegate.glyphColor != glyphColor;
}

/// The name "Pagdandi" set in Fraunces beside (or under) the mark, optionally
/// with the Devanagari wordmark.
///
/// It is artwork, not copy, so it does not grow with the system text size.
class Wordmark extends StatelessWidget {
  const Wordmark({
    super.key,
    this.size = 24,
    this.color,
    this.showDeva = false,
    this.showMark = true,
    this.stacked = false,
  });

  /// Font size of the Latin name; everything else scales from it.
  final double size;

  /// Colour of the lettering. Defaults to the ink colour.
  final Color? color;

  /// Whether पगडंडी is set under the Latin name.
  final bool showDeva;

  /// Whether the mark is drawn. Without it only the lettering remains.
  final bool showMark;

  /// Mark above the name, centred (for splash and about screens), instead of
  /// mark beside the name (for headers).
  final bool stacked;

  static const String _latin = 'Pagdandi';
  static const String _deva = 'पगडंडी';

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.pg.ink;
    final latin = Text(
      _latin,
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: PgFonts.display,
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.0,
        letterSpacing: -0.02 * size,
        color: ink,
      ),
    );
    final deva = Text(
      _deva,
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: PgType.deva(
        size: size * (stacked ? 0.58 : 0.5),
        // In the house colours the second script carries the ochre; on a
        // caller-chosen colour it simply steps back a little.
        color: color == null ? context.pg.geru : ink.withValues(alpha: 0.78),
      ),
    );

    final Widget lettering = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: <Widget>[
        latin,
        if (showDeva) ...<Widget>[SizedBox(height: size * 0.2), deva],
      ],
    );

    final Widget lockup;
    if (!showMark) {
      lockup = lettering;
    } else if (stacked) {
      lockup = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BrandMark(size: size * 2.6, semanticLabel: null),
          SizedBox(height: size * 0.6),
          lettering,
        ],
      );
    } else {
      lockup = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BrandMark(size: size * (showDeva ? 1.8 : 1.45), semanticLabel: null),
          SizedBox(width: size * 0.42),
          Flexible(child: lettering),
        ],
      );
    }

    return Semantics(
      label: _latin,
      image: true,
      child: ExcludeSemantics(child: lockup),
    );
  }
}
