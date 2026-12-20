import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// The altitude profile of a route: a smooth filled line with altitude and
/// distance labels that can be scrubbed to read the distance, altitude and
/// gradient anywhere along it. [compact] gives a bare sparkline for cards.
class ElevationChart extends StatefulWidget {
  const ElevationChart({
    super.key,
    required this.geometry,
    this.height = 150,
    this.interactive = true,
    this.onScrub,
    this.progress,
    this.marks = const <double>[],
    this.color,
    this.compact = false,
    this.semanticLabel,
  });

  final RouteGeometry geometry;
  final double height;

  /// Drag or tap along the chart to inspect a point.
  final bool interactive;

  /// t along the route while inspecting, null when the finger lifts.
  final ValueChanged<double?>? onScrub;

  /// 0..1: the travelled part is filled more strongly and the current
  /// position gets a dot.
  final double? progress;

  /// t positions flagged with a small tick, such as highlights.
  final List<double> marks;

  /// Line and fill colour; defaults to `context.pg.geru`.
  final Color? color;

  /// A sparkline with no axes, labels or interaction that fills its box.
  final bool compact;

  final String? semanticLabel;

  @override
  State<ElevationChart> createState() => _ElevationChartState();
}

class _ElevationChartState extends State<ElevationChart> {
  double? _scrub;
  _ChartLayout? _layout;
  bool _dragging = false;

  void _scrubTo(double? t) {
    if (t == _scrub) return;
    setState(() => _scrub = t);
    widget.onScrub?.call(t);
  }

  // Nothing is shown on touch-down: a finger that lands on the chart on its
  // way to scrolling the page would otherwise flash the readout and move
  // the map marker. A press shows it once the tap recogniser is sure, a
  // sideways drag as soon as it wins.
  void _press(TapDownDetails d) => _scrubTo(_tAt(d.localPosition.dx));

  void _drag(DragStartDetails d) {
    _dragging = true;
    _scrubTo(_tAt(d.localPosition.dx));
  }

  void _lift() {
    _dragging = false;
    _scrubTo(null);
  }

  /// A press that turns into a sideways drag is cancelled just before the
  /// drag starts. Clearing waits until that has happened, so the readout
  /// stays up through the handover instead of blinking off and on.
  void _pressCancelled() {
    scheduleMicrotask(() {
      if (mounted && !_dragging) _scrubTo(null);
    });
  }

  double _tAt(double x) {
    final Rect plot = _layout?.plot ?? Rect.zero;
    if (plot.width <= 0) return 0;
    return ((x - plot.left) / plot.width).clamp(0.0, 1.0);
  }

