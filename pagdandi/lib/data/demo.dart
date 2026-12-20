import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/core/nav.dart';
import 'package:pagdandi/data/activities.dart';
import 'package:pagdandi/data/collections.dart';
import 'package:pagdandi/data/comments.dart';
import 'package:pagdandi/data/network.dart';
import 'package:pagdandi/data/notices.dart';
import 'package:pagdandi/data/offline_maps.dart';
import 'package:pagdandi/data/people.dart';
import 'package:pagdandi/data/recap.dart';
import 'package:pagdandi/data/regions.dart';
import 'package:pagdandi/data/tours.dart';

export 'package:pagdandi/data/recap.dart';

/// A highlight together with the route it lies on.
typedef TourHighlight = ({Highlight highlight, Tour tour});

/// The one door to the hardcoded world. Screens read every person, route,
/// outing and number through here and never import the data files
/// themselves, so the world can be rearranged without touching a screen.
///
/// Whatever depends only on hardcoded data is worked out once and kept;
/// whatever depends on what the user did this session is read from the
/// [AppState] passed in, so the answer is always current.
abstract final class Demo {
  /// The frozen present of the demo: Saturday 12 December 2026, 9:30 am.
  static final DateTime now = DateTime(2026, 12, 12, 9, 30);

  /// Id of the user, Tara Deshmukh.
  static const String meId = kMeId;

  /// The region the user lives in.
  static const String homeRegionId = 'sahyadri';

  // People.

  static final Map<String, Person> _peopleById = <String, Person>{
    for (final Person p in kPeople) p.id: p,
  };

  static final List<Person> _others = List<Person>.unmodifiable(
    kPeople.where((Person p) => p.id != kMeId),
  );

  static final Set<String> _followerIds = kFollowerIds.toSet();

  static final List<Person> _followers = List<Person>.unmodifiable(
    kFollowerIds.map(person),
  );

  /// The user.
  static Person get me => _peopleById[kMeId]!;

  /// Everyone except the user, in cast order.
  static List<Person> get people => _others;

  /// The person with [id]. An unknown id gives a harmless stand-in rather
  /// than an error, so a stale link can never take a screen down.
  static Person person(String id) =>
      _peopleById[id] ??
      Person(id: id, name: 'Someone', home: '', hue: _hash(id) % 360);

  /// Whether [id] is the user.
  static bool isMe(String id) => id == kMeId;

  /// Whether the person with [id] follows the user.
  static bool followsYou(String id) => _followerIds.contains(id);

  /// People the user does not follow yet. Those who already follow her
  /// come first, because following back is the likeliest yes; then the
  /// rest in cast order.
  static List<Person> suggestedPeople(AppState state) {
    final List<Person> open = <Person>[
      for (final Person p in _others)
        if (!state.isFollowing(p.id)) p,
    ];
    return List<Person>.unmodifiable(<Person>[
      ...open.where((Person p) => _followerIds.contains(p.id)),
      ...open.where((Person p) => !_followerIds.contains(p.id)),
    ]);
  }

  /// The people the user follows, in cast order.
  static List<Person> following(AppState state) =>
      List<Person>.unmodifiable(<Person>[
        for (final Person p in _others)
          if (state.isFollowing(p.id)) p,
      ]);

  /// The people who follow the user, in cast order.
  static List<Person> get followers => _followers;

  // Regions.

  static final Map<String, Region> _regionsById = <String, Region>{
    for (final Region r in kRegions) r.id: r,
  };

  static List<Region> get regions => kRegions;

  static Region? region(String id) => _regionsById[id];

  // Routes.

  static final Map<String, Tour> _toursById = <String, Tour>{
    for (final Tour t in kTours) t.id: t,
  };

  static final Map<String, int> _catalogueIndex = <String, int>{
    for (int i = 0; i < kTours.length; i++) kTours[i].id: i,
  };

  static final Map<String, List<Tour>> _toursByRegion = _group<String, Tour>(
    kTours,
    (Tour t) => t.regionId,
  );

  static final Map<Sport, List<Tour>> _toursBySport = _group<Sport, Tour>(
    kTours,
    (Tour t) => t.sport,
  );

  /// The catalogue, region by region.
  static List<Tour> get tours => kTours;

  /// The route with [id]: from the catalogue, or else one the user planned
  /// this session.
  static Tour? tour(String id, [AppState? state]) =>
      _toursById[id] ?? state?.plannedTour(id);

