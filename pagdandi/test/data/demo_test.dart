import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/core/nav.dart';
import 'package:pagdandi/data/activities.dart';
import 'package:pagdandi/data/comments.dart';
import 'package:pagdandi/data/demo.dart';
import 'package:pagdandi/data/notices.dart';
import 'package:pagdandi/data/people.dart';

import '../support/catalogue_harness.dart' show undrawable;

Sport _sportOf(Activity a) => Demo.tourOf(a)!.sport;

String _regionOf(Activity a) => Demo.tourOf(a)!.regionId;

/// When an outing was over, at its moving pace.
DateTime _finish(Activity a, [AppState? state]) =>
    a.start.add(Duration(minutes: Demo.statsOf(a, state).movingMinutes));

int _minuteOfDay(DateTime t) => t.hour * 60 + t.minute;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Whether [route] names a page that exists, with an id that resolves.
bool _routeResolves(String route) {
  const Set<String> pages = <String>{
    Routes.shell,
    Routes.record,
    Routes.recap,
    Routes.search,
    Routes.notifications,
    Routes.stats,
    Routes.settings,
    Routes.people,
    Routes.offlineMaps,
    Routes.about,
  };
  if (pages.contains(route)) return true;
  final Map<String, bool Function(String id)> withId =
      <String, bool Function(String id)>{
        '/tour/': (String id) => Demo.tour(id) != null,
        '/tour-map/': (String id) => Demo.tour(id) != null,
        '/navigate/': (String id) => Demo.tour(id) != null,
        '/activity/': (String id) => Demo.activity(id) != null,
        '/collection/': (String id) => Demo.collection(id) != null,
        '/region/': (String id) => Demo.region(id) != null,
        '/person/': (String id) => kPeople.any((Person p) => p.id == id),
      };
  for (final MapEntry<String, bool Function(String id)> e in withId.entries) {
    if (route.startsWith(e.key)) return e.value(route.substring(e.key.length));
  }
  return false;
}

/// Two nodes of the planner network, as far apart as [sport] can be routed
/// between, and the path the planner finds.
PlannedPath _farPath(Sport sport, {bool roundTrip = false}) {
  final TrailNetwork net = TrailNetwork(Demo.network);
  final List<TrailNode> nodes = Demo.network.nodes;
  final List<(TrailNode, TrailNode)> pairs =
      <(TrailNode, TrailNode)>[
        for (int i = 0; i < nodes.length; i++)
          for (int j = i + 1; j < nodes.length; j++) (nodes[i], nodes[j]),
      ]..sort(
        ((TrailNode, TrailNode) a, (TrailNode, TrailNode) b) =>
            (b.$1.pos - b.$2.pos).distance.compareTo(
              (a.$1.pos - a.$2.pos).distance,
            ),
      );
  for (final (TrailNode a, TrailNode b) in pairs) {
    final PlannedPath? path = net.plan(
      <String>[a.id, b.id],
      sport,
      roundTrip: roundTrip,
    );
    if (path != null && path.edges.length >= 2) return path;
  }
  throw StateError('No route for ${sport.name} across the planner network');
}

/// Every string of the social world a user can read, labelled.
Map<String, String> _readableStrings() => <String, String>{
  for (final Person p in kPeople) ...<String, String>{
    'person ${p.id} name': p.name,
    'person ${p.id} home': p.home,
    'person ${p.id} bio': p.bio,
  },
  for (final Activity a in kActivities) ...<String, String>{
    if (a.title != null) 'activity ${a.id} title': a.title!,
    'activity ${a.id} caption': a.caption,
  },
  for (final List<Comment> list in kComments.values)
    for (final Comment c in list) 'comment ${c.id}': c.text,
  for (final Notice n in kNotices) 'notice ${n.id}': n.text,
};