  @override
  void didUpdateWidget(ElevationChart old) {
    super.didUpdateWidget(old);
    final bool scrubbable = widget.interactive && !widget.compact;
    if (!scrubbable) _dragging = false;
    if (_scrub != null &&
        (!identical(old.geometry, widget.geometry) || !scrubbable)) {
      // The readout described a point on a route that is gone, or one that
      // can no longer be moved or put away. The parent must hear it, or a
      // map marker it drives would stay behind; it hears once this frame is
      // done, as it cannot rebuild in the middle of one.
      _scrub = null;
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        if (mounted && _scrub == null) widget.onScrub?.call(null);
      });
    }
  }

  String _summary(UnitSystem units) {
    final String? given = widget.semanticLabel;
    if (given != null) return given;
    final RouteStats s = widget.geometry.stats;
    return 'Elevation profile: ${Fmt.distance(s.distanceKm, units)}, '
        '${Fmt.elevation(s.ascentM, units)} up, '
        '${Fmt.elevation(s.descentM, units)} down, '
        'highest point ${Fmt.elevation(s.maxAltM, units)}';
  }

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    final UnitSystem units =
        context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier?.units ??
        UnitSystem.metric;
    final TextScaler scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.3);
    final Color color = widget.color ?? c.geru;
    final double? given = widget.progress;
    final double? progress =
        given != null && given.isFinite ? given.clamp(0.0, 1.0) : null;
    final TextStyle label = TextStyle(
      fontFamily: PgFonts.ui,
      fontSize: 10.5,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: c.inkSoft,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    final Widget chart = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.hasBoundedWidth ? constraints.maxWidth : 320;
        final double height = widget.compact && constraints.hasBoundedHeight
            ? constraints.maxHeight
            : widget.height;
        final Size size = constraints.constrain(Size(width, height));
        final _ChartLayout layout = _layout = _ChartLayout.of(
          geometry: widget.geometry,
          size: size,
          units: units,
          compact: widget.compact,
          style: label,
          scaler: scaler,
          previous: _layout,
        );
        final double? scrub = widget.compact ? null : _scrub;
        final List<Widget> children = <Widget>[
          CustomPaint(
            size: size,
            painter: _ChartPainter(
              layout: layout,
              colors: c,
              color: color,
              progress: progress,
              marks: widget.marks,
            ),
          ),
          if (!widget.compact) ...<Widget>[
            for (final _Tick t in layout.altTicks)
              Positioned(
                left: 0,
                width: math.max(0.0, layout.plot.left - 6),
                top: t.at - t.size.height / 2,
                child: Text(
                  t.label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  textAlign: TextAlign.right,
                  textScaler: scaler,
                  style: label,
                ),
              ),
            for (final _Tick t in layout.distTicks)
              Positioned(
                left: t.at,
                top: layout.plot.bottom + 5,
                width: t.size.width + 2,
                child: Text(
                  t.label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  textScaler: scaler,
                  style: label,
                ),
              ),
          ],
          // On a layer of its own, so that a moving finger repaints the
          // hairline and the readout but not the profile and its labels.
          if (scrub != null)
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    CustomPaint(
                      painter: _ScrubPainter(layout: layout, t: scrub, colors: c, color: color),
                    ),
                    CustomSingleChildLayout(
                      delegate: _ReadoutLayout(
                        layout.xAt(scrub),
                        layout.pointAt(scrub).dy,
                        layout.plot,
                      ),
                      child: _Readout(
                        geometry: widget.geometry,
                        layout: layout,
                        t: scrub,
                        units: units,
                        scaler: scaler,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ];
        Widget body = SizedBox.fromSize(
          size: size,
          child: Stack(clipBehavior: Clip.hardEdge, children: children),
        );
        if (widget.interactive && !widget.compact) {
          body = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _press,
            onTapUp: (TapUpDetails d) => _lift(),
            onTapCancel: _pressCancelled,
            onHorizontalDragStart: _drag,
            onHorizontalDragUpdate: (DragUpdateDetails d) =>
                _scrubTo(_tAt(d.localPosition.dx)),
            onHorizontalDragEnd: (DragEndDetails d) => _lift(),
            onHorizontalDragCancel: _lift,
            child: body,
          );
        }
        return body;
      },
    );
    return Semantics(
      container: true,
      label: _summary(units),
      child: ExcludeSemantics(child: chart),
    );
  }
}

/// A grid line or distance mark with its label: [at] is the y of an
/// altitude line, or the left edge of a distance label.
class _Tick {
  const _Tick(this.at, this.label, this.size);

  final double at;
  final String label;
  final Size size;
}

/// Everything about the chart that depends only on the route, the box and
/// the units: worked out once and reused while the finger scrubs.
class _ChartLayout {
  _ChartLayout._({
    required this.geometry,
    required this.size,
    required this.units,
    required this.compact,
    required this.scaler,
    required this.plot,
    required this.lo,
    required this.hi,
    required this.points,
    required this.line,
    required this.altTicks,
    required this.distTicks,
    required this.short,
  });

  final RouteGeometry geometry;
  final Size size;
  final UnitSystem units;
  final bool compact;
  final TextScaler scaler;
  final Rect plot;

  /// Plotted altitude range, metres.
  final double lo;
  final double hi;