  /// Catalogue routes in a region, in catalogue order.
  static List<Tour> toursIn(String regionId) =>
      _toursByRegion[regionId] ?? const <Tour>[];

  /// Catalogue routes for a sport, in catalogue order.
  static List<Tour> toursFor(Sport sport) =>
      _toursBySport[sport] ?? const <Tour>[];

  /// Home routes roughly by how far their start is from the middle of Pune,
  /// so the city's own hills come first and the long drives last.
  static const List<String> _byDistanceFromPune = <String>[
    'vetal-tekdi-run',
    'taljai-run',
    'lavasa-ride',
    'katraj-sinhagad',
    'khadakwasla-spin',
    'sinhagad-climb',
    'sinhagad-trail',
    'panshet-trail-ride',
    'tamhini-ride',
    'lohagad',
    'rajgad',
    'torna',
    'rajmachi-trail-ride',
    'andharban',
    'harishchandragad',
    'kalsubai',
  ];

  static final List<Tour> _nearYou = () {
    final List<Tour> home = toursIn(homeRegionId);
    int rank(Tour t) {
      final int i = _byDistanceFromPune.indexOf(t.id);
      return i < 0 ? _byDistanceFromPune.length + home.indexOf(t) : i;
    }

    return List<Tour>.unmodifiable(
      List<Tour>.of(home)..sort((Tour a, Tour b) => rank(a).compareTo(rank(b))),
    );
  }();

  /// The home region's routes, nearest to Pune first.
  static List<Tour> get nearYou => _nearYou;

  static final Map<int, List<Tour>> _inSeason = <int, List<Tour>>{};

  /// Catalogue routes at their best in [month] (default: the month of
  /// [now]), best rated first.
  static List<Tour> inSeason([int? month]) {
    final int m = month ?? now.month;
    return _inSeason[m] ??= List<Tour>.unmodifiable(
      kTours.where((Tour t) => t.bestMonths.contains(m)).toList()
        ..sort(_bestRatedFirst),
    );
  }

  static int _bestRatedFirst(Tour a, Tour b) {
    final int byRating = b.rating.compareTo(a.rating);
    if (byRating != 0) return byRating;
    final int byCount = b.ratingCount.compareTo(a.ratingCount);
    if (byCount != 0) return byCount;
    return (_catalogueIndex[a.id] ?? 0).compareTo(_catalogueIndex[b.id] ?? 0);
  }

  /// Saved routes, the most recently saved first, planned ones included.
  static List<Tour> savedTours(AppState state) =>
      List<Tour>.unmodifiable(<Tour>[
        for (final String id in state.savedTourIds.toList().reversed)
          if (tour(id, state) case final Tour t) t,
      ]);

  // Collections.

  static final Map<String, Collection> _collectionsById = <String, Collection>{
    for (final Collection c in kCollections) c.id: c,
  };

  static List<Collection> get collections => kCollections;

  static Collection? collection(String id) => _collectionsById[id];

  // Highlights.

  static final List<TourHighlight> _highlights = () {
    final List<TourHighlight> all = <TourHighlight>[
      for (final Tour t in kTours)
        for (final Highlight h in t.highlights) (highlight: h, tour: t),
    ];
    final Map<TourHighlight, int> order = <TourHighlight, int>{
      for (int i = 0; i < all.length; i++) all[i]: i,
    };
    all.sort((TourHighlight a, TourHighlight b) {
      final int bySaves = b.highlight.saves.compareTo(a.highlight.saves);
      return bySaves != 0 ? bySaves : order[a]!.compareTo(order[b]!);
    });
    return List<TourHighlight>.unmodifiable(all);
  }();

  static final Map<String, TourHighlight> _highlightsById =
      <String, TourHighlight>{
        for (final TourHighlight h in _highlights) h.highlight.id: h,
      };

  /// Every highlight with its route, most saved first.
  static List<TourHighlight> get highlights => _highlights;

  /// The highlight with [id] and its route.
  static TourHighlight? highlight(String id) => _highlightsById[id];

  /// Saved highlights, the most recently saved first.
  static List<TourHighlight> savedHighlights(AppState state) =>
      List<TourHighlight>.unmodifiable(<TourHighlight>[
        for (final String id in state.savedHighlightIds.toList().reversed)
          if (_highlightsById[id] case final TourHighlight h) h,
      ]);

