import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/layout.dart';

// ---------------------------------------------------------------------------
// Segmented control
// ---------------------------------------------------------------------------

/// One option of a [PgSegmented].
@immutable
class PgSegment<T> {
  const PgSegment(this.value, this.label, {this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// A segmented control for two to four options, with a thumb that slides to
/// the chosen one.
///
/// It fills the width it is given and splits it evenly. Labels that do not
/// fit their share shrink rather than wrap.
class PgSegmented<T> extends StatelessWidget {
  const PgSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  final List<PgSegment<T>> segments;

  /// The chosen option. If it matches no segment, no thumb is drawn.
  final T value;

  /// Called with the tapped option when it differs from [value]. Null
  /// disables the control.
  final ValueChanged<T>? onChanged;

  static const double _trackHeight = 44;
  static const double _thumbInset = 3;

  /// The sliding thumb. Disabled, it sinks halfway into the track and loses
  /// its shadow, so the control no longer looks pressable.
  static BoxDecoration _thumb(PgColors pg, {required bool enabled}) {
    final radius = BorderRadius.circular(Rd.pill);
    if (pg.isDark) {
      // The dark surface is darker than the track and would read as a hole:
      // the thumb is lifted with ink instead.
      return BoxDecoration(
        color: Color.alphaBlend(
          pg.ink.withValues(alpha: enabled ? 0.12 : 0.05),
          pg.surfaceAlt,
        ),
        borderRadius: radius,
      );
    }
    if (!enabled) {
      return BoxDecoration(
        color: Color.alphaBlend(
          pg.surface.withValues(alpha: 0.5),
          pg.surfaceAlt,
        ),
        borderRadius: radius,
      );
    }
    return BoxDecoration(
      color: pg.surface,
      borderRadius: radius,
      border: Border.all(color: pg.line),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: pg.shadow.withValues(alpha: pg.shadow.a * 0.6),
          blurRadius: 5,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Checked here rather than in the constructor so it can stay const.
    assert(
      segments.length >= 2 && segments.length <= 4,
      'a segmented control takes two to four options',
    );
    final pg = context.pg;
    final tt = context.tt;
    final bool enabled = onChanged != null;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final int count = segments.length;
    final int index = segments.indexWhere(
      (PgSegment<T> segment) => segment.value == value,
    );
    const double edge = (kMinInteractiveDimension - _trackHeight) / 2;

    return Semantics(
      container: true,
      child: SizedBox(
        height: kMinInteractiveDimension,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              top: edge,
              bottom: edge,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pg.surfaceAlt,
                  borderRadius: BorderRadius.circular(Rd.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_thumbInset),
                  child: index < 0
                      ? null
                      : AnimatedAlign(
                          duration: reduceMotion ? Duration.zero : Mo.base,
                          curve: Mo.emphasized,
                          alignment: AlignmentDirectional(
                            -1 + 2 * index / (count - 1),
                            0,
                          ),
                          child: FractionallySizedBox(
                            widthFactor: 1 / count,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: _thumb(pg, enabled: enabled),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _thumbInset),
              child: Material(
                type: MaterialType.transparency,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: _SegmentButton(
                          label: segments[i].label,
                          icon: segments[i].icon,
                          selected: i == index,
                          enabled: enabled,
                          style: tt.labelLarge!,
                          onTap: !enabled || i == index
                              ? null
                              : () => onChanged!(segments[i].value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.style,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool enabled;
  final TextStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color color = !enabled
        ? pg.inkFaint
        : (selected ? pg.ink : pg.inkSoft);
    const double edge =
        (kMinInteractiveDimension - PgSegmented._trackHeight) / 2 +
        PgSegmented._thumbInset;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      child: FocusRing(
        inset: const EdgeInsets.symmetric(vertical: edge),
        gap: 1,
        child: InkWell(
          onTap: onTap,
          // Keeps hover and focus washes inside the thumb's outline.
          customBorder: const InsetPill(EdgeInsets.symmetric(vertical: edge)),
          overlayColor: pgStateLayer(pg.ink),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x2),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, size: 18, color: color),
                        const SizedBox(width: 6),
                      ],
                      AnimatedDefaultTextStyle(
                        duration: reduceMotion ? Duration.zero : Mo.fast,
                        style: style.copyWith(
                          color: color,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                        child: Text(label, maxLines: 1, softWrap: false),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rating
// ---------------------------------------------------------------------------

/// Five stars filled to [rating] in half steps, optionally followed by the
/// number and by how many people rated.
class RatingStars extends StatelessWidget {
  const RatingStars(
    this.rating, {
    super.key,
    this.count,
    this.showValue = false,
    this.size = 16,
  });

  /// 0 to 5. Zero means not rated yet.
  final double rating;

  /// Number of ratings, shown in brackets after the stars.
  final int? count;

  /// Whether the rating is also written as a number, e.g. "4.5".
  final bool showValue;

  /// Size of one star.
  final double size;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    // An average over no ratings comes out as NaN: treat it as unrated
    // rather than throwing on the rounding below.
    final double value = rating.isFinite ? rating.clamp(0.0, 5.0) : 0;
    final double shown = (value * 2).round() / 2;
    final bool rated = value > 0;
    final TextStyle? text = size >= 20 ? tt.labelLarge : tt.labelMedium;

    Widget row(Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 5; i++)
          Icon(Icons.star_rounded, size: size, color: color),
      ],
    );

    final String spoken;
    if (!rated) {
      spoken = 'Not rated yet';
    } else {
      final written = value.toStringAsFixed(1);
      spoken = count == null
          ? 'Rated $written out of 5'
          : 'Rated $written out of 5 by '
                '${Fmt.plural(count!, 'person', 'people')}';
    }

    return Semantics(
      label: spoken,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              children: <Widget>[
                row(pg.line),
                ClipRect(
                  clipper: _FractionClipper(
                    shown / 5,
                    Directionality.of(context),
                  ),
                  child: row(pg.marigold),
                ),
              ],
            ),
            if (showValue && rated) ...<Widget>[
              const SizedBox(width: 6),
              Text(
                value.toStringAsFixed(1),
                maxLines: 1,
                softWrap: false,
                style: text?.copyWith(
                  color: pg.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (count != null && rated) ...<Widget>[
              const SizedBox(width: 4),
              Text(
                '(${Fmt.compact(count!)})',
                maxLines: 1,
                softWrap: false,
                style: text?.copyWith(
                  color: pg.inkFaint,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FractionClipper extends CustomClipper<Rect> {
  const _FractionClipper(this.fraction, this.direction);
  final double fraction;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    final width = size.width * fraction;
    return direction == TextDirection.rtl
        ? Rect.fromLTWH(size.width - width, 0, width, size.height)
        : Rect.fromLTWH(0, 0, width, size.height);
  }

  @override
  bool shouldReclip(_FractionClipper oldClipper) =>
      oldClipper.fraction != fraction || oldClipper.direction != direction;
}

// ---------------------------------------------------------------------------
// Best months
// ---------------------------------------------------------------------------

/// The twelve month initials in a row, with the good months of a route
/// banded together and set bold.
class BestMonthsRow extends StatelessWidget {
  const BestMonthsRow(this.months, {super.key, this.current});

  /// The good months, as numbers from 1 (January) to 12.
  final List<int> months;

  /// The month it is now, marked with a small dot. Pass `Demo.now.month`.
  final int? current;

  static const double _bandHeight = 28;

  /// "October to February", "March, and June to August", "All year".
  static String describe(List<int> months) {
    final good = <bool>[for (var m = 1; m <= 12; m++) months.contains(m)];
    if (!good.contains(true)) return 'No best months given';
    if (!good.contains(false)) return 'All year';
    // Start reading at the first good month after a gap, so that a season
    // running over the new year comes out as one stretch.
    var start = 0;
    while (!(good[start] && !good[(start + 11) % 12])) {
      start++;
    }
    final parts = <String>[];
    var i = 0;
    while (i < 12) {
      final from = (start + i) % 12;
      if (!good[from]) {
        i++;
        continue;
      }
      var length = 1;
      while (i + length < 12 && good[(start + i + length) % 12]) {
        length++;
      }
      final to = (from + length - 1) % 12;
      parts.add(
        length == 1
            ? Fmt.monthName(from + 1)
            : '${Fmt.monthName(from + 1)} to ${Fmt.monthName(to + 1)}',
      );
      i += length;
    }
    if (parts.length == 1) return parts.first;
    final head = parts.sublist(0, parts.length - 1).join(', ');
    return '$head, and ${parts.last}';
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final good = <bool>[for (var m = 1; m <= 12; m++) months.contains(m)];
    final now = current;

    return Semantics(
      label: 'Best months: ${describe(months)}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CustomPaint(
              painter: _MonthBandPainter(
                good,
                pg.pineSoft,
                Directionality.of(context),
              ),
              child: SizedBox(
                height: _bandHeight,
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < 12; i++)
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Fmt.monthLetter(i + 1),
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: PgFonts.ui,
                                fontSize: 12,
                                height: 1.2,
                                fontWeight: good[i]
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: good[i] ? pg.onPineSoft : pg.inkFaint,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (now != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < 12; i++)
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: i == now - 1
                                  ? pg.geru
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthBandPainter extends CustomPainter {
  const _MonthBandPainter(this.good, this.color, this.direction);
  final List<bool> good;
  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 12;
    final paint = Paint()..color = color;
    var i = 0;
    while (i < 12) {
      if (!good[i]) {
        i++;
        continue;
      }
      var end = i;
      while (end + 1 < 12 && good[end + 1]) {
        end++;
      }
      var left = i * cell + 1;
      var right = (end + 1) * cell - 1;
      if (direction == TextDirection.rtl) {
        final mirrored = size.width - left;
        left = size.width - right;
        right = mirrored;
      }
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          0,
          right,
          size.height,
          Radius.circular(size.height / 2),
        ),
        paint,
      );
      i = end + 1;
    }
  }

  @override
  bool shouldRepaint(_MonthBandPainter oldDelegate) =>
      !listEquals(oldDelegate.good, good) ||
      oldDelegate.color != color ||
      oldDelegate.direction != direction;
}

// ---------------------------------------------------------------------------
// Progress ring
// ---------------------------------------------------------------------------

/// A circular progress ring with round caps and room for a [child] in the
/// middle. For goals: "62 of 100 km".
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 96,
    this.strokeWidth = 8,
    this.color,
    this.trackColor,
    this.child,
    this.semanticLabel,
  });

  /// 0 to 1. Values outside are clamped; a goal that is beaten shows a full
  /// ring.
  final double progress;

  /// Outer diameter.
  final double size;
  final double strokeWidth;

  /// Colour of the arc. Defaults to geru.
  final Color? color;

  /// Colour of the ring under the arc. Defaults to a soft tint of [color].
  final Color? trackColor;

  /// Shown in the middle, e.g. a value over a caption. It is scaled down
  /// when it does not fit inside the ring, as with large text.
  final Widget? child;

  /// What the ring measures, for screen readers. The percentage is added.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double target = progress.isNaN ? 0 : progress.clamp(0.0, 1.0);
    final Color arc = color ?? pg.geru;

    return Semantics(
      label: semanticLabel,
      value: '${(target * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: reduceMotion ? target : 0, end: target),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Mo.ease,
        builder: (BuildContext context, double value, Widget? child) {
          return CustomPaint(
            painter: _RingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              color: arc,
              trackColor: trackColor ?? pg.soft(arc),
            ),
            child: child,
          );
        },
        child: SizedBox.square(
          dimension: size,
          child: Padding(
            padding: EdgeInsets.all(strokeWidth + 4),
            child: Center(
              child: child == null
                  ? null
                  : FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, paint..color = trackColor);
    if (progress <= 0) return;
    paint.color = color;
    if (progress >= 1) {
      canvas.drawCircle(center, radius, paint);
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

// ---------------------------------------------------------------------------
// Month bars
// ---------------------------------------------------------------------------

/// A twelve-bar chart, one bar a month, with the month initials underneath.
///
/// One bar can be highlighted and carry a label ([valueLabel], e.g. "86 km").
/// Bars grow in when the chart first appears and glide to their new heights
/// when [values] change. With [onChanged] the chart becomes a control: tap
/// or drag across it (or use the arrow keys) to move the highlight.
class MonthBars extends StatefulWidget {
  const MonthBars({
    super.key,
    required this.values,
    this.highlight,
    this.valueLabel,
    this.onChanged,
    this.height = 132,
    this.color,
    this.semanticLabel = 'By month',
  });

  /// January to December. Only their proportions matter.
  final List<double> values;

  /// Index (0 to 11) of the bar drawn in the accent colour; the others step
  /// back. Null draws every bar in the accent.
  final int? highlight;

  /// Text above the highlighted bar.
  final String? valueLabel;

  /// Called with the index of the month the user picked.
  final ValueChanged<int>? onChanged;

  /// Height of the bars' area, label included, without the month initials.
  final double height;

  /// Accent colour. Defaults to geru.
  final Color? color;

  /// What the chart shows, for screen readers.
  final String semanticLabel;

  @override
  State<MonthBars> createState() => _MonthBarsState();
}

class _MonthBarsState extends State<MonthBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  List<double> _from = List<double>.filled(12, 0);
  late List<double> _to = _normalised(widget.values);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Checked here rather than in the constructor so it can stay const.
    assert(widget.values.length == 12, 'one value for each month');
  }

  static List<double> _normalised(List<double> values) {
    final top = values.fold<double>(
      0,
      (double a, double b) => b.isFinite ? math.max(a, b) : a,
    );
    if (top <= 0) return List<double>.filled(12, 0);
    return <double>[
      for (final v in values) v.isFinite ? (v / top).clamp(0.0, 1.0) : 0,
    ];
  }

  /// How far bar [i] has got: bars start one after another, left to right.
  double _progress(int i) {
    const spread = 0.35;
    final start = spread * i / 11;
    final t = ((_controller.value - start) / (1 - spread)).clamp(0.0, 1.0);
    return Mo.ease.transform(t);
  }

  List<double> get _current => <double>[
    for (var i = 0; i < 12; i++) lerpDouble(_from[i], _to[i], _progress(i))!,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(MonthBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(widget.values.length == 12, 'one value for each month');
    if (listEquals(oldWidget.values, widget.values)) return;
    _from = _current;
    _to = _normalised(widget.values);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pick(int index) {
    final clamped = index.clamp(0, 11);
    if (clamped != widget.highlight) widget.onChanged?.call(clamped);
  }

  void _pickAt(Offset local) {
    final width = context.size?.width ?? 0;
    if (width <= 0) return;
    final fraction = Directionality.of(context) == TextDirection.rtl
        ? 1 - local.dx / width
        : local.dx / width;
    _pick((fraction * 12).floor());
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final current = widget.highlight ?? 0;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _pick(current + (rtl ? -1 : 1));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _pick(current + (rtl ? 1 : -1));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final accent = widget.color ?? pg.geru;
    final highlight = widget.highlight;
    final interactive = widget.onChanged != null;
    final direction = Directionality.of(context);
    final labelStyle = tt.labelMedium!.copyWith(
      color: pg.ink,
      fontWeight: FontWeight.w700,
    );
    // The months around the highlighted one step back. On a light page a
    // pale tint of the accent does that; on a dark one any dim tint of a warm
    // accent turns brown, so the bars go to a grey that keeps only a hint of
    // its hue.
    final Color restColor = pg.isDark
        ? HSLColor.fromColor(accent)
              .withSaturation(0.16)
              .withLightness(0.33)
              .toColor()
        : Color.alphaBlend(accent.withValues(alpha: 0.26), pg.surface);
    // Room kept free above the tallest bar for the value label.
    final headroom = widget.valueLabel == null
        ? 0.0
        : MediaQuery.textScalerOf(context).scale(labelStyle.fontSize!) *
                  labelStyle.height! +
              6;

    final Widget chart = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? label) {
              final heights = _current;
              return CustomPaint(
                painter: _BarsPainter(
                  heights: heights,
                  highlight: highlight,
                  headroom: headroom,
                  color: accent,
                  restColor: restColor,
                  direction: direction,
                ),
                child: label == null || highlight == null
                    ? const SizedBox.expand()
                    : CustomSingleChildLayout(
                        delegate: _BarLabelDelegate(
                          index: highlight,
                          heights: heights,
                          headroom: headroom,
                          direction: direction,
                        ),
                        child: Opacity(
                          opacity: _progress(highlight),
                          child: label,
                        ),
                      ),
              );
            },
            child: widget.valueLabel == null
                ? null
                : Text(
                    widget.valueLabel!,
                    maxLines: 1,
                    softWrap: false,
                    style: labelStyle,
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            for (var i = 0; i < 12; i++)
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Fmt.monthLetter(i + 1),
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: PgFonts.ui,
                        fontSize: 11.5,
                        height: 1.3,
                        fontWeight: i == highlight
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: i == highlight ? pg.ink : pg.inkFaint,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    final String? spokenValue = highlight == null
        ? null
        : (widget.valueLabel == null
              ? Fmt.monthName(highlight + 1)
              : '${Fmt.monthName(highlight + 1)}, ${widget.valueLabel}');

    if (!interactive) {
      return Semantics(
        label: widget.semanticLabel,
        value: spokenValue,
        child: ExcludeSemantics(child: chart),
      );
    }

    // As a slider it moves one month at a time, and says where it would go.
    final bool canIncrease = highlight == null || highlight < 11;
    final bool canDecrease = highlight == null || highlight > 0;
    return Semantics(
      label: widget.semanticLabel,
      value: spokenValue,
      increasedValue: highlight != null && canIncrease
          ? Fmt.monthName(highlight + 2)
          : null,
      decreasedValue: highlight != null && canDecrease
          ? Fmt.monthName(highlight)
          : null,
      slider: true,
      onIncrease: canIncrease ? () => _pick((highlight ?? -1) + 1) : null,
      onDecrease: canDecrease ? () => _pick((highlight ?? 12) - 1) : null,
      child: FocusRing(
        borderRadius: BorderRadius.circular(Rd.sm),
        gap: 4,
        child: Focus(
          onKeyEvent: _onKey,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails details) =>
                _pickAt(details.localPosition),
            onHorizontalDragStart: (DragStartDetails details) =>
                _pickAt(details.localPosition),
            onHorizontalDragUpdate: (DragUpdateDetails details) =>
                _pickAt(details.localPosition),
            child: ExcludeSemantics(child: chart),
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter({
    required this.heights,
    required this.highlight,
    required this.headroom,
    required this.color,
    required this.restColor,
    required this.direction,
  });

  final List<double> heights;
  final int? highlight;
  final double headroom;
  final Color color;
  final Color restColor;
  final TextDirection direction;

  /// An empty month still shows a stub, so the row of twelve stays readable.
  static const double stub = 4;

  static double barWidth(double cell) => math.min(cell * 0.62, 22);

  static double barHeight(double value, double areaHeight, double headroom) =>
      math.max(stub, value * (areaHeight - headroom));

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 12;
    final width = barWidth(cell);
    final paint = Paint();
    for (var i = 0; i < 12; i++) {
      final slot = direction == TextDirection.rtl ? 11 - i : i;
      final h = barHeight(heights[i], size.height, headroom);
      final left = slot * cell + (cell - width) / 2;
      final top = Radius.circular(math.min(width / 2, 6));
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          left,
          size.height - h,
          left + width,
          size.height,
          topLeft: top,
          topRight: top,
          bottomLeft: const Radius.circular(2),
          bottomRight: const Radius.circular(2),
        ),
        // With no month picked, every bar is data and none steps back.
        paint..color = highlight == null || i == highlight ? color : restColor,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) =>
      !listEquals(oldDelegate.heights, heights) ||
      oldDelegate.highlight != highlight ||
      oldDelegate.headroom != headroom ||
      oldDelegate.color != color ||
      oldDelegate.restColor != restColor ||
      oldDelegate.direction != direction;
}

/// Centres the value label over its bar, without letting it leave the chart
/// or sit on a taller neighbour that it reaches over.
class _BarLabelDelegate extends SingleChildLayoutDelegate {
  const _BarLabelDelegate({
    required this.index,
    required this.heights,
    required this.headroom,
    required this.direction,
  });

  final int index;

  /// Every bar's current height, 0 to 1, January first.
  final List<double> heights;
  final double headroom;
  final TextDirection direction;

  static const double _clearance = 4;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final cell = size.width / 12;
    final barWidth = _BarsPainter.barWidth(cell);
    int slot(int i) => direction == TextDirection.rtl ? 11 - i : i;
    final centre = (slot(index) + 0.5) * cell;
    final double x = (centre - childSize.width / 2)
        .clamp(0.0, math.max(0.0, size.width - childSize.width))
        .toDouble();
    // The label sits above the highest bar under any part of it.
    var top = size.height;
    for (var i = 0; i < heights.length; i++) {
      final left = slot(i) * cell + (cell - barWidth) / 2;
      if (left >= x + childSize.width || left + barWidth <= x) continue;
      final bar = _BarsPainter.barHeight(heights[i], size.height, headroom);
      top = math.min(top, size.height - bar);
    }
    final y = math.max(0.0, top - childSize.height - _clearance);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_BarLabelDelegate oldDelegate) =>
      oldDelegate.index != index ||
      !listEquals(oldDelegate.heights, heights) ||
      oldDelegate.headroom != headroom ||
      oldDelegate.direction != direction;
}

// ---------------------------------------------------------------------------
// Share bar
// ---------------------------------------------------------------------------

/// One part of a [ShareBar].
@immutable
class ShareSegment {
  const ShareSegment(this.label, this.share, {this.color});

  final String label;

  /// This part's share of the whole. Shares are normalised, so they need not
  /// sum to exactly one.
  final double share;

  /// Colour of the part. Left out, the bar picks one from the palette.
  final Color? color;
}

/// A single horizontal stacked bar with a legend underneath, for parts that
/// make up a whole: surfaces, way types, sports.
///
/// The named constructors take a route's share map directly and give every
/// kind the same colour wherever it appears.
class ShareBar extends StatelessWidget {
  /// A bar of arbitrary [segments], drawn in the order given.
  const ShareBar(
    List<ShareSegment> this.segments, {
    super.key,
    this.height = 12,
    this.showLegend = true,
  }) : _surfaces = null,
       _wayTypes = null,
       _sports = null;

  /// What a route is made of underfoot, biggest share first.
  const ShareBar.surfaces(
    Map<Surface, double> shares, {
    super.key,
    this.height = 12,
    this.showLegend = true,
  }) : segments = null,
       _surfaces = shares,
       _wayTypes = null,
       _sports = null;

  /// The kinds of way a route follows, biggest share first.
  const ShareBar.wayTypes(
    Map<WayType, double> shares, {
    super.key,
    this.height = 12,
    this.showLegend = true,
  }) : segments = null,
       _surfaces = null,
       _wayTypes = shares,
       _sports = null;

  /// How a total splits across sports, biggest share first.
  const ShareBar.sports(
    Map<Sport, double> shares, {
    super.key,
    this.height = 12,
    this.showLegend = true,
  }) : segments = null,
       _surfaces = null,
       _wayTypes = null,
       _sports = shares;

  /// The parts, when the bar was built with the default constructor.
  final List<ShareSegment>? segments;
  final Map<Surface, double>? _surfaces;
  final Map<WayType, double>? _wayTypes;
  final Map<Sport, double>? _sports;

  /// Thickness of the bar.
  final double height;

  /// Whether the legend (dot, label, percentage) is shown under the bar.
  final bool showLegend;

  static Color _surfaceColor(PgColors pg, Surface surface) {
    switch (surface) {
      case Surface.trail:
        return pg.hike;
      case Surface.rocky:
        return pg.inkFaint;
      case Surface.forestRoad:
        return pg.pine;
      case Surface.gravel:
        return pg.mtb;
      case Surface.asphalt:
        return pg.ink;
      case Surface.steps:
        return pg.geru;
      case Surface.sand:
        return pg.marigold;
      case Surface.grass:
        return Color.lerp(pg.hike, pg.marigold, 0.55)!;
    }
  }

  static Color _wayColor(PgColors pg, WayType way) {
    switch (way) {
      case WayType.footpath:
        return pg.hike;
      case WayType.mountainPath:
        return pg.geru;
      case WayType.forestTrack:
        return pg.pine;
      case WayType.singletrack:
        return pg.mtb;
      case WayType.cycleway:
        return pg.ride;
      case WayType.road:
        return pg.ink;
      case WayType.stairs:
        return pg.run;
    }
  }

  static List<Color> _palette(PgColors pg) => <Color>[
    pg.pine,
    pg.geru,
    pg.marigold,
    pg.water,
    pg.run,
    pg.mtb,
    pg.inkFaint,
  ];

  List<ShareSegment> _resolve(PgColors pg) {
    List<ShareSegment> sorted<K>(
      Map<K, double> shares,
      String Function(K key) label,
      Color Function(K key) color,
    ) {
      final entries = shares.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return <ShareSegment>[
        for (final e in entries)
          ShareSegment(label(e.key), e.value, color: color(e.key)),
      ];
    }

    final List<ShareSegment> raw;
    if (_surfaces != null) {
      raw = sorted<Surface>(
        _surfaces,
        (Surface s) => s.label,
        (Surface s) => _surfaceColor(pg, s),
      );
    } else if (_wayTypes != null) {
      raw = sorted<WayType>(
        _wayTypes,
        (WayType w) => w.label,
        (WayType w) => _wayColor(pg, w),
      );
    } else if (_sports != null) {
      raw = sorted<Sport>(_sports, (Sport s) => s.gerund, pg.sport);
    } else {
      raw = segments ?? const <ShareSegment>[];
    }

    final palette = _palette(pg);
    final kept = raw
        .where((ShareSegment s) => s.share.isFinite && s.share > 0)
        .toList();
    final total = kept.fold<double>(
      0,
      (double a, ShareSegment s) => a + s.share,
    );
    return <ShareSegment>[
      for (var i = 0; i < kept.length; i++)
        ShareSegment(
          kept[i].label,
          kept[i].share / total,
          color: kept[i].color ?? palette[i % palette.length],
        ),
    ];
  }

  /// Whole percentages that add up to exactly 100.
  static List<int> _percentages(List<ShareSegment> parts) {
    final exact = <double>[for (final p in parts) p.share * 100];
    final whole = <int>[for (final e in exact) e.floor()];
    var missing = 100 - whole.fold<int>(0, (int a, int b) => a + b);
    final order = List<int>.generate(parts.length, (int i) => i)
      ..sort(
        (int a, int b) => (exact[b] - whole[b]).compareTo(exact[a] - whole[a]),
      );
    for (final i in order) {
      if (missing <= 0) break;
      whole[i]++;
      missing--;
    }
    return whole;
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final parts = _resolve(pg);
    final percent = _percentages(parts);

    final Widget bar = SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SharePainter(
          shares: <double>[for (final p in parts) p.share],
          colors: <Color>[for (final p in parts) p.color!],
          emptyColor: pg.surfaceAlt,
          direction: Directionality.of(context),
        ),
      ),
    );

    final spoken = <String>[
      for (var i = 0; i < parts.length; i++) '${parts[i].label} ${percent[i]}%',
    ].join(', ');

    return Semantics(
      label: spoken,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            bar,
            if (showLegend && parts.isNotEmpty) ...<Widget>[
              const SizedBox(height: Sp.x3),
              Wrap(
                spacing: Sp.x4,
                runSpacing: 6,
                children: <Widget>[
                  for (var i = 0; i < parts.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: parts[i].color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            parts[i].label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: tt.labelMedium?.copyWith(
                              color: pg.inkSoft,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${percent[i]}%',
                          maxLines: 1,
                          softWrap: false,
                          style: tt.labelMedium?.copyWith(
                            color: pg.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SharePainter extends CustomPainter {
  const _SharePainter({
    required this.shares,
    required this.colors,
    required this.emptyColor,
    required this.direction,
  });

  final List<double> shares;
  final List<Color> colors;
  final Color emptyColor;
  final TextDirection direction;

  static const double _gap = 2;

  /// Even the smallest share stays wide enough to see.
  static const double _minWidth = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final cap = Radius.circular(size.height / 2);
    const inner = Radius.circular(1.5);
    final paint = Paint();
    if (shares.isEmpty) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, cap),
        paint..color = emptyColor,
      );
      return;
    }
    final count = shares.length;
    final free = size.width - _gap * (count - 1);
    final floor = math.min(_minWidth, free / count);
    final stretch = free - floor * count;
    var x = 0.0;
    for (var i = 0; i < count; i++) {
      final w = floor + stretch * shares[i];
      final first = i == 0;
      final last = i == count - 1;
      final rtl = direction == TextDirection.rtl;
      final left = rtl ? size.width - x - w : x;
      final atLeft = rtl ? last : first;
      final atRight = rtl ? first : last;
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          left,
          0,
          left + w,
          size.height,
          topLeft: atLeft ? cap : inner,
          bottomLeft: atLeft ? cap : inner,
          topRight: atRight ? cap : inner,
          bottomRight: atRight ? cap : inner,
        ),
        paint..color = colors[i],
      );
      x += w + _gap;
    }
  }

  @override
  bool shouldRepaint(_SharePainter oldDelegate) =>
      !listEquals(oldDelegate.shares, shares) ||
      !listEquals(oldDelegate.colors, colors) ||
      oldDelegate.emptyColor != emptyColor ||
      oldDelegate.direction != direction;
}

// ---------------------------------------------------------------------------
// Page dots
// ---------------------------------------------------------------------------

/// The row of dots under a carousel: the current page is a short bar.
class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.index,
    this.color,
    this.restColor,
  });

  /// Number of pages.
  final int count;

  /// The current page, from 0.
  final int index;

  /// Colour of the current page's bar. Defaults to geru.
  final Color? color;

  /// Colour of the other dots. Defaults to a faint ink; over pictures pass
  /// a translucent light colour.
  final Color? restColor;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Page ${index + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: reduceMotion ? Duration.zero : Mo.base,
              curve: Mo.ease,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == index
                    ? (color ?? pg.geru)
                    : (restColor ?? pg.inkFaint.withValues(alpha: 0.35)),
                borderRadius: BorderRadius.circular(Rd.pill),
              ),
            ),
        ],
      ),
    );
  }
}