  /// The profile in local pixels.
  final List<Offset> points;
  final Path line;
  final List<_Tick> altTicks;
  final List<_Tick> distTicks;

  /// Whether distances are given in metres or feet rather than kilometres
  /// or miles, on the axis and in the readout alike.
  final bool short;

  static const double _feetPerMetre = 3.28084;

  /// Routes too short for tenths of a kilometre or mile to tell points
  /// apart.
  static bool isShort(double km, UnitSystem units) =>
      units == UnitSystem.metric ? km < 1.2 : km * 0.621371 < 0.5;

  static _ChartLayout of({
    required RouteGeometry geometry,
    required Size size,
    required UnitSystem units,
    required bool compact,
    required TextStyle style,
    required TextScaler scaler,
    _ChartLayout? previous,
  }) {
    if (previous != null &&
        identical(previous.geometry, geometry) &&
        previous.size == size &&
        previous.units == units &&
        previous.compact == compact &&
        previous.scaler == scaler) {
      return previous;
    }
    final List<ProfilePoint> profile = geometry.profile;
    double lo = double.infinity;
    double hi = double.negativeInfinity;
    for (final ProfilePoint p in profile) {
      if (p.alt < lo) lo = p.alt;
      if (p.alt > hi) hi = p.alt;
    }
    if (!lo.isFinite || !hi.isFinite) {
      lo = 0;
      hi = 0;
    }
    // Flat routes still get a sensible band rather than a division by zero.
    // A route that never goes below sea level keeps the band above it too:
    // a 0 line with empty space under it would suggest it does.
    final double minSpan = units == UnitSystem.metric ? 40 : 150 / _feetPerMetre;
    if (hi - lo < minSpan) {
      final double mid = (hi + lo) / 2;
      lo = lo >= 0 ? math.max(0.0, mid - minSpan / 2) : mid - minSpan / 2;
      hi = lo + minSpan;
    }
    final double span = hi - lo;
    double plotLo = lo - span * (compact ? 0.08 : 0.14);
    if (lo >= 0 && plotLo < 0) plotLo = 0;
    final double plotHi = hi + span * (compact ? 0.12 : 0.22);

    final List<_Tick> altTicks = <_Tick>[];
    final List<_Tick> distTicks = <_Tick>[];
    Rect plot;
    if (compact) {
      plot = Rect.fromLTRB(1.5, 2, math.max(2, size.width - 1.5), math.max(3, size.height - 1));
    } else {
      final double lineHeight = _measure('0', style, scaler).height;
      // Room above for half a label on the top line, below for the distances.
      final double top = math.min(math.max(8.0, lineHeight / 2 + 1), size.height * 0.1);
      final double bottom = math.max(top + 4, size.height - lineHeight - 8);
      final List<(double, String)> alts = _altitudeTicks(
        plotLo,
        plotHi,
        units,
        bottom - top,
        lineHeight * 1.6,
      );
      double gutter = 0;
      final List<Size> altSizes = <Size>[
        for (final (double, String) a in alts) _measure(a.$2, style, scaler),
      ];
      for (final Size s in altSizes) {
        gutter = math.max(gutter, s.width);
      }
      final double left = math.min(gutter + 10, size.width * 0.4);
      plot = Rect.fromLTRB(left, top, math.max(left + 1, size.width - 8), bottom);
      for (int i = 0; i < alts.length; i++) {
        final double y = plot.bottom - (alts[i].$1 - plotLo) / (plotHi - plotLo) * plot.height;
        if (y < plot.top - 2 || y > plot.bottom + 2) continue;
        altTicks.add(_Tick(y, alts[i].$2, altSizes[i]));
      }
      distTicks.addAll(_distanceTicks(geometry.distanceKm, units, plot, size, style, scaler));
    }

    final List<Offset> points = <Offset>[
      for (final ProfilePoint p in profile)
        Offset(
          plot.left + p.t * plot.width,
          plot.bottom - (p.alt - plotLo) / (plotHi - plotLo) * plot.height,
        ),
    ];
    return _ChartLayout._(
      geometry: geometry,
      size: size,
      units: units,
      compact: compact,
      scaler: scaler,
      plot: plot,
      lo: plotLo,
      hi: plotHi,
      points: points,
      line: _smooth(points),
      altTicks: altTicks,
      distTicks: distTicks,
      short: isShort(geometry.distanceKm, units),
    );
  }

