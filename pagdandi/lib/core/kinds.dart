import 'package:flutter/material.dart';

/// Shared vocabulary of the app: the small enums everything else speaks in.
///
/// Nothing in here depends on the hardcoded dataset, so the geo engine, the
/// models and the widgets can all import it freely.

/// Distance and elevation units the user can pick in Settings.
enum UnitSystem { metric, imperial }

/// The four tabs of the bottom bar. Recording is not a tab: the round button
/// in the middle of the bar opens it as a full-screen page.
enum AppTab { home, explore, plan, you }

/// The four activity types Pagdandi knows about.
enum Sport {
  hike(
    label: 'Hike',
    noun: 'a hike',
    activity: 'went for a hike',
    gerund: 'Hiking',
    icon: Icons.hiking_rounded,
  ),
  run(
    label: 'Run',
    noun: 'a run',
    activity: 'went for a run',
    gerund: 'Running',
    icon: Icons.directions_run_rounded,
  ),
  ride(
    label: 'Ride',
    noun: 'a ride',
    activity: 'went for a ride',
    gerund: 'Road cycling',
    icon: Icons.directions_bike_rounded,
  ),
  mtb(
    label: 'Trail ride',
    noun: 'a trail ride',
    activity: 'went for a trail ride',
    gerund: 'Mountain biking',
    icon: Icons.pedal_bike_rounded,
  );

  const Sport({
    required this.label,
    required this.noun,
    required this.activity,
    required this.gerund,
    required this.icon,
  });

  /// Short name for chips and filters, e.g. "Hike".
  final String label;

  /// With article, e.g. "a hike".
  final String noun;

  /// Feed phrasing after a name, e.g. "went for a hike".
  final String activity;

  /// Category name, e.g. "Hiking".
  final String gerund;

  final IconData icon;

  bool get isBike => this == Sport.ride || this == Sport.mtb;

  /// Estimated moving time in minutes for a route of [km] with [up] metres of
  /// ascent and [down] metres of descent.
  ///
  /// Hiking follows the DIN 33466 rule of thumb (4 km/h on the flat, 300 m/h
  /// up, 500 m/h down, the smaller share counted half). The other sports use a
  /// flat speed plus a climbing penalty tuned for a fit amateur.
  int minutesFor(double km, double up, double down) {
    final double hours;
    switch (this) {
      case Sport.hike:
        final horizontal = km / 4.0;
        final vertical = up / 300.0 + down / 500.0;
        hours = horizontal > vertical
            ? horizontal + vertical / 2
            : vertical + horizontal / 2;
      case Sport.run:
        hours = km / 9.6 + up / 900.0 + down / 3000.0;
      case Sport.ride:
        hours = km / 25.0 + up / 900.0;
      case Sport.mtb:
        hours = km / 15.0 + up / 600.0;
    }
    final minutes = (hours * 60).round();
    return minutes < 1 ? 1 : minutes;
  }
}

/// How demanding a route is.
enum Difficulty {
  easy('Easy'),
  moderate('Moderate'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;

  /// Grades a route that has no hand-set difficulty (for example one built in
  /// the planner) from its sport, length and climbing.
  static Difficulty estimate(Sport sport, double km, double ascentM) {
    final double score;
    switch (sport) {
      case Sport.hike:
      case Sport.run:
        score = km + ascentM / 100;
      case Sport.ride:
        score = km / 4 + ascentM / 100;
      case Sport.mtb:
        score = km / 2.5 + ascentM / 100;
    }
    if (score < 12) return Difficulty.easy;
    if (score < 25) return Difficulty.moderate;
    return Difficulty.hard;
  }
}

/// Shape of a route.
enum RouteKind {
  loop('Loop'),
  outAndBack('Out and back'),
  pointToPoint('Point to point');

  const RouteKind(this.label);
  final String label;
}

/// What is under your feet or wheels.
enum Surface {
  trail('Natural trail'),
  rocky('Rocky ground'),
  forestRoad('Forest road'),
  gravel('Gravel'),
  asphalt('Asphalt'),
  steps('Stone steps'),
  sand('Sand'),
  grass('Grassland');

  const Surface(this.label);
  final String label;
}

/// What kind of way a stretch of route follows.
enum WayType {
  footpath('Footpath'),
  mountainPath('Mountain path'),
  forestTrack('Forest track'),
  singletrack('Singletrack'),
  cycleway('Cycleway'),
  road('Road'),
  stairs('Stairs');

  const WayType(this.label);
  final String label;
}

/// Kinds of places worth stopping for along a route.
enum HighlightKind {
  summit('Summit', Icons.landscape_rounded),
  viewpoint('Viewpoint', Icons.panorama_rounded),
  waterfall('Waterfall', Icons.water_drop_rounded),
  lake('Lake', Icons.water_rounded),
  fort('Fort', Icons.fort_rounded),
  temple('Temple', Icons.temple_hindu_rounded),
  pass('Pass', Icons.signpost_rounded),
  meadow('Meadow', Icons.grass_rounded),
  village('Village', Icons.cottage_rounded),
  cafe('Chai stop', Icons.local_cafe_rounded),
  forest('Forest', Icons.forest_rounded),
  beach('Beach', Icons.beach_access_rounded);

  const HighlightKind(this.label, this.icon);
  final String label;
  final IconData icon;
}
