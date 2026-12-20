import 'package:flutter/foundation.dart';

import 'geo/specs.dart';
import 'kinds.dart';
import 'scenic_spec.dart';

export 'geo/specs.dart';
export 'kinds.dart';
export 'scenic_spec.dart';

/// Plain data classes for everything the app shows. They hold only what is
/// hardcoded; anything measurable (distance, climbing, time) is worked out
/// from a [RouteSpec] by the geo engine so that numbers, charts and maps can
/// never disagree.

/// A part of the country routes are grouped by, e.g. the Sahyadri.
@immutable
class Region {
  const Region({
    required this.id,
    required this.name,
    required this.area,
    required this.blurb,
    required this.scene,
  });

  final String id;

  /// Short name, e.g. "Sahyadri".
  final String name;

  /// Where it is, e.g. "Maharashtra".
  final String area;

  /// One or two sentences on what it is like.
  final String blurb;

  /// Cover illustration.
  final ScenicSpec scene;
}

/// A (fictional) person: the user or someone they follow.
@immutable
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.home,
    required this.hue,
    this.bio = '',
    this.sports = const <Sport>[],
    this.followers = 0,
    this.following = 0,
  });

  final String id;
  final String name;

  /// Home town, e.g. "Pune".
  final String home;

  /// 0 to 359. Tints the generated avatar.
  final int hue;
  final String bio;

  /// Favourite sports, most frequent first.
  final List<Sport> sports;
  final int followers;
  final int following;

  String get firstName => name.split(' ').first;

  /// Up to two initials for the avatar.
  String get initials {
    final parts = name
        .split(' ')
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

/// A place worth stopping for on a route.
@immutable
class Highlight {
  const Highlight({
    required this.id,
    required this.name,
    required this.kind,
    required this.at,
    required this.blurb,
    required this.scene,
    this.saves = 0,
  });

  final String id;
  final String name;
  final HighlightKind kind;

  /// Where along its route it lies, as a fraction of distance (0 to 1).
  final double at;

  /// One or two sentences.
  final String blurb;
  final ScenicSpec scene;

  /// How many people have saved it.
  final int saves;
}

/// A route someone can follow: from the hardcoded catalogue, or one the user
/// built in the planner during this session ([custom]).
@immutable
class Tour {
  const Tour({
    required this.id,
    required this.name,
    required this.sport,
    required this.regionId,
    required this.place,
    required this.difficulty,
    required this.route,
    required this.scene,
    required this.summary,
    this.description = '',
    this.tips = const <String>[],
    this.bestMonths = const <int>[],
    this.highlights = const <Highlight>[],
    this.surfaces = const <Surface, double>{},
    this.wayTypes = const <WayType, double>{},
    this.rating = 0,
    this.ratingCount = 0,
    this.authorId,
    this.custom = false,
  });

  final String id;
  final String name;
  final Sport sport;
  final String regionId;

  /// Where it starts, e.g. "Bari village, Bhandardara".
  final String place;
  final Difficulty difficulty;

  /// Geometry spec. Distance, climbing, the map and the profile come from it.
  final RouteSpec route;

  /// Cover illustration.
  final ScenicSpec scene;

  /// One line for cards.
  final String summary;

  /// Two to four sentences for the detail screen. No figures; the screen
  /// shows computed stats.
  final String description;

  /// Short practical tips.
  final List<String> tips;

  /// Months (1 to 12) when the route is at its best.
  final List<int> bestMonths;
  final List<Highlight> highlights;

  /// Share of the distance per surface; values sum to 1.
  final Map<Surface, double> surfaces;

  /// Share of the distance per way type; values sum to 1.
  final Map<WayType, double> wayTypes;

  /// Average rating out of 5, or 0 when unrated.
  final double rating;
  final int ratingCount;

  /// The person who recommended the route, if any.
  final String? authorId;

  /// True for routes the user planned in this session.
  final bool custom;
}

/// One outing: somebody did (all or part of) a tour at some time.
@immutable
class Activity {
  const Activity({
    required this.id,
    required this.personId,
    required this.tourId,
    required this.start,
    this.title,
    this.caption = '',
    this.companionIds = const <String>[],
    this.effort = 1.0,
    this.fraction = 1.0,
    this.kudos = 0,
  });

  final String id;
  final String personId;
  final String tourId;

  /// When they set off (local time).
  final DateTime start;

  /// Their own title for the outing; falls back to the tour name.
  final String? title;

  /// A sentence or two they wrote about it.
  final String caption;

  /// People who came along.
  final List<String> companionIds;

  /// Moving time relative to the standard estimate: 0.9 is 10 percent
  /// quicker, 1.2 is 20 percent slower.
  final double effort;

  /// How much of the tour was completed (0 to 1); 1 for a full outing.
  final double fraction;

  /// Kudos from other people, before the user's own.
  final int kudos;
}

/// What an [Activity] amounted to, computed from its tour.
@immutable
class ActivityStats {
  const ActivityStats({
    required this.distanceKm,
    required this.ascentM,
    required this.descentM,
    required this.maxAltM,
    required this.movingMinutes,
  });

  final double distanceKm;
  final double ascentM;
  final double descentM;
  final double maxAltM;
  final int movingMinutes;

  double get avgSpeedKmh =>
      movingMinutes <= 0 ? 0 : distanceKm / (movingMinutes / 60);

  /// Minutes per kilometre, for runs and hikes.
  double get paceMinPerKm => distanceKm <= 0 ? 0 : movingMinutes / distanceKm;
}

/// A comment on an activity.
@immutable
class Comment {
  const Comment({
    required this.id,
    required this.personId,
    required this.text,
    required this.at,
  });

  final String id;
  final String personId;
  final String text;
  final DateTime at;
}

/// A curated set of tours, e.g. "Monsoon waterfalls of the Sahyadri".
@immutable
class Collection {
  const Collection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.blurb,
    required this.tourIds,
    required this.scene,
  });

  final String id;
  final String title;
  final String subtitle;
  final String blurb;
  final List<String> tourIds;
  final ScenicSpec scene;
}

/// One item in the home feed.
@immutable
sealed class FeedEntry {
  const FeedEntry();
}

/// Someone's outing.
class ActivityEntry extends FeedEntry {
  const ActivityEntry(this.activity);
  final Activity activity;
}

/// A collection suggested between posts.
class CollectionEntry extends FeedEntry {
  const CollectionEntry(this.collection);
  final Collection collection;
}

/// A single route suggested between posts, with the reason it is shown.
class TourEntry extends FeedEntry {
  const TourEntry(this.tour, this.reason);
  final Tour tour;
  final String reason;
}

/// What a notification is about.
enum NoticeKind { kudos, comment, follow, recap, suggestion, milestone }

/// An entry in the notifications list.
@immutable
class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.text,
    required this.at,
    this.personId,
    this.route,
  });

  final String id;
  final NoticeKind kind;

  /// The message, without the person's name (the list prefixes it).
  final String text;
  final DateTime at;
  final String? personId;

  /// Named route to open when tapped, e.g. `/activity/a-12`.
  final String? route;
}

/// A region map that can be "downloaded" for offline use.
@immutable
class OfflineMap {
  const OfflineMap({required this.regionId, required this.sizeMb});
  final String regionId;
  final int sizeMb;
}