  double xAt(double t) => plot.left + t.clamp(0.0, 1.0) * plot.width;

  /// Point on the drawn line at [t].
  Offset pointAt(double t) {
    if (points.length < 2) return points.isEmpty ? plot.center : points.first;
    final double x = t.clamp(0.0, 1.0) * (points.length - 1);
    final int i = math.min(x.floor(), points.length - 2);
    return Offset.lerp(points[i], points[i + 1], x - i)!;
  }

  static Size _measure(String text, TextStyle style, TextScaler scaler) {
    final TextPainter p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final Size s = p.size;
    p.dispose();
    return s;
  }

  /// Round altitudes inside lo..hi (metres), labelled in the user's units,
  /// for a plot [height] pixels tall whose labels need [gap] pixels each:
  /// two or three lines, three where there is room, at steps of one, two or
  /// five times a power of ten. A step of two and a half comes in only when
  /// none of those gives two or three lines, as between 200 and 500 a
  /// count can drop from four to one.
  static List<(double, String)> _altitudeTicks(
    double lo,
    double hi,
    UnitSystem units,
    double height,
    double gap,
  ) {
    final double perMetre = units == UnitSystem.metric ? 1 : _feetPerMetre;
    final double a = lo * perMetre;
    final double b = hi * perMetre;
    if (!(b > a) || !(height > 0)) return const <(double, String)>[];
    bool roomy(double step) => step / (b - a) * height >= gap;
    final int first = (math.log((b - a) / 8) / math.ln10).floor();
    List<double> pick({required bool hug}) {
      List<double> values = const <double>[];
      int best = 99;
      for (int power = first; power <= first + 4; power++) {
        final double scale = math.pow(10, power).toDouble();
        for (final (double m, bool plain) in _altitudeSteps) {
          final double step = m * scale;
          // Whole metres or feet only: a label never needs a decimal point.
          if (step < 1 || !roomy(step)) continue;
          final List<double> found = _steps(a, b, step, hug: hug);
          final int rank = switch (found.length) {
            3 => plain ? 0 : 2,
            2 => plain ? 1 : 3,
            1 => 4,
            _ => 99,
          };
          if (rank < best) {
            best = rank;
            values = found;
          }
        }
      }
      return values;
    }

    List<double> values = pick(hug: false);
    // One label says where the profile is but not how far it climbs; a
    // line on the baseline is the lesser evil.
    if (values.length < 2) {
      final List<double> hugging = pick(hug: true);
      if (hugging.length > values.length) values = hugging;
    }
    final String unit = Fmt.elevationUnit(units);
    return <(double, String)>[
      for (final double v in values) (v / perMetre, '${Fmt.count(v)} $unit'),
    ];
  }

  static const List<(double, bool)> _altitudeSteps = <(double, bool)>[
    (1, true),
    (2, true),
    (2.5, false),
    (5, true),
  ];

  /// Multiples of [step] from [a] to [b]. Unless [hug], one hugging the
  /// baseline is left out: the axis is drawn there anyway.
  static List<double> _steps(double a, double b, double step, {bool hug = false}) {
    final List<double> out = <double>[];
    if (!(step > 0)) return out;
    final double first = (a / step).ceil() * step;
    for (double v = first; v <= b + step * 1e-6 && out.length < 12; v += step) {
      if (!hug && v - a < (b - a) * 0.06) continue;
      out.add(v);
    }
    return out;
  }