  // Outings.

  static final Map<String, Activity> _activitiesById = <String, Activity>{
    for (final Activity a in kActivities) a.id: a,
  };

  static final Map<String, List<Activity>> _activitiesByPerson =
      _group<String, Activity>(kActivities, (Activity a) => a.personId);

  static final Map<String, List<Activity>> _activitiesByTour =
      _group<String, Activity>(kActivities, (Activity a) => a.tourId);

  /// Every hardcoded outing, newest first.
  static List<Activity> get activities => kActivities;

  /// The outing with [id]: hardcoded, or recorded this session.
  static Activity? activity(String id, [AppState? state]) =>
      _activitiesById[id] ?? state?.recordedActivity(id);

  /// A person's outings, newest first, with those recorded this session.
  static List<Activity> activitiesOf(String personId, [AppState? state]) {
    final List<Activity> base =
        _activitiesByPerson[personId] ?? const <Activity>[];
    final List<Activity> recorded = <Activity>[
      if (state != null)
        for (final Activity a in state.recordedActivities)
          if (a.personId == personId) a,
    ];
    return recorded.isEmpty ? base : _newestFirst(recorded, base);
  }

  /// Every outing on a route, newest first, with those recorded this
  /// session: who has been here.
  static List<Activity> activitiesOn(String tourId, [AppState? state]) {
    final List<Activity> base = _activitiesByTour[tourId] ?? const <Activity>[];
    final List<Activity> recorded = <Activity>[
      if (state != null)
        for (final Activity a in state.recordedActivities)
          if (a.tourId == tourId) a,
    ];
    return recorded.isEmpty ? base : _newestFirst(recorded, base);
  }

  /// The route an outing followed.
  static Tour? tourOf(Activity activity, [AppState? state]) =>
      tour(activity.tourId, state);

  static final Expando<ActivityStats> _stats = Expando<ActivityStats>(
    'activity stats',
  );

  static const ActivityStats _noStats = ActivityStats(
    distanceKm: 0,
    ascentM: 0,
    descentM: 0,
    maxAltM: 0,
    movingMinutes: 0,
  );

  /// What an outing amounted to: the part of its route it covered, at the
  /// sport's standard pace times its effort. An outing whose route cannot be
  /// found measures zero.
  static ActivityStats statsOf(Activity activity, [AppState? state]) {
    final ActivityStats? known = _stats[activity];
    if (known != null) return known;
    final Tour? route = tourOf(activity, state);
    if (route == null) return _noStats;
    final RouteStats part = RouteGeometry.of(route.route)
        .statsUpTo(activity.fraction);
    final double effort = activity.effort.isFinite && activity.effort > 0
        ? activity.effort
        : 1;
    return _stats[activity] = ActivityStats(
      distanceKm: part.distanceKm,
      ascentM: part.ascentM,
      descentM: part.descentM,
      maxAltM: part.maxAltM,
      movingMinutes: (part.minutesFor(route.sport) * effort).round(),
    );
  }

  /// The outing's own title, or else the name of its route.
  static String titleOf(Activity activity, [AppState? state]) {
    final String own = activity.title?.trim() ?? '';
    if (own.isNotEmpty) return own;
    return tourOf(activity, state)?.name ?? 'Outing';
  }

  // The feed.

