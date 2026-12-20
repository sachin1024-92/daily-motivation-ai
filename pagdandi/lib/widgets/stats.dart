import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// Sizes of a [StatTile].
enum StatSize {
  /// In card footers and dense grids.
  small(value: 17, unit: 12, gap: 2),

  /// The default: detail pages and stat strips.
  medium(value: 22, unit: 13, gap: 3),

  /// The headline figure of a screen.
  large(value: 34, unit: 16, gap: 4);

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
  const _StatLabel(
    this.label, {
    this.icon,
    this.center = false,
    this.maxLines = 1,
  });
  final String label;
  final IconData? icon;
  final bool center;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final Widget text = Text(
      label.toUpperCase(),
      maxLines: maxLines,
      softWrap: maxLines > 1,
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

/// Label over value, shared by [StatTile] and the cells of [StatStrip].
class _TileBody extends StatelessWidget {
  const _TileBody(
    this.tile, {
    required this.size,
    required this.center,
    required this.labelLines,
  });

  final StatTile tile;
  final StatSize size;
  final bool center;
  final int labelLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: <Widget>[
        _StatLabel(
          tile.label,
          icon: tile.icon,
          center: center,
          maxLines: labelLines,
        ),
        SizedBox(height: size.gap),
        // Loose width, so a value that does not fit shrinks in place.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: center
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          child: _StatValue(tile.value, tile.unit, size, tile.color),
        ),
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
/// label is set in capitals for you and may take two lines. A value too wide
/// for the space shrinks instead of overflowing.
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
        child: _TileBody(this, size: size, center: center, labelLines: 2),
      ),
    );
  }
}

/// Two to four [StatTile]s side by side, divided by hairlines. Use it bare
/// on the page or inside a card.
///
/// The strip decides how its tiles are drawn: they all take the strip's
/// [size] and [center]. When the row is too narrow (a small phone, large
/// text) the tiles shrink together, label and value alike, so the row stays
/// even; four tiles that would have to shrink a lot go into two rows of two
/// instead.
class StatStrip extends StatelessWidget {
  const StatStrip({
    super.key,
    required this.tiles,
    this.size = StatSize.medium,
    this.center = false,
    this.dividers = true,
  });

  /// The statistics, in order. Their own `size` and `center` are ignored.
  final List<StatTile> tiles;
  final StatSize size;

  /// Centres each tile in its cell instead of aligning it to the start.
  final bool center;

  /// Whether hairlines are drawn between the tiles.
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    // Checked here rather than in the constructor so it can stay const.
    assert(
      tiles.length >= 2 && tiles.length <= 4,
      'a strip holds two to four tiles',
    );
    return Semantics(
      label: tiles.map(_spoken).join(', '),
      child: ExcludeSemantics(
        child: _StatGrid(
          center: center,
          dividerColor: dividers ? context.pg.line : null,
          textDirection: Directionality.of(context),
          children: <Widget>[
            for (final tile in tiles)
              _TileBody(tile, size: size, center: center, labelLines: 1),
          ],
        ),
      ),
    );
  }
}

/// Lays tiles out in equal cells, scaled down together when one does not fit.
class _StatGrid extends MultiChildRenderObjectWidget {
  const _StatGrid({
    required this.center,
    required this.dividerColor,
    required this.textDirection,
    required super.children,
  });

  final bool center;
  final Color? dividerColor;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStatGrid(center, dividerColor, textDirection);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderStatGrid renderObject,
  ) {
    renderObject
      ..center = center
      ..dividerColor = dividerColor
      ..textDirection = textDirection;
  }
}

class _GridParentData extends ContainerBoxParentData<RenderBox> {}

/// How the tiles are arranged for a given width.
class _Plan {
  const _Plan(this.columns, this.scale, this.width);

  final int columns;
  final double scale;
  final double width;

  double get cell => width / columns;
}

class _RenderStatGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GridParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GridParentData> {
  _RenderStatGrid(this._center, this._dividerColor, this._textDirection);

  /// Space between a tile and the hairline after it is half of this.
  static const double _gap = Sp.x3;