  static List<_Tick> _distanceTicks(
    double km,
    UnitSystem units,
    Rect plot,
    Size size,
    TextStyle style,
    TextScaler scaler,
  ) {
    final bool metric = units == UnitSystem.metric;
    final double miles = km * 0.621371;
    final bool small = isShort(km, units);
    final double total = metric
        ? (small ? km * 1000 : km)
        : (small ? miles * 5280 : miles);
    final String unit = small ? Fmt.elevationUnit(units) : Fmt.distanceUnit(units);
    if (!(total > 0)) {
      final Size s = _measure('0 $unit', style, scaler);
      return <_Tick>[_Tick(plot.left - s.width / 2, '0 $unit', s)];
    }
    double step = _nice(total / 5);
    for (int attempt = 0; attempt < 12; attempt++) {
      final List<_Tick> ticks = <_Tick>[];
      final int count = (total / step + 1e-6).floor();
      for (int k = 0; k <= count; k++) {
        final double v = k * step;
        final String number = step < 1 ? _decimal(v, step < 0.1 ? 2 : 1) : Fmt.count(v);
        final String text = k == count ? '$number $unit' : number;
        final Size s = _measure(text, style, scaler);
        final double x = plot.left + v / total * plot.width;
        final double left = (x - s.width / 2).clamp(0.0, math.max(0.0, size.width - s.width));
        ticks.add(_Tick(left, text, s));
      }
      bool clash = false;
      for (int k = 1; k < ticks.length; k++) {
        if (ticks[k].at < ticks[k - 1].at + ticks[k - 1].size.width + 10) {
          clash = true;
          break;
        }
      }
      if (!clash) return ticks;
      step = _nextNice(step);
    }
    final Size s = _measure('0', style, scaler);
    return <_Tick>[_Tick(math.max(0, plot.left - s.width / 2), '0', s)];
  }