  /// The suggestions slotted between posts. They depend only on the
  /// hardcoded world, so they are chosen once.
  static final ({Collection? first, TourEntry? tour, Collection? second})
  _feedPicks = () {
    final int month = now.month;
    double seasonShare(Collection c) {
      final List<Tour> found = <Tour>[
        for (final String id in c.tourIds)
          if (_toursById[id] case final Tour t) t,
      ];
      if (found.isEmpty) return 0;
      return found.where((Tour t) => t.bestMonths.contains(month)).length /
          found.length;
    }

    final List<Collection> ranked = List<Collection>.of(kCollections);
    final Map<Collection, double> share = <Collection, double>{
      for (final Collection c in ranked) c: seasonShare(c),
    };
    final Map<Collection, int> order = <Collection, int>{
      for (int i = 0; i < ranked.length; i++) ranked[i]: i,
    };
    ranked.sort((Collection a, Collection b) {
      final int byShare = share[b]!.compareTo(share[a]!);
      return byShare != 0 ? byShare : order[a]!.compareTo(order[b]!);
    });

    final Set<String> done = <String>{
      for (final Activity a in _activitiesByPerson[kMeId] ?? const <Activity>[])
        a.tourId,
    };
    final List<Tour> season = inSeason(month);
    // A route the user starts with saved is already on their list, so the
    // card goes to one they have neither done nor saved while there is one.
    final Iterable<Tour> untried = season.where(
      (Tour t) => !done.contains(t.id),
    );
    final Tour? fresh =
        untried.where((Tour t) => !_startingSaves.contains(t.id)).firstOrNull ??
        untried.firstOrNull;
    TourEntry? pick;
    if (fresh != null) {
      pick = TourEntry(
        fresh,
        'At its best in ${Fmt.monthName(month)}, and new to you',
      );
    } else if (season.isNotEmpty) {
      pick = TourEntry(season.first, 'At its best in ${Fmt.monthName(month)}');
    } else if (kTours.isNotEmpty) {
      final Tour best = (List<Tour>.of(kTours)..sort(_bestRatedFirst)).first;
      pick = TourEntry(best, 'Rated highly by people who have been');
    }
    return (
      first: ranked.isNotEmpty ? ranked[0] : null,
      tour: pick,
      second: ranked.length > 1 ? ranked[1] : null,
    );
  }();

  /// The home feed, newest first: outings by the user and by the people she
  /// follows, recorded ones included, with a collection after the third
  /// post, a route after the seventh and another collection after the
  /// twelfth.
  static List<FeedEntry> feed(AppState state) {
    final List<Activity> posts = _newestFirst(
      <Activity>[
        for (final Activity a in state.recordedActivities)
          if (a.personId == kMeId || state.isFollowing(a.personId)) a,
      ],
      kActivities.where(
        (Activity a) => a.personId == kMeId || state.isFollowing(a.personId),
      ),
    );
    final ({Collection? first, TourEntry? tour, Collection? second}) picks =
        _feedPicks;
    final List<FeedEntry> out = <FeedEntry>[];
    for (int i = 0; i < posts.length; i++) {
      out.add(ActivityEntry(posts[i]));
      final int shown = i + 1;
      if (shown == 3 && picks.first != null) {
        out.add(CollectionEntry(picks.first!));
      } else if (shown == 7 && picks.tour != null) {
        out.add(picks.tour!);
      } else if (shown == 12 && picks.second != null) {
        out.add(CollectionEntry(picks.second!));
      }
    }
    return List<FeedEntry>.unmodifiable(out);
  }

  // Comments and cheers.

  /// Comments on an outing, oldest first: the hardcoded ones, then the
  /// user's own from this session.
  static List<Comment> comments(String activityId, AppState state) {
    final List<Comment> base = kComments[activityId] ?? const <Comment>[];
    final List<Comment> mine = state.commentsOn(activityId);
    if (mine.isEmpty) return base;
    return List<Comment>.unmodifiable(<Comment>[...base, ...mine]);
  }

  /// Cheers on an outing, the user's own included.
  static int kudos(Activity activity, AppState state) =>
      activity.kudos + (state.isLiked(activity.id) ? 1 : 0);

  /// At most this many faces are shown for the cheers on an outing.
  static const int _maxCheerers = 6;

  static final Expando<List<Person>> _cheerers = Expando<List<Person>>(
    'cheered by',
  );

  /// A handful of cast members who cheered an outing, the same ones every
  /// time: first anyone a notification already named, then the people who
  /// came along, then a fixed shuffle of the likeliest audience. Never the
  /// author, never the user (her own cheer lives in the state) and never
  /// more than the outing's count of cheers.
  static List<Person> cheeredBy(Activity activity) {
    final List<Person>? known = _cheerers[activity];
    if (known != null) return known;
    final int limit = math.min(math.max(activity.kudos, 0), _maxCheerers);
    final List<Person> out = <Person>[];
    final Set<String> seen = <String>{activity.personId, kMeId};
    void add(String id) {
      if (out.length >= limit || !seen.add(id)) return;
      final Person? p = _peopleById[id];
      if (p != null) out.add(p);
    }

    final String link = Routes.activity(activity.id);
    for (final Notice n in kNotices) {
      if (n.kind == NoticeKind.kudos && n.route == link && n.personId != null) {
        add(n.personId!);
      }
    }
    activity.companionIds.forEach(add);
    List<String> shuffled(Iterable<String> ids) =>
        ids.toList()..sort((String a, String b) {
          final int byHash = _hash('${activity.id}|$a')
              .compareTo(_hash('${activity.id}|$b'));
          return byHash != 0 ? byHash : a.compareTo(b);
        });
    // The user's outings reach her followers first; anyone else's reach the
    // whole cast.
    if (activity.personId == kMeId) shuffled(kFollowerIds).forEach(add);
    shuffled(_others.map((Person p) => p.id)).forEach(add);
    return _cheerers[activity] = List<Person>.unmodifiable(out);
  }

