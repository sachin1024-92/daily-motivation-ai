import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// Sizes of a [StatTile].
enum StatSize {
  /// In card footers and dense grids.
  small(value: 17, unit: 12, gap: 1),

  /// The default: detail pages and stat strips.
  medium(value: 22, unit: 13, gap: 2),

  /// The headline figure of a screen.
  large(value: 34, unit: 16, gap: 3);

  const StatSize({required this.value, required this.unit, required this.gap});

  /// Font size of the value.
  final double value;

  /// Font size of the unit.
  final double unit;

  /// Space between the label and the value.
  final double gap;
}

/// The overline above a statistic, with an optional small icon before it.
class _StatLabel extends StatelessWidget {
  const _StatLabel(this.label, {this.icon, this.center = false});
  final String label;
  final IconData? icon;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final Widget text = Text(
      label.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: PgType.overline(context),
    );
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: center
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 13, color: context.pg.inkFaint),
        const SizedBox(width: 4),
        Flexible(child: text),
      ],
    );
  }
}

/// A value and its unit on one baseline.
class _StatValue extends StatelessWidget {
  const _StatValue(this.value, this.unit, this.size, this.color);
  final String value;
  final String? unit;
  final StatSize size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final hasUnit = unit != null && unit!.isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Text(
          value,
          maxLines: 1,
          softWrap: false,
          style: PgType.stat(context, size: size.value, color: color),
        ),
        if (hasUnit) ...<Widget>[
          SizedBox(width: size.value * 0.14),
          Text(
            unit!,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: PgFonts.ui,
              fontWeight: FontWeight.w600,
              fontSize: size.unit,
              height: 1.1,
              color: context.pg.inkSoft,
            ),
          ),
        ],
      ],
    );
  }
}

String _spoken(StatTile tile) {
  final unit = tile.unit;
  return unit == null || unit.isEmpty
      ? '${tile.label}: ${tile.value}'
      : '${tile.label}: ${tile.value} $unit';
}