  /// [v] to at most [places] decimals, without trailing zeros: 0, 0.5, 1.
  static String _decimal(double v, int places) {
    String text = v.toStringAsFixed(places);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    }
    return text;
  }

  static double _nice(double x) {
    if (!(x > 0) || !x.isFinite) return 1;
    final double p = math.pow(10, (math.log(x) / math.ln10).floor()).toDouble();
    final double m = x / p;
    return (m < 1.5 ? 1 : (m < 3.5 ? 2 : (m < 7.5 ? 5 : 10))) * p;
  }

  static double _nextNice(double step) {
    final double p = math.pow(10, (math.log(step) / math.ln10 + 1e-9).floor()).toDouble();
    final double m = (step / p).roundToDouble();
    return (m < 2 ? 2 : (m < 5 ? 5 : 10)) * p;
  }

  /// A monotone cubic through [p]: smooth, without the overshoot that would
  /// invent climbs and dips between samples.
  static Path _smooth(List<Offset> p) {
    final Path path = Path();
    if (p.isEmpty) return path;
    path.moveTo(p.first.dx, p.first.dy);
    final int n = p.length;
    if (n < 3) {
      for (int i = 1; i < n; i++) {
        path.lineTo(p[i].dx, p[i].dy);
      }
      return path;
    }
    final List<double> d = List<double>.filled(n - 1, 0);
    for (int i = 0; i < n - 1; i++) {
      final double h = p[i + 1].dx - p[i].dx;
      d[i] = h.abs() < 1e-9 ? 0 : (p[i + 1].dy - p[i].dy) / h;
    }
    final List<double> m = List<double>.filled(n, 0);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (int i = 1; i < n - 1; i++) {
      m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
    }
    for (int i = 0; i < n - 1; i++) {
      if (d[i] == 0) {
        m[i] = 0;
        m[i + 1] = 0;
        continue;
      }
      final double a = m[i] / d[i];
      final double b = m[i + 1] / d[i];
      final double s = a * a + b * b;
      if (s > 9) {
        final double k = 3 / math.sqrt(s);
        m[i] = k * a * d[i];
        m[i + 1] = k * b * d[i];
      }
    }
    for (int i = 0; i < n - 1; i++) {
      final double h = p[i + 1].dx - p[i].dx;
      path.cubicTo(
        p[i].dx + h / 3,
        p[i].dy + m[i] * h / 3,
        p[i + 1].dx - h / 3,
        p[i + 1].dy - m[i + 1] * h / 3,
        p[i + 1].dx,
        p[i + 1].dy,
      );
    }
    return path;
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.layout,
    required this.colors,
    required this.color,
    required this.progress,
    required this.marks,
  });

  final _ChartLayout layout;
  final PgColors colors;
  final Color color;
  final double? progress;
  final List<double> marks;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect plot = layout.plot;
    final bool dark = colors.isDark;
    if (!layout.compact) {
      final Paint grid = Paint()
        ..color = colors.line.withValues(alpha: dark ? 0.7 : 0.85)
        ..strokeWidth = 1;
      for (final _Tick t in layout.altTicks) {
        canvas.drawLine(Offset(plot.left, t.at), Offset(plot.right, t.at), grid);
      }
      canvas.drawLine(
        Offset(plot.left, plot.bottom),
        Offset(plot.right, plot.bottom),
        Paint()
          ..color = colors.line
          ..strokeWidth = 1.2,
      );
    }

    final Path fill = Path.from(layout.line)
      ..lineTo(plot.right, plot.bottom)
      ..lineTo(plot.left, plot.bottom)
      ..close();
    final Rect shade = Rect.fromLTRB(plot.left, plot.top, plot.right, plot.bottom);
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: dark ? 0.34 : 0.26),
            color.withValues(alpha: dark ? 0.04 : 0.03),
          ],
        ).createShader(shade),
    );

    final double? p = progress;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = layout.compact ? 1.8 : 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (p != null) {
      final double x = layout.xAt(p);
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, x, size.height));
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              color.withValues(alpha: dark ? 0.62 : 0.5),
              color.withValues(alpha: dark ? 0.16 : 0.12),
            ],
          ).createShader(shade),
      );
      canvas.drawPath(layout.line, stroke);
      canvas.restore();
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(x, 0, size.width, size.height));
      canvas.drawPath(
        layout.line,
        stroke..color = color.withValues(alpha: 0.55),
      );
      canvas.restore();
      stroke.color = color;
    } else {
      canvas.drawPath(layout.line, stroke);
    }

    if (!layout.compact) {
      final Paint tick = Paint()
        ..color = colors.ink.withValues(alpha: 0.72)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final double t in marks) {
        if (!t.isFinite) continue;
        final Offset at = layout.pointAt(t);
        canvas.drawLine(at.translate(0, -5), at.translate(0, 5), tick);
      }
    }

    if (p != null) {
      final Offset at = layout.pointAt(p);
      final double r = layout.compact ? 3.4 : 5;
      canvas.drawCircle(at, r + 2, Paint()..color = colors.surface);
      canvas.drawCircle(at, r, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      !identical(old.layout, layout) ||
      !identical(old.colors, colors) ||
      old.color != color ||
      old.progress != progress ||
      !_sameMarks(old.marks, marks);

  static bool _sameMarks(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _ScrubPainter extends CustomPainter {
  _ScrubPainter({required this.layout, required this.t, required this.colors, required this.color});

  final _ChartLayout layout;
  final double t;
  final PgColors colors;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect plot = layout.plot;
    final double x = layout.xAt(t);
    canvas.drawLine(
      Offset(x, plot.top),
      Offset(x, plot.bottom),
      Paint()
        ..color = colors.ink.withValues(alpha: 0.4)
        ..strokeWidth = 1,
    );
    final Offset at = layout.pointAt(t);
    canvas.drawCircle(at, 9, Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawCircle(at, 6.5, Paint()..color = colors.surface);
    canvas.drawCircle(at, 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ScrubPainter old) =>
      !identical(old.layout, layout) ||
      old.t != t ||
      !identical(old.colors, colors) ||
      old.color != color;
}

/// Places the readout beside the hairline at the top of the plot, kept
/// inside the chart.
class _ReadoutLayout extends SingleChildLayoutDelegate {
  _ReadoutLayout(this.x, this.dotY, this.plot);

  /// The hairline.
  final double x;

  /// How far down the dot on the line is.
  final double dotY;
  final Rect plot;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const double gap = 10;
    double left = x + gap;
    if (left + childSize.width > size.width) left = x - gap - childSize.width;
    left = left.clamp(0.0, math.max(0.0, size.width - childSize.width));
    double top = math.max(0.0, math.min(plot.top, size.height - childSize.height));
    // Too wide for either side of the hairline, as on a narrow chart at a
    // large text size: it goes to the bottom of the plot when it would
    // otherwise hide the dot it describes.
    final bool overHairline = left < x + gap && left + childSize.width > x - gap;
    if (overHairline && dotY < top + childSize.height + gap) {
      top = math.max(
        0.0,
        math.min(plot.bottom - childSize.height, size.height - childSize.height),
      );
    }
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_ReadoutLayout old) =>
      old.x != x || old.dotY != dotY || old.plot != plot;
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.geometry,
    required this.layout,
    required this.t,
    required this.units,
    required this.scaler,
  });

  final RouteGeometry geometry;
  final _ChartLayout layout;
  final double t;
  final UnitSystem units;
  final TextScaler scaler;

  /// Altitude on the drawn profile at [t].
  static double _altAt(List<ProfilePoint> profile, double t) {
    if (profile.length < 2) return profile.isEmpty ? 0 : profile.first.alt;
    final double x = t.clamp(0.0, 1.0) * (profile.length - 1);
    final int i = math.min(x.floor(), profile.length - 2);
    final double f = x - i;
    return profile[i].alt + (profile[i + 1].alt - profile[i].alt) * f;
  }

  /// Gradient in percent around [t], over a window wide enough that the
  /// figure describes the slope rather than one bump.
  static double gradeAt(RouteGeometry g, double t) {
    final double km = g.distanceKm;
    if (!(km > 0)) return 0;
    final double w = math.max(0.015, 0.05 / km);
    final double a = (t - w).clamp(0.0, 1.0);
    final double b = (t + w).clamp(0.0, 1.0);
    if (b - a <= 0) return 0;
    final double rise = _altAt(g.profile, b) - _altAt(g.profile, a);
    final double run = (b - a) * km * 1000;
    final double grade = rise / run * 100;
    return grade.isFinite ? grade : 0;
  }

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    final double km = geometry.distanceKm * t.clamp(0.0, 1.0);
    // In the axis's units: tenths of a kilometre would barely change along
    // a short route.
    final String distance = layout.short
        ? Fmt.elevation(km * 1000, units)
        : Fmt.distance(km, units);
    final double alt = _altAt(geometry.profile, t);
    final double grade = gradeAt(geometry, t);
    final int rounded = grade.abs().round();
    final IconData icon = rounded == 0
        ? Icons.trending_flat
        : (grade > 0 ? Icons.trending_up : Icons.trending_down);
    final TextStyle strong = TextStyle(
      fontFamily: PgFonts.ui,
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: c.ink,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final TextStyle soft = strong.copyWith(fontWeight: FontWeight.w600, color: c.inkSoft);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Rd.sm),
        border: Border.all(color: c.line),
        boxShadow: PgShadows.soft(c),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x2, vertical: 5),
        // Shrunk as a whole in a chart too narrow for it, rather than cut
        // off: every part of the readout means something.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '$distance · ${Fmt.elevation(alt, units)}',
                maxLines: 1,
                textScaler: scaler,
                style: strong,
              ),
              const SizedBox(width: 6),
              Icon(icon, size: scaler.scale(14), color: c.inkSoft),
              const SizedBox(width: 2),
              Text(
                '$rounded%',
                maxLines: 1,
                textScaler: scaler,
                style: soft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