  // Everything else.

  static List<Notice> get notices => kNotices;

  static List<OfflineMap> get offlineMaps => kOfflineMaps;

  /// The trail network the route planner works on.
  static TrailNetworkSpec get network => kPlannerNetwork;

  /// Turns a path found by the planner into a route the rest of the app can
  /// show like any other: same map, same profile, same numbers.
  ///
  /// The route is drawn with straight joins through the path's own dense
  /// polyline over the network's terrain, at the path's distance and between
  /// its lowest and highest points, so its computed figures agree with what
  /// the planner showed. A path that comes back exactly the way it went is
  /// an out-and-back, one that returns by another way a loop.
  static Tour plannedTour({
    required String id,
    required String name,
    required Sport sport,
    required PlannedPath path,
  }) {
    final RouteGeometry measured = path.geometry;
    final RouteStats stats = measured.stats;
    final int wayOut = _wayOut(path);
    final bool roundTrip =
        path.nodes.length > 2 && path.nodes.first.id == path.nodes.last.id;
    final RouteKind kind = wayOut > 0
        ? RouteKind.outAndBack
        : (roundTrip ? RouteKind.loop : RouteKind.pointToPoint);
    final RouteSpec route = RouteSpec(
      terrain: measured.terrain ?? network.terrain,
      points: wayOut > 0 ? measured.pointsUpTo(0.5) : measured.points,
      kind: kind,
      distanceKm: measured.distanceKm,
      minAlt: stats.minAltM,
      maxAlt: stats.maxAltM,
      smooth: false,
    );
    final RouteStats drawn = RouteGeometry.of(route).stats;

    final Set<HighlightKind> passes = <HighlightKind>{
      for (final TrailNode n in path.nodes) n.kind,
    };
    final List<ScenicTime> times = <ScenicTime>[
      ScenicTime.dawn,
      ScenicTime.day,
      ScenicTime.golden,
    ];
    final ScenicSpec scene = ScenicSpec(
      seed: _hash(id) % 100000,
      biome: ScenicBiome.sahyadri,
      time: times[_hash('$id|time') % times.length],
      features: <ScenicFeature>{
        sport.isBike ? ScenicFeature.cyclist : ScenicFeature.hiker,
        if (passes.contains(HighlightKind.fort)) ScenicFeature.fort,
        if (passes.contains(HighlightKind.temple)) ScenicFeature.temple,
        if (passes.contains(HighlightKind.waterfall)) ScenicFeature.waterfall,
        if (passes.contains(HighlightKind.lake)) ScenicFeature.lake,
        ScenicFeature.birds,
      },
    );

    return Tour(
      id: id,
      name: name,
      sport: sport,
      regionId: homeRegionId,
      place: path.nodes.first.name,
      difficulty: Difficulty.estimate(sport, drawn.distanceKm, drawn.ascentM),
      route: route,
      scene: scene,
      summary: _plannedSummary(sport, kind, path, wayOut),
      description: _plannedDescription(path),
      surfaces: path.surfaces,
      wayTypes: path.wayTypes,
      highlights: const <Highlight>[],
      authorId: kMeId,
      custom: true,
    );
  }

  /// The number of edges on the way out when [path] comes back exactly the
  /// way it went, or 0.
  static int _wayOut(PlannedPath path) {
    final int n = path.edges.length;
    if (n < 2 || n.isOdd) return 0;
    for (int i = 0; i < n ~/ 2; i++) {
      final int j = n - 1 - i;
      if (!identical(path.edges[i], path.edges[j]) ||
          path.forward[i] == path.forward[j]) {
        return 0;
      }
    }
    return n ~/ 2;
  }