/// One statistic: a small overline label, a big value and its unit, e.g.
/// DISTANCE / 12.4 / km.
///
/// [value] and [unit] are passed as text (callers get them from `Fmt`). The
/// label is set in capitals for you. A value too wide for the space shrinks
/// instead of overflowing.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.size = StatSize.medium,
    this.icon,
    this.color,
    this.center = false,
  });

  final String label;
  final String value;
  final String? unit;
  final StatSize size;

  /// Small icon before the label.
  final IconData? icon;

  /// Colour of the value. Defaults to the ink colour.
  final Color? color;

  /// Centres label and value instead of aligning them to the start.
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _spoken(this),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: <Widget>[
            _StatLabel(label, icon: icon, center: center),
            SizedBox(height: size.gap),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: center
                  ? Alignment.center
                  : AlignmentDirectional.centerStart,
              child: _StatValue(value, unit, size, color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two to four [StatTile]s side by side, divided by hairlines. Use it bare
/// on the page or inside a card.
///
/// The strip decides how its tiles are drawn: they all take the strip's
/// [size] and [center], and when the row is too narrow (a small phone, large
/// text) every value shrinks by the same amount, so the row stays even.
class StatStrip extends StatelessWidget {
  const StatStrip({
    super.key,
    required this.tiles,
    this.size = StatSize.medium,
    this.center = false,
    this.dividers = true,
  }) : assert(
         tiles.length >= 2 && tiles.length <= 4,
         'a strip holds two to four tiles',
       );

  /// The statistics, in order. Their own `size` and `center` are ignored.
  final List<StatTile> tiles;
  final StatSize size;

  /// Centres each tile in its cell instead of aligning it to the start.
  final bool center;

  /// Whether hairlines are drawn between the tiles.
  final bool dividers;

  /// Padding inside a cell on the side that faces a divider.
  static const double _gap = Sp.x3;

  EdgeInsets _cellPadding(int i, TextDirection direction) {
    if (center) return const EdgeInsets.symmetric(horizontal: _gap / 2);
    return EdgeInsetsDirectional.only(
      start: i == 0 ? 0 : _gap,
      end: i == tiles.length - 1 ? 0 : _gap / 2,
    ).resolve(direction);
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final direction = Directionality.of(context);
    final paddings = <EdgeInsets>[
      for (var i = 0; i < tiles.length; i++) _cellPadding(i, direction),
    ];

    return Semantics(
      label: tiles.map(_spoken).join(', '),
      child: ExcludeSemantics(
        child: CustomPaint(
          foregroundPainter: dividers
              ? _DividerPainter(tiles.length, pg.line)
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  for (var i = 0; i < tiles.length; i++)
                    Expanded(
                      child: Padding(
                        padding: paddings[i],
                        child: _StatLabel(
                          tiles[i].label,
                          icon: tiles[i].icon,
                          center: center,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: size.gap),
              _UniformFitRow(
                paddings: paddings,
                center: center,
                textDirection: direction,
                children: <Widget>[
                  for (final tile in tiles)
                    _StatValue(tile.value, tile.unit, size, tile.color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DividerPainter extends CustomPainter {
  const _DividerPainter(this.count, this.color);
  final int count;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 1; i < count; i++) {
      final x = (size.width * i / count).roundToDouble() + 0.5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_DividerPainter oldDelegate) =>
      oldDelegate.count != count || oldDelegate.color != color;
}

/// Lays its children out in equal cells at their natural size and, when one
/// does not fit its cell, draws all of them smaller by the same factor.
class _UniformFitRow extends MultiChildRenderObjectWidget {
  const _UniformFitRow({
    required this.paddings,
    required this.center,
    required this.textDirection,
    required super.children,
  });

  final List<EdgeInsets> paddings;
  final bool center;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderUniformFitRow(paddings, center, textDirection);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderUniformFitRow renderObject,
  ) {
    renderObject
      ..paddings = paddings
      ..center = center
      ..textDirection = textDirection;
  }
}

class _FitParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderUniformFitRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FitParentData> {
  _RenderUniformFitRow(this._paddings, this._center, this._textDirection);

  /// Below this the figures would be too small to be worth showing; in
  /// practice two to four short values never get near it.
  static const double _minScale = 0.5;

  List<EdgeInsets> _paddings;
  set paddings(List<EdgeInsets> value) {
    _paddings = value;
    markNeedsLayout();
  }

  bool _center;
  set center(bool value) {
    if (value == _center) return;
    _center = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  double _scale = 1;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FitParentData) {
      child.parentData = _FitParentData();
    }
  }

  List<RenderBox> get _cells => getChildrenAsList();

  EdgeInsets _padding(int i) =>
      i < _paddings.length ? _paddings[i] : EdgeInsets.zero;

  double _naturalWidth(List<Size> sizes) {
    var widest = 0.0;
    for (var i = 0; i < sizes.length; i++) {
      widest = math.max(widest, sizes[i].width + _padding(i).horizontal);
    }
    return widest * sizes.length;
  }

  ({Size size, double scale}) _measure(
    BoxConstraints constraints,
    List<Size> sizes,
  ) {
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : _naturalWidth(sizes);
    final cell = sizes.isEmpty ? width : width / sizes.length;
    var scale = 1.0;
    var tallest = 0.0;
    for (var i = 0; i < sizes.length; i++) {
      final room = cell - _padding(i).horizontal;
      if (sizes[i].width > room && sizes[i].width > 0) {
        scale = math.min(scale, room / sizes[i].width);
      }
      tallest = math.max(tallest, sizes[i].height);
    }
    scale = scale.clamp(_minScale, 1.0);
    return (
      size: constraints.constrain(Size(width, tallest * scale)),
      scale: scale,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final sizes = <Size>[
      for (final child in _cells) child.getDryLayout(const BoxConstraints()),
    ];
    return _measure(constraints, sizes).size;
  }

  @override
  void performLayout() {
    final cells = _cells;
    final sizes = <Size>[];
    for (final child in cells) {
      child.layout(const BoxConstraints(), parentUsesSize: true);
      sizes.add(child.size);
    }
    final measured = _measure(constraints, sizes);
    size = measured.size;
    _scale = measured.scale;

    final cell = cells.isEmpty ? size.width : size.width / cells.length;
    final rtl = _textDirection == TextDirection.rtl;
    for (var i = 0; i < cells.length; i++) {
      final padding = _padding(i);
      final drawn = sizes[i] * _scale;
      // Cells run in reading order.
      final left = (rtl ? cells.length - 1 - i : i) * cell;
      final double x;
      if (_center) {
        x = left + (cell - drawn.width) / 2;
      } else if (rtl) {
        x = left + cell - padding.right - drawn.width;
      } else {
        x = left + padding.left;
      }
      (cells[i].parentData! as _FitParentData).offset = Offset(
        x,
        size.height - drawn.height,
      );
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) {
    final sizes = <Size>[
      for (final child in _cells)
        Size(child.getMaxIntrinsicWidth(double.infinity), 0),
    ];
    return _naturalWidth(sizes);
  }

  double _intrinsicHeight() {
    var tallest = 0.0;
    for (final child in _cells) {
      tallest = math.max(tallest, child.getMaxIntrinsicHeight(double.infinity));
    }
    return tallest;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _intrinsicHeight();

  @override
  double computeMaxIntrinsicHeight(double width) => _intrinsicHeight();

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = (child.parentData! as _FitParentData).offset;
    transform
      ..translateByDouble(offset.dx, offset.dy, 0, 1)
      ..scaleByDouble(_scale, _scale, 1, 1);
  }

  // The cells are plain text: nothing in here takes taps.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      false;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _cells) {
      final origin = offset + (child.parentData! as _FitParentData).offset;
      if (_scale == 1) {
        context.paintChild(child, origin);
      } else {
        context.pushTransform(
          needsCompositing,
          origin,
          Matrix4.diagonal3Values(_scale, _scale, 1),
          (PaintingContext context, Offset offset) =>
              context.paintChild(child, offset),
        );
      }
    }
  }
}

/// An icon and a short piece of text, for card footers: a mountain and
/// "890 m", a clock and "2 h 45 min".
class InlineStat extends StatelessWidget {
  const InlineStat({
    super.key,
    required this.icon,
    required this.text,
    this.color,
    this.semanticLabel,
  });

  final IconData icon;
  final String text;

  /// Colour of icon and text. Defaults to the soft ink colour.
  final Color? color;

  /// What a screen reader says instead of the bare text, e.g. "Ascent 890 m",
  /// since the icon is silent.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final tint = color ?? pg.inkSoft;
    // The icon keeps pace with the text when the user enlarges it.
    final iconSize = MediaQuery.textScalerOf(context).scale(16);
    return Semantics(
      label: semanticLabel ?? text,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: iconSize, color: tint),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.labelMedium?.copyWith(color: tint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number that counts from its previous value to the new one whenever
/// [value] changes. [format] turns each in-between number into text, so the
/// digits can be grouped, rounded or given decimals as the caller likes.
///
/// With animations disabled the new value simply appears.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.from,
    this.style,
    this.duration = const Duration(milliseconds: 700),
    this.curve = Mo.ease,
    this.textAlign,
  });

  /// The number to show.
  final num value;

  /// Formats a number on its way to [value], e.g. `Fmt.count`.
  final String Function(double value) format;

  /// Where the count starts the first time it is shown. Null shows [value]
  /// straight away; pass 0 for a count-up on entry.
  final num? from;

  /// Text style. Figures are always tabular so the width does not jitter.
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final target = value.toDouble();
    final base = style ?? DefaultTextStyle.of(context).style;
    final textStyle = base.copyWith(
      fontFeatures: <FontFeature>[
        ...?base.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );
    return Semantics(
      label: format(target),
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: reduceMotion ? target : from?.toDouble(),
            end: target,
          ),
          duration: reduceMotion ? Duration.zero : duration,
          curve: curve,
          builder: (BuildContext context, double current, Widget? child) {
            return Text(
              format(current),
              maxLines: 1,
              softWrap: false,
              textAlign: textAlign,
              style: textStyle,
            );
          },
        ),
      ),
    );
  }
}