void main() {
  final List<Activity> mine = Demo.activitiesOf(Demo.meId);

  group('the hardcoded world holds together', () {
    test('ids are unique and in house style', () {
      List<String> dupes(Iterable<String> ids) {
        final Set<String> seen = <String>{};
        return <String>[
          for (final String id in ids)
            if (!seen.add(id)) id,
        ];
      }

      expect(dupes(kPeople.map((Person p) => p.id)), isEmpty);
      expect(dupes(kActivities.map((Activity a) => a.id)), isEmpty);
      expect(
        dupes(<String>[
          for (final List<Comment> list in kComments.values)
            for (final Comment c in list) c.id,
        ]),
        isEmpty,
      );
      expect(dupes(kNotices.map((Notice n) => n.id)), isEmpty);
      expect(dupes(Demo.tours.map((Tour t) => t.id)), isEmpty);
      expect(
        dupes(Demo.highlights.map((TourHighlight h) => h.highlight.id)),
        isEmpty,
      );
      for (final Activity a in kActivities) {
        expect(a.id, matches(RegExp(r'^a-[a-z]+-\d{3}$')));
        expect(a.id.split('-')[1], a.personId, reason: a.id);
      }
    });

    test('every reference resolves', () {
      final Set<String> people = kPeople.map((Person p) => p.id).toSet();
      for (final Activity a in kActivities) {
        expect(people, contains(a.personId), reason: a.id);
        expect(Demo.tour(a.tourId), isNotNull, reason: '${a.id}: ${a.tourId}');
        expect(
          a.companionIds.toSet(),
          hasLength(a.companionIds.length),
          reason: a.id,
        );
        for (final String id in a.companionIds) {
          expect(people, contains(id), reason: a.id);
          expect(
            id,
            isNot(a.personId),
            reason: '${a.id} lists its author as company',
          );
        }
      }
      kComments.forEach((String activityId, List<Comment> list) {
        expect(Demo.activity(activityId), isNotNull, reason: activityId);
        expect(list, isNotEmpty);
        expect(list.length, lessThanOrEqualTo(5));
        for (final Comment c in list) {
          expect(people, contains(c.personId), reason: c.id);
        }
      });
      for (final Notice n in kNotices) {
        if (n.personId != null) {
          expect(people, contains(n.personId), reason: n.id);
        }
        if (n.route != null) {
          expect(
            _routeResolves(n.route!),
            isTrue,
            reason: '${n.id}: ${n.route}',
          );
        }
      }
      expect(kInitialFollowingIds.every(people.contains), isTrue);
      expect(kFollowerIds.every(people.contains), isTrue);
      for (final Tour t in Demo.tours) {
        expect(Demo.region(t.regionId), isNotNull, reason: t.id);
        if (t.authorId != null) {
          expect(people, contains(t.authorId), reason: t.id);
        }
      }
      for (final Collection c in Demo.collections) {
        for (final String id in c.tourIds) {
          expect(Demo.tour(id), isNotNull, reason: '${c.id}: $id');
        }
      }
      for (final OfflineMap m in Demo.offlineMaps) {
        expect(Demo.region(m.regionId), isNotNull);
      }
    });

    test('nothing happens after now', () {
      for (final Activity a in kActivities) {
        expect(a.start.isAfter(Demo.now), isFalse, reason: a.id);
        expect(
          _finish(a).isAfter(Demo.now),
          isFalse,
          reason: '${a.id} is still going on',
        );
      }
      kComments.forEach((String activityId, List<Comment> list) {
        final Activity a = Demo.activity(activityId)!;
        for (int i = 0; i < list.length; i++) {
          final Comment c = list[i];
          expect(
            c.at.isBefore(_finish(a)),
            isFalse,
            reason: '${c.id} before the outing was over',
          );
          expect(c.at.isAfter(Demo.now), isFalse, reason: c.id);
          if (i > 0) {
            expect(
              c.at.isBefore(list[i - 1].at),
              isFalse,
              reason: 'comments oldest first',
            );
          }
        }
      });
      for (int i = 0; i < kNotices.length; i++) {
        expect(
          kNotices[i].at.isAfter(Demo.now),
          isFalse,
          reason: kNotices[i].id,
        );
        if (i > 0) {
          expect(
            kNotices[i].at.isAfter(kNotices[i - 1].at),
            isFalse,
            reason: 'notices newest first',
          );
        }
      }
    });

    test('outings are sorted newest first', () {
      for (int i = 1; i < kActivities.length; i++) {
        expect(
          kActivities[i].start.isAfter(kActivities[i - 1].start),
          isFalse,
          reason: '${kActivities[i].id} after ${kActivities[i - 1].id}',
        );
      }
      expect(Demo.activities, same(kActivities));
    });

    test('the people: the user first, the cast in order', () {
      expect(kPeople.map((Person p) => p.id).toList(), <String>[
        'tara',
        'kabir',
        'meenal',
        'rohan',
        'gauri',
        'ananya',
        'arjun',
        'dev',
        'tenzin', //
        'zoya',
        'farhan',
        'joel',
        'nisha',
        'lakshmi',
        'vikram',
        'sana',
        'omkar',
        'pema',
      ]);
      expect(Demo.me.name, 'Tara Deshmukh');
      expect(Demo.me.home, 'Pune');
      expect(Demo.me.sports, <Sport>[Sport.hike, Sport.ride, Sport.run]);
      expect(Demo.person('kabir').sports, <Sport>[Sport.ride, Sport.mtb]);
      expect(Demo.person('pema').home, 'Gangtok');
      expect(Demo.me.followers, kFollowerIds.length);
      expect(Demo.me.following, kInitialFollowingIds.length);
      final List<int> hues = kPeople.map((Person p) => p.hue).toList()..sort();
      for (int i = 0; i < hues.length; i++) {
        final int next = i + 1 < hues.length ? hues[i + 1] : hues.first + 360;
        expect(
          next - hues[i],
          greaterThanOrEqualTo(10),
          reason: 'avatars too alike in colour',
        );
      }
      for (final Person p in kPeople) {
        expect(p.hue, inInclusiveRange(0, 359));
        expect(p.bio.trim(), isNotEmpty, reason: p.id);
        expect(p.bio.length, lessThanOrEqualTo(140), reason: p.id);
        expect(p.sports, isNotEmpty);
        expect(p.followers, inInclusiveRange(10, 5000));
        expect(p.following, inInclusiveRange(10, 5000));
      }
    });
  });

  group('Tara’s 2026', () {
    int count(bool Function(Activity a) test) => mine.where(test).length;
    double share(bool Function(Activity a) test) => count(test) / mine.length;
    List<String> toursIn(String regionId) => <String>[
      for (final Activity a in mine)
        if (_regionOf(a) == regionId) a.tourId,
    ];

    test('a year of outings, the latest on Wednesday 9 December', () {
      expect(mine.length, inInclusiveRange(54, 60));
      expect(mine.every((Activity a) => a.start.year == 2026), isTrue);
      expect(
        mine.last.start.isBefore(DateTime(2026, 1, 15)),
        isTrue,
        reason: 'starts in early January',
      );
      expect(_sameDay(mine.first.start, DateTime(2026, 12, 9)), isTrue);
      expect(mine.first.start.weekday, DateTime.wednesday);
      expect(Demo.now.difference(mine.first.start).inDays, 3);
      final Set<int> months = mine.map((Activity a) => a.start.month).toSet();
      expect(
        months,
        hasLength(12),
        reason: 'out in every month, as a notice says',
      );
    });

    test('the sport mix of a hiker who also rides and runs', () {
      expect(
        share((Activity a) => _sportOf(a) == Sport.hike),
        inInclusiveRange(0.36, 0.44),
      );
      expect(
        share((Activity a) => _sportOf(a) == Sport.ride),
        inInclusiveRange(0.31, 0.39),
      );
      expect(
        share((Activity a) => _sportOf(a) == Sport.run),
        inInclusiveRange(0.14, 0.20),
      );
      expect(
        share((Activity a) => _sportOf(a) == Sport.mtb),
        inInclusiveRange(0.06, 0.10),
      );
    });

    test('the monsoon is her season, nearly all of it in the Sahyadri', () {
      final List<Activity> rains = mine
          .where((Activity a) => Recap.isMonsoon(a.start))
          .toList();
      expect(rains.length / mine.length, inInclusiveRange(0.40, 0.45));
      expect(
        rains.where((Activity a) => _regionOf(a) == 'sahyadri').length /
            rains.length,
        greaterThanOrEqualTo(0.9),
      );
      final Set<String> wet = rains.map((Activity a) => a.tourId).toSet();
      expect(
        wet,
        containsAll(<String>[
          'kalsubai',
          'harishchandragad',
          'andharban',
          'lohagad',
          'rajgad',
          'torna',
          'tamhini-ride',
        ]),
      );
      expect(
        rains.where((Activity a) => a.tourId.startsWith('sinhagad')).length,
        greaterThanOrEqualTo(4),
        reason: 'Sinhagad again and again',
      );
    });

    test(
      'mostly weekends; weekdays are dawn outings, evenings, holidays or trips',
      () {
        expect(
          share((Activity a) => Recap.isWeekend(a.start)),
          inInclusiveRange(0.6, 0.8),
        );
        final Set<DateTime> holidays = <DateTime>{
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 26),
          DateTime(2026, 4, 3),
          DateTime(2026, 10, 2),
        };
        for (final Activity a in mine) {
          if (Recap.isWeekend(a.start) || _regionOf(a) != 'sahyadri') continue;
          final bool beforeWork = _minuteOfDay(a.start) < 7 * 60 + 30;
          final bool afterWork = a.start.hour >= 16;
          final bool holiday = holidays.contains(
            DateTime(a.start.year, a.start.month, a.start.day),
          );
          expect(
            beforeWork || afterWork || holiday,
            isTrue,
            reason: '${a.id} is in office hours',
          );
        }
      },
    );

    test(
      'about a third start before 6:30 am and a few in the late afternoon',
      () {
        expect(
          share((Activity a) => Recap.isDawn(a.start)),
          inInclusiveRange(0.28, 0.38),
        );
        expect(
          count((Activity a) => _minuteOfDay(a.start) >= 15 * 60 + 30),
          inInclusiveRange(3, 8),
        );
      },
    );

    test('the trips of the year', () {
      void trip(
        String region,
        int month,
        List<String> must, {
        int min = 2,
        int max = 4,
      }) {
        final List<Activity> there = mine
            .where((Activity a) => _regionOf(a) == region)
            .toList();
        expect(there.length, inInclusiveRange(min, max), reason: region);
        expect(
          there.every((Activity a) => a.start.month == month),
          isTrue,
          reason: region,
        );
        expect(toursIn(region), containsAll(must), reason: region);
      }

      trip('konkan', 2, <String>[], max: 3);
      trip('satpura', 3, <String>['bhedaghat'], max: 5);
      expect(
        toursIn('satpura').where((String id) => id != 'bhedaghat'),
        isNotEmpty,
        reason: 'Pachmarhi as well',
      );
      trip('garhwal', 5, <String>['tungnath-chandrashila']);
      trip('ladakh', 8, <String>['khardung-la', 'leh-heritage-walk'], max: 2);
      trip('dhauladhar', 10, <String>['triund', 'bir-billing-climb'], max: 2);
      trip('western-ghats', 11, <String>[
        'kudremukh',
        'coonoor-kotagiri',
      ], max: 3);

      final Activity pass = mine.firstWhere(
        (Activity a) => a.tourId == 'khardung-la',
      );
      final Activity walk = mine.firstWhere(
        (Activity a) => a.tourId == 'leh-heritage-walk',
      );
      final int daysBetween =
          DateTime(pass.start.year, pass.start.month, pass.start.day)
              .difference(
                DateTime(walk.start.year, walk.start.month, walk.start.day),
              )
              .inDays;
      expect(
        daysBetween,
        inInclusiveRange(1, 3),
        reason: 'the walk acclimatises her for the pass',
      );
      final Activity top = mine.reduce(
        (Activity a, Activity b) =>
            Demo.statsOf(b).maxAltM > Demo.statsOf(a).maxAltM ? b : a,
      );
      expect(
        top.tourId,
        'khardung-la',
        reason: 'the highest point of her year',
      );
    });

    test('the local staples come round again and again', () {
      final Map<String, int> least = <String, int>{
        'vetal-tekdi-run': 4,
        'taljai-run': 3,
        'khadakwasla-spin': 4,
        'sinhagad-trail': 4,
        'sinhagad-climb': 4,
      };
      least.forEach((String id, int n) {
        final List<Activity> on = mine
            .where((Activity a) => a.tourId == id)
            .toList();
        expect(on.length, greaterThanOrEqualTo(n), reason: id);
        expect(
          on.map((Activity a) => a.start.month).toSet().length,
          greaterThanOrEqualTo(3),
          reason: id,
        );
      });
    });

    test('effort, one outing rained off, and cheers', () {
      for (final Activity a in mine) {
        expect(a.effort, inInclusiveRange(0.85, 1.2), reason: a.id);
        expect(a.kudos, inInclusiveRange(4, 45), reason: a.id);
      }
      final List<Activity> short = mine
          .where((Activity a) => a.fraction < 1)
          .toList();
      expect(short, hasLength(1));
      expect(short.single.fraction, closeTo(0.6, 0.05));
      expect(
        short.single.caption,
        matches(RegExp(r'rain|downpour', caseSensitive: false)),
      );
      expect(
        mine.where((Activity a) => a.fraction != 1 && a.fraction >= 1),
        isEmpty,
      );
    });

    test('titles for the big days, captions for most, in her own words', () {
      expect(count((Activity a) => a.title != null), inInclusiveRange(10, 30));
      expect(
        share((Activity a) => a.caption.trim().isNotEmpty),
        greaterThanOrEqualTo(0.8),
      );
      for (final Activity a in mine) {
        final String text = a.caption.trim();
        if (text.isEmpty) continue;
        expect(
          RegExp(r'[.?](\s|$)').allMatches(text).length,
          inInclusiveRange(1, 3),
          reason: a.id,
        );
        expect(text.length, lessThanOrEqualTo(220), reason: a.id);
      }
    });

    test('Kabir on most rides, Meenal on most treks, a clear top three', () {
      final List<Activity> wheels = mine
          .where((Activity a) => _sportOf(a).isBike)
          .toList();
      final List<Activity> treks = mine
          .where((Activity a) => _sportOf(a) == Sport.hike)
          .toList();
      expect(
        wheels.where((Activity a) => a.companionIds.contains('kabir')).length /
            wheels.length,
        greaterThan(0.6),
      );
      expect(
        treks.where((Activity a) => a.companionIds.contains('meenal')).length /
            treks.length,
        greaterThan(0.5),
      );
      final Recap year = Demo.recap(Demo.seedState());
      expect(year.buddies.take(3).map((BuddyCount b) => b.personId), <String>[
        'kabir',
        'meenal',
        'gauri',
      ]);
    });
  });

  group('the cast’s outings', () {
    final List<Activity> theirs = kActivities
        .where((Activity a) => a.personId != Demo.meId)
        .toList();
    final DateTime fiveWeeksAgo = Demo.now.subtract(const Duration(days: 35));

    test('about forty by the people she follows, most of them recent', () {
      final List<Activity> followed = theirs
          .where((Activity a) => kInitialFollowingIds.contains(a.personId))
          .toList();
      expect(followed.length, inInclusiveRange(35, 48));
      expect(
        followed.where((Activity a) => a.start.isAfter(fiveWeeksAgo)).length /
            followed.length,
        greaterThanOrEqualTo(0.65),
      );
      final DateTime yesterday = Demo.now.subtract(const Duration(days: 1));
      expect(
        followed.where((Activity a) => _sameDay(a.start, yesterday)).length,
        greaterThanOrEqualTo(2),
      );
      expect(
        followed.where((Activity a) => _sameDay(a.start, Demo.now)).length,
        greaterThanOrEqualTo(2),
      );
      for (final String id in kInitialFollowingIds) {
        expect(
          followed.where((Activity a) => a.personId == id).length,
          greaterThanOrEqualTo(2),
          reason: id,
        );
      }
    });

    test('a handful by the people she does not follow yet', () {
      final List<String> strangers = <String>[
        'vikram',
        'sana',
        'omkar',
        'pema',
      ];
      final List<Activity> theirOwn = theirs
          .where((Activity a) => strangers.contains(a.personId))
          .toList();
      expect(theirOwn.length, inInclusiveRange(4, 10));
      for (final String id in strangers) {
        expect(kInitialFollowingIds, isNot(contains(id)));
        expect(Demo.activitiesOf(id), isNotEmpty, reason: id);
      }
    });

    test('each mostly on routes near home', () {
      const Map<String, String> homeRegion = <String, String>{
        'Pune': 'sahyadri',
        'Mumbai': 'sahyadri',
        'Nashik': 'sahyadri',
        'Satara': 'sahyadri',
        'Dehradun': 'garhwal',
        'Dharamshala': 'dhauladhar',
        'Leh': 'ladakh',
        'Bhopal': 'satpura',
        'Jabalpur': 'satpura',
        'Margao': 'konkan',
        'Bengaluru': 'western-ghats',
        'Kochi': 'western-ghats',
        'Coonoor': 'western-ghats',
      };
      for (final Person p in Demo.people) {
        final String? region = homeRegion[p.home];
        if (region == null) continue;
        final List<Activity> outings = Demo.activitiesOf(p.id);
        expect(
          outings.where((Activity a) => _regionOf(a) == region).length /
              outings.length,
          greaterThanOrEqualTo(0.6),
          reason: p.id,
        );
      }
    });
  });

  group('lookups', () {
    test('people, never throwing', () {
      expect(Demo.meId, 'tara');
      expect(Demo.me.id, 'tara');
      expect(Demo.people, hasLength(17));
      expect(Demo.people.any((Person p) => p.id == Demo.meId), isFalse);
      final Person ghost = Demo.person('no-such-person');
      expect(ghost.id, 'no-such-person');
      expect(ghost.name, isNotEmpty);
      expect(ghost.initials, isNotEmpty);
      expect(Demo.isMe('tara'), isTrue);
      expect(Demo.followsYou('sana'), isTrue);
      expect(Demo.followsYou('pema'), isFalse);
    });

    test('following, followers and suggestions follow the state', () {
      final AppState state = Demo.seedState();
      expect(
        Demo.following(state).map((Person p) => p.id),
        kInitialFollowingIds,
      );
      expect(Demo.followers.map((Person p) => p.id), kFollowerIds);
      expect(Demo.followers, hasLength(12));
      expect(
        Demo.followers.where((Person p) => !state.isFollowing(p.id)),
        isNotEmpty,
      );
      expect(Demo.suggestedPeople(state).map((Person p) => p.id), <String>[
        'sana',
        'omkar',
        'vikram',
        'pema',
      ]);
      state.toggleFollow('sana');
      expect(Demo.following(state).map((Person p) => p.id), contains('sana'));
      expect(Demo.suggestedPeople(state).map((Person p) => p.id), <String>[
        'omkar',
        'vikram',
        'pema',
      ]);
      state.toggleFollow('kabir');
      expect(
        Demo.suggestedPeople(state).map((Person p) => p.id),
        contains('kabir'),
      );
    });

    test('regions and routes', () {
      expect(Demo.regions, hasLength(7));
      expect(Demo.region('ladakh')!.name, 'Ladakh');
      expect(Demo.region('atlantis'), isNull);
      expect(Demo.tours, hasLength(35));
      expect(Demo.tour('kalsubai')!.name, 'Kalsubai Peak');
      expect(Demo.tour('no-such-route'), isNull);
      expect(Demo.toursIn('sahyadri'), hasLength(16));
      expect(Demo.toursIn('nowhere'), isEmpty);
      expect(Demo.toursFor(Sport.mtb).map((Tour t) => t.id), <String>[
        'rajmachi-trail-ride',
        'panshet-trail-ride',
      ]);
      expect(
        Demo.toursFor(
          Sport.run,
        ).every((Tour t) => t.sport == Sport.run && t.regionId == 'sahyadri'),
        isTrue,
      );
      expect(
        Demo.collection(Demo.collections.first.id),
        same(Demo.collections.first),
      );
      expect(Demo.collection('nope'), isNull);
    });

    test('near you: the home routes, Pune’s own hills first', () {
      expect(Demo.nearYou.toSet(), Demo.toursIn('sahyadri').toSet());
      expect(Demo.nearYou.first.id, 'vetal-tekdi-run');
      expect(
        Demo.nearYou.reversed.take(2).map((Tour t) => t.id).toSet(),
        <String>{'kalsubai', 'harishchandragad'},
      );
    });

    test('in season in December and in July, best rated first', () {
      for (final int month in <int>[12, 7]) {
        final List<Tour> season = Demo.inSeason(month);
        expect(season, isNotEmpty);
        expect(season.every((Tour t) => t.bestMonths.contains(month)), isTrue);
        expect(
          season.length,
          Demo.tours.where((Tour t) => t.bestMonths.contains(month)).length,
        );
        for (int i = 1; i < season.length; i++) {
          expect(season[i].rating, lessThanOrEqualTo(season[i - 1].rating));
        }
      }
      expect(
        Demo.inSeason(),
        same(Demo.inSeason(12)),
        reason: 'the month of now, cached',
      );
      expect(
        Demo.inSeason(7).where((Tour t) => t.regionId == 'sahyadri'),
        isNotEmpty,
      );
      expect(Demo.inSeason(12).map((Tour t) => t.id), contains('kedarkantha'));
    });

    test('highlights, most saved first', () {
      final List<TourHighlight> all = Demo.highlights;
      expect(
        all.length,
        Demo.tours.fold<int>(0, (int n, Tour t) => n + t.highlights.length),
      );
      for (int i = 1; i < all.length; i++) {
        expect(
          all[i].highlight.saves,
          lessThanOrEqualTo(all[i - 1].highlight.saves),
        );
      }
      for (final TourHighlight h in all) {
        expect(h.tour.highlights, contains(h.highlight));
        expect(Demo.highlight(h.highlight.id), h);
      }
      final AppState state = Demo.seedState();
      expect(Demo.savedHighlights(state), hasLength(2));
      final TourHighlight extra = all.firstWhere(
        (TourHighlight h) => !state.isHighlightSaved(h.highlight.id),
      );
      state.toggleHighlightSaved(extra.highlight.id);
      expect(Demo.savedHighlights(state), hasLength(3));
      expect(
        Demo.savedHighlights(state).first,
        extra,
        reason: 'the newest save first',
      );
    });

    test('outings by id, by person and by route', () {
      final AppState state = Demo.seedState();
      expect(Demo.activity('a-tara-001')!.tourId, 'sinhagad-climb');
      expect(Demo.activity('a-nope-001'), isNull);
      final Activity rec = Activity(
        id: state.nextRecordedId(),
        personId: Demo.meId,
        tourId: 'sinhagad-trail',
        start: Demo.now,
      );
      state.addRecorded(rec);
      expect(Demo.activity(rec.id), isNull);
      expect(Demo.activity(rec.id, state), same(rec));
      expect(Demo.activitiesOf(Demo.meId, state).first, same(rec));
      expect(Demo.activitiesOf(Demo.meId, state), hasLength(mine.length + 1));
      expect(Demo.activitiesOf(Demo.meId), same(mine));
      expect(
        Demo.activitiesOf('kabir', state),
        same(Demo.activitiesOf('kabir')),
      );
      final List<Activity> here = Demo.activitiesOn('sinhagad-trail', state);
      expect(here.first, same(rec));
      expect(here.every((Activity a) => a.tourId == 'sinhagad-trail'), isTrue);
      expect(
        here.length,
        kActivities.where((Activity a) => a.tourId == 'sinhagad-trail').length +
            1,
      );
      for (int i = 1; i < here.length; i++) {
        expect(here[i].start.isAfter(here[i - 1].start), isFalse);
      }
      expect(Demo.activitiesOn('no-such-route'), isEmpty);
      expect(Demo.tourOf(rec)!.id, 'sinhagad-trail');
    });

    test('titles fall back to the route name', () {
      expect(Demo.titleOf(Demo.activity('a-tara-039')!), 'Khardung La');
      expect(
        Demo.titleOf(Demo.activity('a-tara-002')!),
        Demo.tour('vetal-tekdi-run')!.name,
      );
      final Activity blank = Activity(
        id: 'x',
        personId: 'tara',
        tourId: 'torna',
        start: Demo.now,
        title: '  ',
      );
      expect(Demo.titleOf(blank), 'Torna Fort');
      final Activity lost = Activity(
        id: 'y',
        personId: 'tara',
        tourId: 'gone',
        start: Demo.now,
      );
      expect(Demo.titleOf(lost), isNotEmpty);
    });
  });

  group('what an outing amounted to', () {
    test('statsOf scales with the fraction covered and the effort', () {
      final Tour kalsubai = Demo.tour('kalsubai')!;
      final RouteStats route = RouteGeometry.of(kalsubai.route).stats;
      Activity on({double fraction = 1, double effort = 1}) => Activity(
        id: 'probe',
        personId: Demo.meId,
        tourId: 'kalsubai',
        start: DateTime(2026, 11, 1, 7),
        fraction: fraction,
        effort: effort,
      );
      final ActivityStats full = Demo.statsOf(on());
      expect(full.distanceKm, closeTo(route.distanceKm, 1e-9));
      expect(full.distanceKm, closeTo(11, 0.06));
      expect(full.ascentM, closeTo(route.ascentM, 1e-9));
      expect(full.maxAltM, closeTo(1646, 1.5));
      expect(full.movingMinutes, route.minutesFor(Sport.hike));

      final ActivityStats half = Demo.statsOf(on(fraction: 0.5));
      expect(half.distanceKm, closeTo(full.distanceKm / 2, 1e-9));
      expect(
        half.maxAltM,
        closeTo(full.maxAltM, 1e-9),
        reason:
            'the way out of an out-and-back already reaches its highest point',
      );
      expect(half.ascentM, lessThanOrEqualTo(full.ascentM));
      expect(half.movingMinutes, lessThan(full.movingMinutes));

      final ActivityStats tenth = Demo.statsOf(on(fraction: 0.1));
      expect(tenth.distanceKm, closeTo(full.distanceKm / 10, 1e-9));
      expect(tenth.maxAltM, lessThan(full.maxAltM));

      final ActivityStats slow = Demo.statsOf(on(effort: 1.2));
      expect(slow.distanceKm, full.distanceKm);
      expect(slow.movingMinutes, (route.minutesFor(Sport.hike) * 1.2).round());
      final ActivityStats quick = Demo.statsOf(on(effort: 0.9));
      expect(quick.movingMinutes, (route.minutesFor(Sport.hike) * 0.9).round());

      final ActivityStats nothing = Demo.statsOf(
        Activity(id: 'z', personId: 'tara', tourId: 'gone', start: Demo.now),
      );
      expect(nothing.distanceKm, 0);
      expect(nothing.movingMinutes, 0);

      final Activity known = Demo.activity('a-tara-031')!;
      expect(
        identical(Demo.statsOf(known), Demo.statsOf(known)),
        isTrue,
        reason: 'cached',
      );
      expect(
        Demo.statsOf(known).distanceKm,
        closeTo(
          0.6 * RouteGeometry.of(Demo.tourOf(known)!.route).distanceKm,
          1e-9,
        ),
      );
    });
  });

  group('the feed', () {
    test('posts newest first, with suggestions after the third, seventh and twelfth', () {
      final AppState state = Demo.seedState();
      final List<FeedEntry> feed = Demo.feed(state);
      expect(feed[3], isA<CollectionEntry>());
      expect(feed[8], isA<TourEntry>());
      expect(feed[14], isA<CollectionEntry>());
      final List<FeedEntry> others = feed
          .where((FeedEntry e) => e is! ActivityEntry)
          .toList();
      expect(others, hasLength(3));
      expect(
        (feed[3] as CollectionEntry).collection.id,
        isNot((feed[14] as CollectionEntry).collection.id),
      );
      final TourEntry pick = feed[8] as TourEntry;
      expect(Demo.tour(pick.tour.id), same(pick.tour));
      expect(pick.reason, isNotEmpty);
      expect(RegExp(r'\d').hasMatch(pick.reason), isFalse);

      final List<Activity> posts = <Activity>[
        for (final FeedEntry e in feed)
          if (e is ActivityEntry) e.activity,
      ];
      for (int i = 1; i < posts.length; i++) {
        expect(posts[i].start.isAfter(posts[i - 1].start), isFalse);
      }
      expect(
        posts.every(
          (Activity a) =>
              a.personId == Demo.meId || state.isFollowing(a.personId),
        ),
        isTrue,
      );
      expect(
        posts.length,
        kActivities
            .where(
              (Activity a) =>
                  a.personId == Demo.meId || state.isFollowing(a.personId),
            )
            .length,
      );
      expect(
        posts.first.start.isAfter(Demo.now.subtract(const Duration(hours: 5))),
        isTrue,
      );
    });

    test('reacts to follows', () {
      final AppState state = Demo.seedState();
      bool hasPostsBy(String id) => Demo.feed(
        state,
      ).any((FeedEntry e) => e is ActivityEntry && e.activity.personId == id);
      expect(hasPostsBy('kabir'), isTrue);
      expect(hasPostsBy('vikram'), isFalse);
      state
        ..toggleFollow('kabir')
        ..toggleFollow('vikram');
      expect(hasPostsBy('kabir'), isFalse);
      expect(hasPostsBy('vikram'), isTrue);
    });

    test('puts an outing recorded this session on top', () {
      final AppState state = Demo.seedState();
      final Activity rec = Activity(
        id: state.nextRecordedId(),
        personId: Demo.meId,
        tourId: 'taljai-run',
        start: Demo.now,
      );
      state.addRecorded(rec);
      final FeedEntry first = Demo.feed(state).first;
      expect(first, isA<ActivityEntry>());
      expect((first as ActivityEntry).activity, same(rec));
      expect(Demo.feed(state)[3], isA<CollectionEntry>());
    });
  });

  group('comments and cheers', () {
    test('comments: the hardcoded ones, then the user’s own', () {
      final AppState state = Demo.seedState();
      final List<Comment> before = Demo.comments('a-tara-058', state);
      expect(before, hasLength(kComments['a-tara-058']!.length));
      state.addComment(
        'a-tara-058',
        Demo.meId,
        'See you on the lake road.',
        Demo.now,
      );
      final List<Comment> after = Demo.comments('a-tara-058', state);
      expect(after, hasLength(before.length + 1));
      expect(after.take(before.length), orderedEquals(before));
      expect(after.last.text, 'See you on the lake road.');
      expect(after.last.personId, Demo.meId);
      expect(Demo.comments('a-tara-002', state), isEmpty);
      state.addComment('a-tara-002', Demo.meId, 'Cold one.', Demo.now);
      expect(Demo.comments('a-tara-002', state), hasLength(1));
      expect(
        Demo.comments('a-tara-058', Demo.seedState()),
        hasLength(before.length),
      );
    });

    test('some recent outings have comments, some none', () {
      final List<Activity> recent = kActivities
          .where(
            (Activity a) =>
                a.start.isAfter(Demo.now.subtract(const Duration(days: 10))),
          )
          .toList();
      final int withComments = recent
          .where((Activity a) => kComments.containsKey(a.id))
          .length;
      expect(withComments, greaterThanOrEqualTo(8));
      expect(recent.length - withComments, greaterThanOrEqualTo(3));
    });

    test('cheers react to the user’s own', () {
      final AppState state = Demo.seedState();
      final Activity a = Demo.activity('a-kabir-005')!;
      expect(state.isLiked(a.id), isFalse);
      expect(Demo.kudos(a, state), a.kudos);
      state.toggleLike(a.id);
      expect(Demo.kudos(a, state), a.kudos + 1);
      state.toggleLike(a.id);
      expect(Demo.kudos(a, state), a.kudos);
      final Activity cheered = Demo.activity('a-arjun-003')!;
      expect(Demo.kudos(cheered, Demo.seedState()), cheered.kudos + 1);
    });

    test(
      'who cheered is stable, never the author, never more than the count',
      () {
        for (final Activity a in kActivities) {
          final List<Person> who = Demo.cheeredBy(a);
          expect(identical(who, Demo.cheeredBy(a)), isTrue);
          expect(who.length, lessThanOrEqualTo(math.min(a.kudos, 6)));
          expect(
            who.length,
            math.min(a.kudos, 6),
            reason: 'enough of the cast to show',
          );
          final List<String> ids = who.map((Person p) => p.id).toList();
          expect(ids.toSet(), hasLength(ids.length), reason: a.id);
          expect(ids, isNot(contains(a.personId)), reason: a.id);
          expect(ids, isNot(contains(Demo.meId)), reason: a.id);
        }
        final Activity copy = Activity(
          id: 'a-tara-039',
          personId: 'tara',
          tourId: 'khardung-la',
          start: DateTime(2026, 8, 15, 5),
          kudos: 45,
          companionIds: const <String>['tenzin', 'kabir'],
        );
        expect(
          Demo.cheeredBy(copy).map((Person p) => p.id),
          Demo.cheeredBy(Demo.activity('a-tara-039')!).map((Person p) => p.id),
          reason: 'the same outing gets the same faces',
        );
        for (final Notice n in kNotices.where(
          (Notice n) => n.kind == NoticeKind.kudos,
        )) {
          final Activity a = Demo.activity(
            n.route!.substring('/activity/'.length),
          )!;
          expect(
            Demo.cheeredBy(a).map((Person p) => p.id),
            contains(n.personId),
            reason: n.id,
          );
        }
      },
    );
  });

  group('search', () {
    test('an empty query finds nothing', () {
      expect(Demo.search('').isEmpty, isTrue);
      expect(Demo.search('   ').isEmpty, isTrue);
      expect(Demo.search('zzzz-nothing').isEmpty, isTrue);
    });

    test('routes by name, ignoring case', () {
      expect(Demo.search('kalsubai').tours.first.id, 'kalsubai');
      expect(Demo.search('KALSUBAI').tours.first.id, 'kalsubai');
      final List<String> sinhagad = Demo.search('sinhagad').tours
          .map((Tour t) => t.id)
          .toList();
      expect(sinhagad.take(2).toSet(), <String>{
        'sinhagad-trail',
        'sinhagad-climb',
      });
      expect(sinhagad, contains('katraj-sinhagad'));
    });

    test('routes by where they start and by region', () {
      expect(
        Demo.search('lonavala').tours.map((Tour t) => t.id),
        contains('rajmachi-trail-ride'),
      );
      expect(
        Demo.search('Pachmarhi').tours.map((Tour t) => t.id),
        containsAll(<String>['dhoopgarh', 'chauragarh', 'pachmarhi-loop']),
      );
      final SearchResults ladakh = Demo.search('ladakh');
      expect(ladakh.tours.map((Tour t) => t.id).toSet(), <String>{
        'khardung-la',
        'leh-heritage-walk',
      });
      expect(ladakh.regions.map((Region r) => r.id), <String>['ladakh']);
      final SearchResults goa = Demo.search('Goa');
      expect(goa.regions.map((Region r) => r.id), contains('konkan'));
      expect(
        goa.tours.map((Tour t) => t.id),
        containsAll(<String>['cabo-de-rama-ride', 'divar-island']),
      );
    });

    test('people by name and home town, never the user', () {
      expect(Demo.search('meenal').people.map((Person p) => p.id), <String>[
        'meenal',
      ]);
      expect(
        Demo.search('khan').people.map((Person p) => p.id),
        contains('zoya'),
      );
      final List<String> pune = Demo.search('pune').people
          .map((Person p) => p.id)
          .toList();
      expect(pune, containsAll(<String>['kabir', 'meenal', 'gauri']));
      expect(pune, isNot(contains('tara')));
    });

    test('highlights by name', () {
      final TourHighlight h = Demo.highlights.first;
      final SearchResults found = Demo.search(h.highlight.name.toUpperCase());
      expect(
        found.highlights.map((TourHighlight x) => x.highlight.id),
        contains(h.highlight.id),
      );
      expect(found.isNotEmpty, isTrue);
      expect(found.total, greaterThanOrEqualTo(1));
    });
  });

  group('the week', () {
    final List<Activity> thisWeek = mine
        .where(
          (Activity a) =>
              !a.start.isBefore(DateTime(2026, 12, 7)) &&
              a.start.isBefore(DateTime(2026, 12, 14)),
        )
        .toList();

    test('adds up Monday 7 to Sunday 13 December', () {
      final WeekSummary w = Demo.week(Demo.seedState());
      expect(w.start, DateTime(2026, 12, 7));
      expect(w.count, thisWeek.length);
      expect(w.count, 2);
      expect(
        w.km,
        closeTo(
          thisWeek.fold<double>(
            0,
            (double s, Activity a) => s + Demo.statsOf(a).distanceKm,
          ),
          1e-9,
        ),
      );
      expect(
        w.ascentM,
        closeTo(
          thisWeek.fold<double>(
            0,
            (double s, Activity a) => s + Demo.statsOf(a).ascentM,
          ),
          1e-9,
        ),
      );
      expect(
        w.minutes,
        thisWeek.fold<int>(
          0,
          (int s, Activity a) => s + Demo.statsOf(a).movingMinutes,
        ),
      );
      expect(w.dailyMinutes, hasLength(7));
      expect(w.dailyMinutes.fold<int>(0, (int s, int m) => s + m), w.minutes);
      expect(
        w.dailyMinutes[0],
        Demo.statsOf(Demo.activity('a-tara-057')!).movingMinutes,
      );
      expect(
        w.dailyMinutes[2],
        Demo.statsOf(Demo.activity('a-tara-058')!).movingMinutes,
      );
      expect(w.dailyMinutes[5], 0, reason: 'nothing yet on Saturday morning');
      expect(w.goalMinutes, 300);
      expect(w.progress, closeTo(w.minutes / 300, 1e-12));
      expect(
        w.progress,
        inExclusiveRange(0.15, 0.75),
        reason: 'part of the way there',
      );
      expect(w.minutesLeft, 300 - w.minutes);
      expect(w.goalReached, isFalse);
    });

    test('follows the weekly goal in the state', () {
      final AppState state = Demo.seedState();
      final int minutes = Demo.week(state).minutes;
      state.weeklyGoalMinutes = 600;
      expect(Demo.week(state).goalMinutes, 600);
      expect(Demo.week(state).progress, closeTo(minutes / 600, 1e-12));
      state.weeklyGoalMinutes = 60;
      expect(Demo.week(state).goalMinutes, 60);
      expect(Demo.week(state).progress, 1.0);
      expect(Demo.week(state).goalReached, isTrue);
      expect(Demo.week(state).minutesLeft, 0);
    });

    test('counts an outing recorded today', () {
      final AppState state = Demo.seedState();
      final Activity rec = Activity(
        id: state.nextRecordedId(),
        personId: Demo.meId,
        tourId: 'vetal-tekdi-run',
        start: Demo.now,
      );
      state.addRecorded(rec);
      final WeekSummary w = Demo.week(state);
      expect(w.count, thisWeek.length + 1);
      expect(w.dailyMinutes[5], Demo.statsOf(rec, state).movingMinutes);
    });
  });

  group('the starting state', () {
    test('holds what the demo starts with', () {
      final AppState s = Demo.seedState();
      final List<Activity> cheered = kActivities
          .where((Activity a) => s.isLiked(a.id))
          .toList();
      expect(cheered.length, inInclusiveRange(3, 6));
      expect(cheered.every((Activity a) => a.personId != Demo.meId), isTrue);
      expect(s.savedTourIds, hasLength(4));
      expect(Demo.savedTours(s), hasLength(4));
      expect(
        Demo.savedTours(s).first.id,
        'kedarkantha',
        reason: 'the newest save first',
      );
      expect(
        Demo.savedTours(s)
            .every((Tour t) => mine.every((Activity a) => a.tourId != t.id)),
        isTrue,
        reason: 'she saves routes she has not done yet',
      );
      expect(s.savedHighlightIds, hasLength(2));
      expect(
        s.savedHighlightIds.every((String id) => Demo.highlight(id) != null),
        isTrue,
      );
      expect(s.followingIds, kInitialFollowingIds.toSet());
      expect(s.followingIds, hasLength(13));
      expect(s.isDownloaded('sahyadri'), isTrue);
      expect(
        Demo.regions.where((Region r) => s.isDownloaded(r.id)),
        hasLength(1),
      );
      expect(s.unreadCount, 3);
      for (int i = 0; i < kNotices.length; i++) {
        expect(s.isUnread(kNotices[i].id), i < 3, reason: kNotices[i].id);
      }
      expect(s.recentSearches, hasLength(2));
      for (final String q in s.recentSearches) {
        expect(Demo.search(q).isNotEmpty, isTrue, reason: q);
      }
      expect(s.plannedTours, isEmpty);
      expect(s.recordedActivities, isEmpty);
    });

    test('two calls share no mutable state', () {
      final AppState a = Demo.seedState();
      final AppState b = Demo.seedState();
      expect(identical(a, b), isFalse);
      a
        ..toggleLike('a-kabir-005')
        ..toggleSaved('kalsubai')
        ..toggleHighlightSaved(Demo.highlights.last.highlight.id)
        ..toggleFollow('kabir')
        ..setDownloaded('ladakh', true)
        ..markAllRead()
        ..addRecentSearch('Torna')
        ..addComment('a-tara-058', Demo.meId, 'Mine', Demo.now)
        ..addRecorded(
          Activity(
            id: a.nextRecordedId(),
            personId: Demo.meId,
            tourId: 'torna',
            start: Demo.now,
          ),
        )
        ..weeklyGoalMinutes = 600;
      expect(b.isLiked('a-kabir-005'), isFalse);
      expect(b.isSaved('kalsubai'), isFalse);
      expect(b.savedHighlightIds, hasLength(2));
      expect(b.isFollowing('kabir'), isTrue);
      expect(b.isDownloaded('ladakh'), isFalse);
      expect(b.unreadCount, 3);
      expect(b.recentSearches, hasLength(2));
      expect(b.commentsOn('a-tara-058'), isEmpty);
      expect(b.recordedActivities, isEmpty);
      expect(b.weeklyGoalMinutes, 300);
      expect(Demo.seedState().unreadCount, 3);
    });
  });

  group('planned routes', () {
    test('tour() finds a route planned this session', () {
      final AppState state = Demo.seedState();
      final PlannedPath path = _farPath(Sport.hike);
      final Tour planned = Demo.plannedTour(
        id: state.nextPlannedId(),
        name: 'My ridge walk',
        sport: Sport.hike,
        path: path,
      );
      expect(Demo.tour(planned.id, state), isNull);
      state.addPlanned(planned);
      expect(Demo.tour(planned.id, state), same(planned));
      expect(Demo.tour(planned.id), isNull);
      state.toggleSaved(planned.id);
      expect(Demo.savedTours(state).first, same(planned));
      final Activity walked = Activity(
        id: state.nextRecordedId(),
        personId: Demo.meId,
        tourId: planned.id,
        start: Demo.now,
      );
      state.addRecorded(walked);
      expect(
        Demo.statsOf(walked, state).distanceKm,
        closeTo(path.geometry.distanceKm, 1e-6),
      );
      expect(Demo.titleOf(walked, state), 'My ridge walk');
    });

    for (final Sport sport in <Sport>[Sport.hike, Sport.ride]) {
      test('a planned ${sport.name} measures what the planner measured', () {
        final PlannedPath path = _farPath(sport);
        final Tour t = Demo.plannedTour(
          id: 'plan-test-${sport.name}',
          name: 'Test',
          sport: sport,
          path: path,
        );
        final RouteGeometry g = RouteGeometry.of(t.route);
        final RouteStats want = path.geometry.stats;
        expect(g.distanceKm, closeTo(path.geometry.distanceKm, 1e-9));
        expect(g.stats.distanceKm, closeTo(want.distanceKm, 1e-9));
        expect(g.stats.minAltM, closeTo(want.minAltM, 1.5));
        expect(g.stats.maxAltM, closeTo(want.maxAltM, 1.5));
        expect(
          g.stats.ascentM,
          closeTo(want.ascentM, 0.05 * want.ascentM + 10),
        );
        expect(
          g.stats.descentM,
          closeTo(want.descentM, 0.05 * want.descentM + 10),
        );
        expect(t.custom, isTrue);
        expect(t.regionId, 'sahyadri');
        expect(t.sport, sport);
        expect(t.highlights, isEmpty);
        expect(t.route.smooth, isFalse);
        expect(t.route.terrain, same(Demo.network.terrain));
        expect(t.route.kind, RouteKind.pointToPoint);
        expect(t.place, path.nodes.first.name);
        expect(
          t.difficulty,
          Difficulty.estimate(sport, g.stats.distanceKm, g.stats.ascentM),
        );
        expect(
          t.surfaces.values.fold<double>(0, (double s, double v) => s + v),
          closeTo(1, 1e-9),
        );
        expect(
          t.wayTypes.values.fold<double>(0, (double s, double v) => s + v),
          closeTo(1, 1e-9),
        );
        expect(
          t.surfaces.keys.toSet(),
          path.edges.map((TrailEdge e) => e.surface).toSet(),
        );
        for (final String text in <String>[t.summary, t.description]) {
          expect(text, isNotEmpty);
          expect(RegExp(r'\d').hasMatch(text), isFalse, reason: text);
          expect(undrawable(text), isEmpty, reason: text);
        }
        expect(t.summary.length, lessThanOrEqualTo(90));
        expect(
          t.scene.features,
          contains(sport.isBike ? ScenicFeature.cyclist : ScenicFeature.hiker),
        );
      });
    }

    test('a round trip ends where it began', () {
      final PlannedPath path = _farPath(Sport.hike, roundTrip: true);
      final Tour t = Demo.plannedTour(
        id: 'plan-round',
        name: 'Round',
        sport: Sport.hike,
        path: path,
      );
      final RouteGeometry g = RouteGeometry.of(t.route);
      expect(t.route.kind, anyOf(RouteKind.loop, RouteKind.outAndBack));
      expect(g.distanceKm, closeTo(path.geometry.distanceKm, 1e-9));
      expect(g.stats.ascentM, closeTo(g.stats.descentM, 1.5));
      expect(
        g.stats.ascentM,
        closeTo(
          path.geometry.stats.ascentM,
          0.05 * path.geometry.stats.ascentM + 10,
        ),
      );
      expect((g.points.first - g.points.last).distance, lessThan(1e-9));
    });
  });

  group('words', () {
    test(
      'every string uses characters the fonts can draw and the house words',
      () {
        final RegExp gesture = RegExp(
          r'\b(kudos|likes?|liked|liking)\b',
          caseSensitive: false,
        );
        _readableStrings().forEach((String label, String text) {
          expect(undrawable(text), isEmpty, reason: '$label: "$text"');
          expect(gesture.hasMatch(text), isFalse, reason: '$label: "$text"');
          expect(
            text.contains('!'),
            isFalse,
            reason: '$label: no exclamation marks',
          );
          expect(text, isNot(contains('  ')), reason: label);
        });
      },
    );

    test('no figures in captions, titles, comments or notices', () {
      final RegExp digit = RegExp(r'\d');
      _readableStrings().forEach((String label, String text) {
        if (label.startsWith('person')) return;
        final String plain = text.replaceAll('Safarnama 2026', 'Safarnama');
        expect(digit.hasMatch(plain), isFalse, reason: '$label: "$text"');
      });
    });

    test(
      'notices: every kind, the recap announced, names left to the list',
      () {
        expect(kNotices.length, inInclusiveRange(8, 14));
        expect(
          kNotices.map((Notice n) => n.kind).toSet(),
          NoticeKind.values.toSet(),
        );
        final Notice recap = kNotices.firstWhere(
          (Notice n) => n.kind == NoticeKind.recap,
        );
        expect(recap.text, contains('Safarnama 2026'));
        expect(recap.route, Routes.recap);
        expect(kNotices.first, same(recap), reason: 'the newest one');
        for (final Notice n in kNotices) {
          final String first = n.text.substring(0, 1);
          if (n.personId != null) {
            expect(
              first,
              first.toLowerCase(),
              reason: '${n.id} follows a name',
            );
          } else {
            expect(first, first.toUpperCase(), reason: n.id);
          }
          if (n.kind == NoticeKind.kudos) {
            expect(n.text, startsWith('cheered '), reason: n.id);
          }
        }
        expect(Demo.notices, same(kNotices));
      },
    );
  });
}