  /// The stop most worth naming between the ends of [path]: a summit or a
  /// fort before a village or a tea stall, the first one met on a tie.
  static TrailNode? _notableStop(PlannedPath path) {
    const List<HighlightKind> priority = <HighlightKind>[
      HighlightKind.summit,
      HighlightKind.fort,
      HighlightKind.temple,
      HighlightKind.waterfall,
      HighlightKind.lake,
      HighlightKind.pass,
      HighlightKind.viewpoint,
      HighlightKind.meadow,
      HighlightKind.forest,
      HighlightKind.beach,
      HighlightKind.village,
      HighlightKind.cafe,
    ];
    TrailNode? best;
    int bestRank = priority.length;
    for (int i = 1; i < path.nodes.length - 1; i++) {
      final TrailNode n = path.nodes[i];
      final int rank = priority.indexOf(n.kind);
      final int r = rank < 0 ? priority.length - 1 : rank;
      if (r < bestRank) {
        best = n;
        bestRank = r;
      }
    }
    return best;
  }

  static String _plannedSummary(
    Sport sport,
    RouteKind kind,
    PlannedPath path,
    int wayOut,
  ) {
    final String what = sport.label.toLowerCase();
    final String from = path.nodes.first.name;
    switch (kind) {
      case RouteKind.outAndBack:
        return 'Your own $what from $from to ${path.nodes[wayOut].name} and back';
      case RouteKind.loop:
        final TrailNode? via = _notableStop(path);
        return via == null
            ? 'Your own $what, round from $from'
            : 'Your own $what from $from, round by ${via.name}';
      case RouteKind.pointToPoint:
        return 'Your own $what from $from to ${path.nodes.last.name}';
    }
  }

  /// How a kind of way reads in a sentence: "mostly on mountain paths".
  static const Map<WayType, String> _wayWords = <WayType, String>{
    WayType.footpath: 'footpaths',
    WayType.mountainPath: 'mountain paths',
    WayType.forestTrack: 'forest tracks',
    WayType.singletrack: 'singletrack',
    WayType.cycleway: 'cycleways',
    WayType.road: 'roads',
    WayType.stairs: 'stone steps',
  };

  static String _plannedDescription(PlannedPath path) {
    final String start = path.nodes.first.name;
    final String end = path.nodes.last.name;
    final List<String> stops = <String>[];
    for (int i = 1; i < path.nodes.length - 1; i++) {
      final String name = path.nodes[i].name;
      if (name != start && name != end && !stops.contains(name)) {
        stops.add(name);
      }
    }
    final List<MapEntry<WayType, double>> ways = path.wayTypes.entries.toList()
      ..sort(
        (MapEntry<WayType, double> a, MapEntry<WayType, double> b) =>
            b.value.compareTo(a.value),
      );
    final String how = ways.isEmpty
        ? ''
        : (ways.length == 1 || ways.first.value >= 0.6)
        ? ', mostly on ${_wayWords[ways.first.key]}'
        : ', on a mix of ${_wayWords[ways[0].key]} and '
              '${_wayWords[ways[1].key]}';
    final String opening = 'You planned this one yourself$how.';
    if (stops.isEmpty) return opening;
    final List<String> named = stops.take(4).toList();
    final String list = named.length == 1
        ? named.first
        : '${named.sublist(0, named.length - 1).join(', ')} and ${named.last}';
    return '$opening Along the way it passes $list.';
  }

  /// The routes the demo starts with saved, in the order they were saved, so
  /// the newest save, Kedarkantha, lists first.
  static const List<String> _startingSaves = <String>[
    'chembra',
    'kumara-parvatha',
    'valley-of-flowers',
    'kedarkantha',
  ];

  /// The state the demo starts in, as a new object on every call: a few
  /// outings already cheered, four saved routes, two saved highlights, the
  /// thirteen people the user follows, the home map downloaded, the newest
  /// three notifications unread and two recent searches.
  static AppState seedState() => AppState(
    liked: const <String>[
      'a-arjun-003',
      'a-ananya-003',
      'a-kabir-004',
      'a-dev-003',
    ],
    saved: _startingSaves,
    savedHighlights: const <String>['chembra-heart-lake', 'kedarkantha-summit'],
    following: kInitialFollowingIds,
    downloaded: const <String>[homeRegionId],
    unreadNotices: <String>[for (final Notice n in kNotices.take(3)) n.id],
    recentSearches: const <String>['Kedarkantha', 'Lonavala'],
  );

