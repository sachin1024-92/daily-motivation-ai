import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Where the camera looks: the map point shown at the centre of the padded
/// area, and the scale in logical pixels per map unit.
@immutable
class MapView {
  const MapView(this.center, this.scale);

  final Offset center;
  final double scale;

  /// Interpolates [a] to [b]: the centre in a straight line, the scale
  /// geometrically, so zooming feels even all the way.
  static MapView lerp(MapView a, MapView b, double t) => MapView(
    Offset.lerp(a.center, b.center, t)!,
    a.scale * math.pow(b.scale / a.scale, t),
  );

  @override
  bool operator ==(Object other) =>
      other is MapView && other.center == center && other.scale == scale;

  @override
  int get hashCode => Object.hash(center, scale);

  @override
  String toString() => 'MapView($center, ${scale.toStringAsFixed(1)} px/unit)';
}

/// The box a map is drawn in and the part of it the content must stay clear
/// of, with the conversions between map units and local pixels.
@immutable
class MapFrame {
  MapFrame(this.size, EdgeInsets padding) : padding = _usable(size, padding);

  final Size size;

  /// The requested padding, shrunk where it would leave too little room.
  final EdgeInsets padding;

  /// Never let padding eat more than this share of the box on either axis.
  static const double _maxShare = 0.6;

  static EdgeInsets _usable(Size size, EdgeInsets p) {
    double h = 1;
    double v = 1;
    if (p.horizontal > size.width * _maxShare && p.horizontal > 0) {
      h = size.width * _maxShare / p.horizontal;
    }
    if (p.vertical > size.height * _maxShare && p.vertical > 0) {
      v = size.height * _maxShare / p.vertical;
    }
    if (h == 1 && v == 1) return p;
    return EdgeInsets.fromLTRB(p.left * h, p.top * v, p.right * h, p.bottom * v);
  }

  /// The area the framed content must stay inside.
  Rect get padded => padding.deflateRect(Offset.zero & size);

  /// The local point the camera centre is drawn at.
  Offset get anchor => padded.center;

  Offset toScreen(MapView view, Offset point) =>
      anchor + (point - view.center) * view.scale;

  Offset toMap(MapView view, Offset local) =>
      view.center + (local - anchor) / view.scale;

  /// The part of the map the whole box shows, in map units.
  Rect visible(MapView view) => Rect.fromPoints(
    toMap(view, Offset.zero),
    toMap(view, Offset(size.width, size.height)),
  );

  /// The view that shows [region] as large as possible inside the padded
  /// area, centred in it.
  MapView fit(Rect region) {
    final Rect r = MapFrame.solid(region);
    final Rect area = padded;
    final double w = area.width > 1 ? area.width : math.max(size.width, 1.0);
    final double h = area.height > 1 ? area.height : math.max(size.height, 1.0);
    final double scale = math.min(w / r.width, h / r.height);
    return MapView(r.center, scale.isFinite && scale > 0 ? scale : 1);
  }

  /// [region] made finite and at least a little wide and tall, so a single
  /// point or a straight line can still be framed.
  static Rect solid(Rect region, {double minSide = 0.02}) {
    if (!(region.left.isFinite &&
        region.top.isFinite &&
        region.right.isFinite &&
        region.bottom.isFinite)) {
      return const Rect.fromLTWH(0, 0, 1, 1);
    }
    final Rect r = Rect.fromLTRB(
      math.min(region.left, region.right),
      math.min(region.top, region.bottom),
      math.max(region.left, region.right),
      math.max(region.top, region.bottom),
    );
    final double w = math.max(r.width, minSide);
    final double h = math.max(r.height, minSide);
    return Rect.fromCenter(center: r.center, width: w, height: h);
  }

  @override
  bool operator ==(Object other) =>
      other is MapFrame && other.size == size && other.padding == padding;

  @override
  int get hashCode => Object.hash(size, padding);
}
