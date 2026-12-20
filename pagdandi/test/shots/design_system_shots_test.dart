import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/brand.dart';

import '../support/shots.dart';

// Contact sheets of the design system. Run with PG_SHOTS=1 to write the PNGs
// to build/shots/ds_*.png; without it the same code runs as smoke tests.

// ---------------------------------------------------------------------------
// Logo sketches that were not chosen. They stay here, next to the mark that
// was, so the comparison sheet can always be rendered again.
// ---------------------------------------------------------------------------

abstract class _Sketch extends CustomPainter {
  const _Sketch();

  void glyph(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      BrandMarkPainter.tilePath(size.shortestSide),
      Paint()..color = PgColors.light.geru,
    );
    canvas.save();
    canvas.scale(size.shortestSide / BrandGlyph.grid);
    glyph(canvas);
    canvas.drawCircle(
      BrandGlyph.dotCenter,
      BrandGlyph.dotRadius,
      Paint()..color = PgColors.light.marigold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sketch A: one ribbon of constant width with round hairpins.
class _RibbonSketch extends _Sketch {
  const _RibbonSketch();

  static const List<Offset> _corners = <Offset>[
    Offset(21, 77),
    Offset(84, 66),
    Offset(18, 49),
    Offset(60, 39),
  ];
  static const double _bend = 5.5;

  @override
  void glyph(Canvas canvas) {
    final path = Path()..moveTo(_corners.first.dx, _corners.first.dy);
    for (var i = 1; i < _corners.length - 1; i++) {
      final corner = _corners[i];
      final back = _corners[i - 1] - corner;
      final ahead = _corners[i + 1] - corner;
      final b = back / back.distance;
      final a = ahead / ahead.distance;
      final angle = math.acos(b.dx * a.dx + b.dy * a.dy);
      final cut = _bend / math.tan(angle / 2);
      final from = corner + b * cut;
      final to = corner + a * cut;
      path
        ..lineTo(from.dx, from.dy)
        ..arcToPoint(
          to,
          radius: const Radius.circular(_bend),
          clockwise: b.dx * a.dy - b.dy * a.dx < 0,
        );
    }
    path.lineTo(_corners.last.dx, _corners.last.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = PgColors.light.bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

/// Sketch B: one unbroken brush sweep.
class _SweepSketch extends _Sketch {
  const _SweepSketch();

  @override
  void glyph(Canvas canvas) {
    final centre = Path()
      ..moveTo(20, 79)
      ..cubicTo(52, 82, 84, 76, 78, 64)
      ..cubicTo(72, 52, 26, 62, 28, 48)
      ..cubicTo(30, 38, 50, 40, 61, 37);
    // A tapering stroke, stamped as overlapping discs along the centre line.
    final stroke = Path();
    for (final metric in centre.computeMetrics()) {
      for (var d = 0.0; d <= metric.length; d += 0.3) {
        stroke.addOval(
          Rect.fromCircle(
            center: metric.getTangentForOffset(d)!.position,
            radius: ui.lerpDouble(6.5, 3.1, d / metric.length)!,
          ),
        );
      }
    }
    canvas.drawPath(stroke, Paint()..color = PgColors.light.bg);
  }
}

// ---------------------------------------------------------------------------
// Sheet scaffolding.
// ---------------------------------------------------------------------------

/// A caption above a specimen.
class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: PgType.overline(context));
  }
}

void main() {
  testShot('logo: three sketches at 512, 96, 48 and 24 px', (tester) async {
    // The PNG is written at 2x, so these logical sizes come out as 512, 96,
    // 48 and 24 real pixels.
    const sizes = <double>[256, 48, 24, 12];
    final sketches = <(String, CustomPainter)>[
      ('A  Ribbon', const _RibbonSketch()),
      ('B  Sweep', const _SweepSketch()),
      ('C  Switchbacks (chosen)', const BrandMarkPainter()),
    ];

    Widget band(PgColors c) {
      return ColoredBox(
        color: c.bg,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (name, painter) in sketches)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      name.toUpperCase(),
                      style: TextStyle(
                        fontFamily: PgFonts.ui,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.9,
                        color: c.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 10),
                    CustomPaint(
                      size: Size.square(sizes.first),
                      painter: painter,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        for (final s in sizes.skip(1)) ...<Widget>[
                          CustomPaint(size: Size.square(s), painter: painter),
                          const SizedBox(width: 16),
                        ],
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    await pumpBare(
      tester,
      Column(
        children: <Widget>[
          Expanded(child: band(PgColors.light)),
          Expanded(child: band(PgColors.dark)),
        ],
      ),
    );
    await shot(tester, 'ds_logo_sketches');
  }, size: const Size(880, 800));

  for (final dark in <bool>[false, true]) {
    final c = dark ? PgColors.dark : PgColors.light;
    final theme = dark ? PgTheme.dark() : PgTheme.light();
    final suffix = dark ? 'dark' : 'light';

    testShot('brand: mark, glyph and wordmark ($suffix)', (tester) async {
      await pumpBare(
        tester,
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const _Caption('BrandMark'),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const <Widget>[
                  BrandMark(size: 120),
                  SizedBox(width: 20),
                  BrandMark(size: 72),
                  SizedBox(width: 20),
                  BrandMark(size: 48),
                  SizedBox(width: 20),
                  BrandMark(),
                  SizedBox(width: 20),
                  BrandMark(size: 28),
                  SizedBox(width: 20),
                  BrandMark(size: 20),
                ],
              ),
              const SizedBox(height: 28),
              const _Caption('BrandMark.glyph'),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const BrandMark.glyph(size: 96),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 56, color: c.geru),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 32, color: c.pine),
                  const SizedBox(width: 20),
                  const BrandMark.glyph(),
                  const SizedBox(width: 8),
                  const Icon(Icons.hiking_rounded),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 18, color: c.inkSoft),
                ],
              ),
              const SizedBox(height: 28),
              const _Caption('Wordmark'),
              const SizedBox(height: 12),
              const Wordmark(),
              const SizedBox(height: 20),
              const Wordmark(size: 32, showDeva: true),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Wordmark(size: 34, stacked: true, showDeva: true),
                  const SizedBox(width: 40),
                  const Wordmark(size: 26, stacked: true),
                  const SizedBox(width: 40),
                  Wordmark(size: 30, showMark: false, color: c.geru),
                ],
              ),
            ],
          ),
        ),
        theme: theme,
        background: c.bg,
      );
      await shot(tester, 'ds_brand_$suffix');
    }, size: const Size(560, 720));
  }
}