  // Search.

  static final List<({Tour tour, String name, String place, String region})>
  _tourKeys = <({Tour tour, String name, String place, String region})>[
    for (final Tour t in kTours)
      (
        tour: t,
        name: t.name.toLowerCase(),
        place: t.place.toLowerCase(),
        region: () {
          final Region? r = _regionsById[t.regionId];
          return r == null ? '' : '${r.name}\n${r.area}'.toLowerCase();
        }(),
      ),
  ];

  /// Routes, highlights, people and regions whose names contain [query],
  /// ignoring case. Routes also match on where they start and on their
  /// region, people on their home town. An empty query finds nothing.
  static SearchResults search(String query) {
    final String q = query.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    if (q.isEmpty) return const SearchResults(query: '');
    bool has(String text) => text.toLowerCase().contains(q);

    // Routes named after the query first, then those starting there, then
    // the rest of a matching region.
    final List<Tour> named = <Tour>[];
    final List<Tour> placed = <Tour>[];
    final List<Tour> regional = <Tour>[];
    for (final ({Tour tour, String name, String place, String region}) k
        in _tourKeys) {
      if (k.name.contains(q)) {
        named.add(k.tour);
      } else if (k.place.contains(q)) {
        placed.add(k.tour);
      } else if (k.region.contains(q)) {
        regional.add(k.tour);
      }
    }
    final List<Tour> startsWith = named
        .where((Tour t) => t.name.toLowerCase().startsWith(q))
        .toList();
    return SearchResults(
      query: query.trim(),
      tours: List<Tour>.unmodifiable(<Tour>[
        ...startsWith,
        ...named.where((Tour t) => !startsWith.contains(t)),
        ...placed,
        ...regional,
      ]),
      highlights: List<TourHighlight>.unmodifiable(
        _highlights.where((TourHighlight h) => has(h.highlight.name)),
      ),
      people: List<Person>.unmodifiable(
        _others.where((Person p) => has(p.name) || has(p.home)),
      ),
      regions: List<Region>.unmodifiable(
        kRegions.where((Region r) => has(r.name) || has(r.area)),
      ),
    );
  }

  // The week and the year.

