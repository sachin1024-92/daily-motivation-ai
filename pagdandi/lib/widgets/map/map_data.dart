import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:pagdandi/core/kinds.dart';

/// What a pin on the map stands for. Each kind has its own symbol.
enum MapPinKind {
  /// Where a route begins: a ring.
  start,

  /// Where a route ends: a small flag.
  finish,

  /// Something worth stopping for: a round badge with an icon.
  highlight,

  /// A named place, such as a village on the trail network: a dot and name.
  place,

  /// A stop the user picked in the planner: a numbered disc.
  waypoint,

  /// Where the user is now: a blue dot, with a heading wedge when known.
  user,
}

/// A marker drawn on the map. Pins keep their screen size when the map is
/// zoomed.
@immutable
class MapPin {
  const MapPin({
    required this.id,
    required this.position,
    this.kind = MapPinKind.highlight,
    this.icon,
    this.label,
    this.number,
    this.selected = false,
    this.heading,
  });

  final String id;

  /// Position in map units.
  final Offset position;

  final MapPinKind kind;

  /// Icon of a highlight or place pin.
  final IconData? icon;

  /// Drawn next to the pin on a halo, when there is room.
  final String? label;

  /// The figure on a waypoint pin.
  final int? number;

  /// Drawn larger, on top of the others, with its label always shown.
  final bool selected;

  /// Radians clockwise from north, for the user pin.
  final double? heading;

  @override
  bool operator ==(Object other) =>
      other is MapPin &&
      other.id == id &&
      other.position == position &&
      other.kind == kind &&
      other.icon == icon &&
      other.label == label &&
      other.number == number &&
      other.selected == selected &&
      other.heading == heading;

  @override
  int get hashCode => Object.hash(
    id,
    position,
    kind,
    icon,
    label,
    number,
    selected,
    heading,
  );
}

/// A line of the trail network, drawn quietly under the routes and styled by
/// the kind of way it is.
@immutable
class MapTrail {
  const MapTrail(this.points, {this.wayType = WayType.footpath});

  /// The line in map units.
  final List<Offset> points;

  final WayType wayType;

  @override
  bool operator ==(Object other) =>
      other is MapTrail &&
      other.wayType == wayType &&
      (identical(other.points, points) || listEquals(other.points, points));

  @override
  int get hashCode => Object.hash(wayType, points.length,
      points.isEmpty ? null : points.first, points.isEmpty ? null : points.last);
}

/// How much a map draws.
enum MapDetail {
  /// Everything: fine relief, contours with altitudes when zoomed in, trail
  /// styles and direction marks on routes.
  full,

  /// Cheap and simplified, for small cards: a coarser ground, fewer contours,
  /// no labels on the terrain.
  thumb,
}