  /// Space between the two rows of a strip that has wrapped.
  static const double _rowGap = Sp.x4;

  /// Below this the text would be too small to read comfortably.
  static const double _minScale = 0.5;

  /// Four tiles that would shrink below this go into two rows instead.
  static const double _wrapBelow = 0.8;

  bool _center;
  set center(bool value) {
    if (value == _center) return;
    _center = value;
    markNeedsLayout();
  }

  Color? _dividerColor;
  set dividerColor(Color? value) {
    if (value == _dividerColor) return;
    _dividerColor = value;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  _Plan _plan = const _Plan(1, 1, 0);
  List<double> _rowHeights = const <double>[];

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GridParentData) {
      child.parentData = _GridParentData();
    }
  }

  List<RenderBox> get _tiles => getChildrenAsList();

  EdgeInsets _padding(int column, int columns) {
    if (_center) return const EdgeInsets.symmetric(horizontal: _gap / 2);
    return EdgeInsetsDirectional.only(
      start: column == 0 ? 0 : _gap,
      end: column == columns - 1 ? 0 : _gap / 2,
    ).resolve(_textDirection);
  }

  double _naturalWidth(List<Size> natural, int columns) {
    var widest = 0.0;
    for (var i = 0; i < natural.length; i++) {
      final padding = _padding(i % columns, columns);
      widest = math.max(widest, natural[i].width + padding.horizontal);
    }
    return widest * columns;
  }

  /// The largest scale at which every tile fits its cell, up to one.
  double _fit(List<Size> natural, int columns, double width) {
    final cell = width / columns;
    var scale = 1.0;
    for (var i = 0; i < natural.length; i++) {
      final room = cell - _padding(i % columns, columns).horizontal;
      final w = natural[i].width;
      if (w > room && w > 0) scale = math.min(scale, room / w);
    }
    return scale;
  }

  _Plan _planFor(BoxConstraints constraints, List<Size> natural) {
    final count = natural.length;
    if (count == 0) return _Plan(1, 1, constraints.constrainWidth());
    if (!constraints.hasBoundedWidth) {
      return _Plan(
        count,
        1,
        constraints.constrainWidth(_naturalWidth(natural, count)),
      );
    }
    final width = constraints.maxWidth;
    var columns = count;
    var scale = _fit(natural, count, width);
    if (count == 4 && scale < _wrapBelow) {
      columns = 2;
      scale = _fit(natural, columns, width);
    }
    return _Plan(columns, scale.clamp(_minScale, 1.0), width);
  }

  /// Constraints for tile [i]: its cell, before scaling. Only a tile that
  /// does not fit even at the smallest scale is held to it (and ellipsizes).
  BoxConstraints _tileConstraints(_Plan plan, int i) {
    final room =
        plan.cell - _padding(i % plan.columns, plan.columns).horizontal;
    return BoxConstraints(maxWidth: math.max(0, room) / plan.scale);
  }

  List<double> _heights(_Plan plan, List<Size> sizes) {
    final rows = (sizes.length / plan.columns).ceil();
    return <double>[
      for (var r = 0; r < rows; r++)
        <double>[
          for (
            var i = r * plan.columns;
            i < math.min(sizes.length, (r + 1) * plan.columns);
            i++
          )
            sizes[i].height * plan.scale,
        ].fold<double>(0, math.max),
    ];
  }

  double _total(List<double> heights) => heights.isEmpty
      ? 0
      : heights.fold<double>(0, (a, b) => a + b) +
            _rowGap * (heights.length - 1);

  ({_Plan plan, List<Size> sizes}) _dry(BoxConstraints constraints) {
    final tiles = _tiles;
    final natural = <Size>[
      for (final tile in tiles) tile.getDryLayout(const BoxConstraints()),
    ];
    final plan = _planFor(constraints, natural);
    final sizes = <Size>[
      for (var i = 0; i < tiles.length; i++)
        tiles[i].getDryLayout(_tileConstraints(plan, i)),
    ];
    return (plan: plan, sizes: sizes);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final dry = _dry(constraints);
    return constraints.constrain(
      Size(dry.plan.width, _total(_heights(dry.plan, dry.sizes))),
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final tiles = _tiles;
    if (tiles.isEmpty) return null;
    final dry = _dry(constraints);
    final first = tiles.first.getDryBaseline(
      _tileConstraints(dry.plan, 0),
      baseline,
    );
    if (first == null) return null;
    final heights = _heights(dry.plan, dry.sizes);
    final drawn = dry.sizes.first.height * dry.plan.scale;
    return heights.first - drawn + first * dry.plan.scale;
  }

  @override
  void performLayout() {
    final tiles = _tiles;
    final natural = <Size>[
      for (final tile in tiles)
        (tile..layout(const BoxConstraints(), parentUsesSize: true)).size,
    ];
    final plan = _planFor(constraints, natural);
    final sizes = <Size>[
      for (var i = 0; i < tiles.length; i++)
        (tiles[i]..layout(_tileConstraints(plan, i), parentUsesSize: true))
            .size,
    ];
    final heights = _heights(plan, sizes);
    _plan = plan;
    _rowHeights = heights;
    size = constraints.constrain(Size(plan.width, _total(heights)));

    final rtl = _textDirection == TextDirection.rtl;
    var top = 0.0;
    for (var r = 0; r < heights.length; r++) {
      for (
        var i = r * plan.columns;
        i < math.min(tiles.length, (r + 1) * plan.columns);
        i++
      ) {
        final column = i % plan.columns;
        final padding = _padding(column, plan.columns);
        final drawn = sizes[i] * plan.scale;
        // Cells run in reading order.
        final left = (rtl ? plan.columns - 1 - column : column) * plan.cell;
        final double x;
        if (_center) {
          x = left + (plan.cell - drawn.width) / 2;
        } else if (rtl) {
          x = left + plan.cell - padding.right - drawn.width;
        } else {
          x = left + padding.left;
        }
        // Bottom-aligned, so the values share a line even when one label
        // carries an icon.
        (tiles[i].parentData! as _GridParentData).offset = Offset(
          x,
          top + heights[r] - drawn.height,
        );
      }
      top += heights[r] + _rowGap;
    }
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final first = firstChild;
    if (first == null) return null;
    final distance = first.getDistanceToActualBaseline(baseline);
    if (distance == null) return null;
    final offset = (first.parentData! as _GridParentData).offset;
    return offset.dy + distance * _plan.scale;
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) {
    final natural = <Size>[
      for (final tile in _tiles)
        Size(tile.getMaxIntrinsicWidth(double.infinity), 0),
    ];
    return _naturalWidth(natural, math.max(1, natural.length));
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = (child.parentData! as _GridParentData).offset;
    transform
      ..translateByDouble(offset.dx, offset.dy, 0, 1)
      ..scaleByDouble(_plan.scale, _plan.scale, 1, 1);
  }

  // The tiles are plain text: nothing in here takes taps.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final color = _dividerColor;
    if (color != null && _plan.columns > 1) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 1;
      var top = 0.0;
      for (final height in _rowHeights) {
        for (var c = 1; c < _plan.columns; c++) {
          final x = (_plan.cell * c).roundToDouble() + 0.5;
          context.canvas.drawLine(
            offset + Offset(x, top),
            offset + Offset(x, top + height),
            paint,
          );
        }
        top += height + _rowGap;
      }
    }
    final scale = _plan.scale;
    for (final child in _tiles) {
      final origin = offset + (child.parentData! as _GridParentData).offset;
      if (scale == 1) {
        context.paintChild(child, origin);
      } else {
        context.pushTransform(
          needsCompositing,
          origin,
          Matrix4.diagonal3Values(scale, scale, 1),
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
                softWrap: false,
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
      // In equal boxes some heavy display figures overhang (the serif 2 and 4
      // touch even at zero tracking), so a counted number gets a hair of air
      // instead of the display styles' negative tracking.
      letterSpacing: math.max(
        base.letterSpacing ?? 0,
        (base.fontSize ?? 14) * 0.03,
      ),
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