  /// The user's Monday-to-Sunday week that contains [now], against her
  /// weekly goal.
  static WeekSummary week(AppState state) {
    final DateTime monday = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - 1),
    );
    final DateTime nextMonday = DateTime(
      monday.year,
      monday.month,
      monday.day + 7,
    );
    final List<int> daily = List<int>.filled(7, 0);
    int count = 0;
    double km = 0;
    double ascent = 0;
    int minutes = 0;
    for (final Activity a in activitiesOf(kMeId, state)) {
      if (a.start.isBefore(monday) || !a.start.isBefore(nextMonday)) continue;
      final ActivityStats s = statsOf(a, state);
      count++;
      km += s.distanceKm;
      ascent += s.ascentM;
      minutes += s.movingMinutes;
      daily[a.start.weekday - 1] += s.movingMinutes;
    }
    return WeekSummary(
      start: monday,
      count: count,
      km: km,
      ascentM: ascent,
      minutes: minutes,
      goalMinutes: state.weeklyGoalMinutes,
      dailyMinutes: List<int>.unmodifiable(daily),
    );
  }

  static final Map<int, Recap> _baseRecaps = <int, Recap>{};
  static final Map<String, Recap> _othersRecaps = <String, Recap>{};
  static List<Activity> _lastRecorded = const <Activity>[];
  static int _lastYear = 0;
  static Recap? _lastRecap;

  /// The user's year in numbers, outings recorded this session included.
  static Recap recap(AppState state, {int year = 2026}) {
    final List<Activity> base =
        _activitiesByPerson[kMeId] ?? const <Activity>[];
    final List<Activity> recorded = <Activity>[
      for (final Activity a in state.recordedActivities)
        if (a.personId == kMeId && a.start.year == year) a,
    ];
    if (recorded.isEmpty) {
      return _baseRecaps[year] ??= _recapFrom(year, base, null);
    }
    final Recap? last = _lastRecap;
    if (last != null && _lastYear == year && _same(recorded, _lastRecorded)) {
      return last;
    }
    final Recap fresh = _recapFrom(year, <Activity>[
      ...recorded,
      ...base,
    ], state);
    _lastRecorded = recorded;
    _lastYear = year;
    _lastRecap = fresh;
    return fresh;
  }

  /// Anyone's year in numbers, by the same maths, for profile pages.
  static Recap recapOf(String personId, AppState state, {int year = 2026}) {
    if (personId == kMeId) return recap(state, year: year);
    return _othersRecaps['$personId|$year'] ??= _recapFrom(
      year,
      _activitiesByPerson[personId] ?? const <Activity>[],
      null,
    );
  }

  static Recap _recapFrom(int year, List<Activity> outings, AppState? state) =>
      Recap.from(
        year: year,
        activities: outings,
        statsOf: (Activity a) => statsOf(a, state),
        tourOf: (Activity a) => tourOf(a, state),
      );

  // Helpers.

  /// Whether two lists hold the very same outings in the same order. Ids
  /// are not enough: a fresh state starts counting recorded ids again.
  static bool _same(List<Activity> a, List<Activity> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  /// [recorded] and [hardcoded] as one list, newest first. On equal start
  /// times recorded outings go first, and each list keeps its own order.
  static List<Activity> _newestFirst(
    List<Activity> recorded,
    Iterable<Activity> hardcoded,
  ) {
    final List<(Activity, int)> all = <(Activity, int)>[];
    int i = 0;
    for (final Activity a in recorded) {
      all.add((a, i++));
    }
    for (final Activity a in hardcoded) {
      all.add((a, i++));
    }
    all.sort(((Activity, int) x, (Activity, int) y) {
      final int byStart = y.$1.start.compareTo(x.$1.start);
      return byStart != 0 ? byStart : x.$2.compareTo(y.$2);
    });
    return List<Activity>.unmodifiable(all.map(((Activity, int) e) => e.$1));
  }

  static Map<K, List<V>> _group<K, V>(List<V> items, K Function(V) keyOf) {
    final Map<K, List<V>> groups = <K, List<V>>{};
    for (final V item in items) {
      groups.putIfAbsent(keyOf(item), () => <V>[]).add(item);
    }
    return <K, List<V>>{
      for (final MapEntry<K, List<V>> e in groups.entries)
        e.key: List<V>.unmodifiable(e.value),
    };
  }

  /// A string hash that is the same on every platform, for picks that must
  /// not change between runs. Kept below 2^31 so the arithmetic is exact on
  /// the web as well.
  static int _hash(String text) {
    int h = 17;
    for (final int unit in text.codeUnits) {
      h = (h * 31 + unit) % 2147483647;
    }
    return h;
  }
}

/// What a search found, grouped by kind.
@immutable
class SearchResults {
  const SearchResults({
    required this.query,
    this.tours = const <Tour>[],
    this.highlights = const <TourHighlight>[],
    this.people = const <Person>[],
    this.regions = const <Region>[],
  });

  /// The query as typed, trimmed.
  final String query;

  final List<Tour> tours;
  final List<TourHighlight> highlights;
  final List<Person> people;
  final List<Region> regions;

  /// Everything found, all kinds together.
  int get total =>
      tours.length + highlights.length + people.length + regions.length;

  bool get isEmpty => total == 0;
  bool get isNotEmpty => total > 0;
}

/// The user's current week against her weekly goal.
@immutable
class WeekSummary {
  const WeekSummary({
    required this.start,
    required this.count,
    required this.km,
    required this.ascentM,
    required this.minutes,
    required this.goalMinutes,
    required this.dailyMinutes,
  });

  /// Monday of the week, at midnight.
  final DateTime start;

  /// Outings this week.
  final int count;
  final double km;
  final double ascentM;

  /// Minutes on the move this week.
  final int minutes;

  /// The weekly goal, in minutes.
  final int goalMinutes;

  /// Minutes on the move per day, Monday first: always seven values.
  final List<int> dailyMinutes;

  /// Share of the goal done, from 0 to 1.
  double get progress =>
      goalMinutes <= 0 ? 0 : (minutes / goalMinutes).clamp(0.0, 1.0);

  bool get goalReached => goalMinutes > 0 && minutes >= goalMinutes;

  /// Minutes still to go, never below zero.
  int get minutesLeft => math.max(0, goalMinutes - minutes);
}
