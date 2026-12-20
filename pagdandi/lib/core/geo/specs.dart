import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../kinds.dart';

/// Hardcoded descriptions of terrain and routes.
///
/// Pagdandi has no map server and no GPS files. Every map in the app is drawn
/// from one of these small specs: a seeded, procedural patch of terrain plus a
/// handful of control points for the route across it. The engine in
/// `terrain.dart` and `route_geometry.dart` turns a spec into contours, a
/// dense polyline, an elevation profile and stats, always the same for the
/// same spec.
///
/// All positions are in "map units": the unit square, x to the right (east),
/// y downwards (south), so (0, 0) is the north-west corner.

/// Overall colouring of a patch of terrain on the map.
enum TerrainLook {
  /// Green hills and forest: Sahyadri in the monsoon, Western Ghats, Satpura.
  lush,

  /// Dry ochre ground with little forest: Deccan summers, Aravalli, Ladakh.
  dry,

  /// High mountains: rock, alpine meadow, snow above the snowline.
  alpine,

  /// Sea level terrain with sand along the shore.
  coastal,
}

/// A hill, ridge end or basin placed on the terrain by hand.
///
/// Rendered as a gaussian bump added to the base noise. A positive [height]
/// raises a hill, a negative one digs a valley or a lake basin.
@immutable
class Landform {
  const Landform(this.x, this.y, {this.radius = 0.18, this.height = 0.5});

  /// Centre in map units.
  final double x;
  final double y;

  /// Gaussian sigma in map units.
  final double radius;

  /// Height added at the centre, in normalised height (the base terrain spans
  /// roughly 0 to 1).
  final double height;
}

/// A seeded, procedural patch of terrain.
@immutable
class TerrainSpec {
  const TerrainSpec({
    required this.seed,
    this.roughness = 0.5,
    this.landforms = const <Landform>[],
    this.waterLevel = 0,
    this.forest = 0.5,
    this.snowline,
    this.look = TerrainLook.lush,
  });

  /// Seeds the base noise. Same seed, same terrain.
  final int seed;

  /// 0 = soft rolling ground, 1 = rugged and broken.
  final double roughness;

  /// Hand-placed hills and basins on top of the base noise.
  final List<Landform> landforms;

  /// Normalised height below which the ground is water. 0 means no water.
  final double waterLevel;

  /// 0 = bare, 1 = forest nearly everywhere (below the snowline).
  final double forest;

  /// Normalised height above which the ground is snow, or null for none.
  final double? snowline;

  final TerrainLook look;
}

/// A hardcoded route across a patch of terrain.
@immutable
class RouteSpec {
  const RouteSpec({
    required this.terrain,
    required this.points,
    required this.kind,
    required this.distanceKm,
    required this.minAlt,
    required this.maxAlt,
    this.smooth = true,
  });

  final TerrainSpec terrain;

  /// Control points in map units.
  ///
  /// For [RouteKind.loop] the last point joins back to the first. For
  /// [RouteKind.outAndBack] these describe the way out only; the way back
  /// retraces them. For [RouteKind.pointToPoint] they run start to finish.
  final List<Offset> points;

  final RouteKind kind;

  /// Total distance of the whole route in kilometres (for an out-and-back,
  /// there and back). Fixes the scale of the map.
  final double distanceKm;

  /// Lowest and highest altitude on the route, in metres. The terrain under
  /// the route is scaled to span exactly this range.
  final double minAlt;
  final double maxAlt;

  /// Whether to run a smooth spline through [points] (true) or join them with
  /// straight lines (false, used for routes built from trail-network edges).
  final bool smooth;
}
