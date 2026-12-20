import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/demo.dart';

/// A small hand-made world: routes, outings and the stats each outing is
/// said to have, so the recap maths can be checked to the last digit
/// without the geometry engine in the way.
class _World {
  final Map<String, Tour> tours = <String, Tour>{};
  final Map<String, ActivityStats> stats = <String, ActivityStats>{};
  final List<Activity> outings = <Activity>[];
  int _serial = 0;

  Tour route(
    String id,
    Sport sport, {
    String regionId = 'sahyadri',
    List<Highlight> highlights = const <Highlight>[],
  }) {
    return tours[id] = Tour(
      id: id,
      name: id,
      sport: sport,
      regionId: regionId,
      place: 'Somewhere',
      difficulty: Difficulty.easy,
      route: const RouteSpec(
        terrain: TerrainSpec(seed: 1),
        points: <Offset>[Offset(0.2, 0.2), Offset(0.8, 0.8)],
        kind: RouteKind.pointToPoint,
        distanceKm: 10,
        minAlt: 0,
        maxAlt: 100,
      ),
      scene: const ScenicSpec(seed: 1, biome: ScenicBiome.sahyadri),
      summary: 'A route',
      highlights: highlights,
    );
  }

  Activity add(
    String tourId,
    DateTime start, {
    double km = 10,
    double up = 100,
    double maxAlt = 500,
    int minutes = 60,
    List<String> companions = const <String>[],
    int kudos = 0,
    double fraction = 1,
    String personId = 'tara',
  }) {
    final Activity a = Activity(
      id: 'x-${(_serial++).toString().padLeft(3, '0')}',
      personId: personId,
      tourId: tourId,
      start: start,
      companionIds: companions,
      kudos: kudos,
      fraction: fraction,
    );
    stats[a.id] = ActivityStats(
      distanceKm: km,
      ascentM: up,
      descentM: up,
      maxAltM: maxAlt,
      movingMinutes: minutes,
    );
    outings.add(a);
    return a;
  }

  Recap recap([int year = 2026]) => Recap.from(
    year: year,
    activities: outings,
    statsOf: (Activity a) => stats[a.id]!,
    tourOf: (Activity a) => tours[a.tourId],
  );
}

Highlight _spot(String id, HighlightKind kind, double at) => Highlight(
  id: id,
  name: id,
  kind: kind,
  at: at,
  blurb: 'A place.',
  scene: const ScenicSpec(seed: 2, biome: ScenicBiome.sahyadri),
);

/// Week number counted from Monday 1 January 2024, worked out a different
/// way from the recap's own, to check its streaks against.
int _weekIndex(DateTime t) =>
    DateTime.utc(
      t.year,
      t.month,
      t.day,
    ).difference(DateTime.utc(2024, 1, 1)).inDays ~/
    7;

int _longestRun(Iterable<int> weeks) {
  final List<int> sorted = weeks.toSet().toList()..sort();
  int best = 0;
  int run = 0;
  int? previous;
  for (final int w in sorted) {
    run = previous != null && w == previous + 1 ? run + 1 : 1;
    if (run > best) best = run;
    previous = w;
  }
  return best;
}

void main() {
  group('a hand-made year', () {
    late _World w;
    late Recap r;

    setUp(() {
      w = _World()
        ..route(
          'peak',
          Sport.hike,
          highlights: <Highlight>[
            _spot('peak-temple', HighlightKind.temple, 0.2),
            _spot('peak-fort', HighlightKind.fort, 0.4),
            _spot('peak-top', HighlightKind.summit, 0.5),
          ],
        )
        ..route('loop', Sport.ride, regionId: 'konkan')
        ..route('tekdi', Sport.run)
        ..route(
          'ridge',
          Sport.mtb,
          regionId: 'satpura',
          highlights: <Highlight>[
            _spot('ridge-top', HighlightKind.summit, 0.7),
          ],
        );
      w
        ..add(
          'peak',
          DateTime(2026, 1, 3, 6, 10),
          km: 12,
          up: 900,
          maxAlt: 1600,
          minutes: 300,
          companions: <String>['meenal', 'gauri'],
          kudos: 10,
        )
        ..add(
          'loop',
          DateTime(2026, 1, 4, 7, 0),
          km: 60,
          up: 400,
          maxAlt: 200,
          minutes: 180,
          companions: <String>['kabir'],
          kudos: 5,
        )
        ..add(
          'tekdi',
          DateTime(2026, 1, 4, 17, 30),
          km: 7,
          up: 150,
          maxAlt: 800,
          minutes: 45,
          kudos: 2,
        )
        ..add(
          'peak',
          DateTime(2026, 3, 14, 5, 40),
          km: 6,
          up: 450,
          maxAlt: 1250,
          minutes: 150,
          companions: <String>['meenal'],
          kudos: 7,
          fraction: 0.45,
        )
        ..add(
          'ridge',
          DateTime(2026, 7, 11, 8, 0),
          km: 30,
          up: 1200,
          maxAlt: 1350,
          minutes: 200,
          companions: <String>['kabir', 'meenal'],
          kudos: 9,
        )
        ..add(
          'ridge',
          DateTime(2026, 7, 12, 8, 30),
          km: 18,
          up: 700,
          maxAlt: 1100,
          minutes: 140,
          companions: <String>['kabir', 'kabir', 'tara'],
          kudos: 4,
          fraction: 0.6,
        )
        ..add(
          'tekdi',
          DateTime(2026, 7, 20, 6, 29),
          km: 7,
          up: 150,
          maxAlt: 800,
          minutes: 44,
          kudos: 1,
        )
        // Not counted: another year, and a route nobody can find.
        ..add('peak', DateTime(2025, 12, 31, 6, 0), km: 99, minutes: 999)
        ..add('nowhere', DateTime(2026, 5, 1, 7, 0), km: 99, minutes: 999);
      r = w.recap();
    });

    test('every total is the sum over the counted outings', () {
      final List<Activity> counted = w.outings
          .where(
            (Activity a) => a.start.year == 2026 && w.tours[a.tourId] != null,
          )
          .toList();
      expect(r.count, counted.length);
      expect(r.count, 7);
      double km = 0;
      double up = 0;
      int minutes = 0;
      int kudos = 0;
      for (final Activity a in counted) {
        km += w.stats[a.id]!.distanceKm;
        up += w.stats[a.id]!.ascentM;
        minutes += w.stats[a.id]!.movingMinutes;
        kudos += a.kudos;
      }
      expect(r.km, closeTo(km, 1e-9));
      expect(r.km, closeTo(140, 1e-9));
      expect(r.ascentM, closeTo(up, 1e-9));
      expect(r.minutes, minutes);
      expect(r.kudos, kudos);
      expect(r.activeDays, 6, reason: 'two outings on 4 January');
      expect(r.everests, closeTo(up / 8849, 1e-12));
      expect(r.marathons, closeTo(km / 42.195, 1e-12));
      expect(r.activities, hasLength(7));
      expect(
        r.activities.map((Activity a) => a.start).toList(),
        orderedEquals(counted.map((Activity a) => a.start).toList()..sort()),
        reason: 'oldest first',
      );
    });

    test('months always number twelve and add up to the year', () {
      expect(r.months, hasLength(12));
      expect(
        r.months.map((MonthTotal m) => m.month),
        orderedEquals(<int>[for (int m = 1; m <= 12; m++) m]),
      );
      expect(
        r.months.fold<int>(0, (int s, MonthTotal m) => s + m.count),
        r.count,
      );
      expect(
        r.months.fold<double>(0, (double s, MonthTotal m) => s + m.km),
        closeTo(r.km, 1e-9),
      );
      expect(
        r.months.fold<double>(0, (double s, MonthTotal m) => s + m.ascentM),
        closeTo(r.ascentM, 1e-9),
      );
      expect(
        r.months.fold<int>(0, (int s, MonthTotal m) => s + m.minutes),
        r.minutes,
      );
      expect(r.months[0].count, 3);
      expect(r.months[2].count, 1);
      expect(r.months[6].count, 3);
      expect(
        r.months[4].count,
        0,
        reason: 'the outing on an unknown route is left out',
      );
    });

    test('sports add up to the year and only those that occur appear', () {
      expect(r.bySport.keys.toSet(), <Sport>{
        Sport.hike,
        Sport.ride,
        Sport.run,
        Sport.mtb,
      });
      expect(r.bySport[Sport.hike]!.count, 2);
      expect(r.bySport[Sport.ride]!.count, 1);
      expect(r.bySport[Sport.run]!.count, 2);
      expect(r.bySport[Sport.mtb]!.count, 2);
      expect(r.bySport[Sport.mtb]!.km, closeTo(48, 1e-9));
      expect(
        r.bySport.values.fold<int>(0, (int s, SportTotal t) => s + t.count),
        r.count,
      );
      expect(
        r.bySport.values.fold<double>(0, (double s, SportTotal t) => s + t.km),
        closeTo(r.km, 1e-9),
      );
      expect(
        r.bySport.values.fold<double>(
          0,
          (double s, SportTotal t) => s + t.ascentM,
        ),
        closeTo(r.ascentM, 1e-9),
      );
      expect(
        r.bySport.values.fold<int>(0, (int s, SportTotal t) => s + t.minutes),
        r.minutes,
      );

      final _World one = _World()..route('tekdi', Sport.run);
      one.add('tekdi', DateTime(2026, 2, 2, 6, 0));
      expect(one.recap().bySport.keys, <Sport>[Sport.run]);
    });

    test('busiest month counts outings, and kilometres settle a tie', () {
      // January and July both have three outings; January has more km.
      expect(r.busiestMonth, 1);
      w.add('tekdi', DateTime(2026, 7, 25, 7, 0), km: 5);
      expect(w.recap().busiestMonth, 7);

      final _World tie = _World()..route('tekdi', Sport.run);
      tie
        ..add('tekdi', DateTime(2026, 4, 4, 7, 0), km: 5)
        ..add('tekdi', DateTime(2026, 9, 5, 7, 0), km: 8);
      expect(tie.recap().busiestMonth, 9);
    });

    test('records: longest, biggest climb, highest, earliest', () {
      expect(r.longest!.tourId, 'loop');
      expect(r.biggestClimb!.start, DateTime(2026, 7, 11, 8, 0));
      expect(r.highest!.start, DateTime(2026, 1, 3, 6, 10));
      expect(r.highestAltM, 1600);
      expect(r.earliestStart!.start, DateTime(2026, 3, 14, 5, 40));
      expect(r.dawnStarts, 3, reason: '6:10, 5:40 and 6:29 are before 6:30');
    });

    test('a shared record goes to the earlier outing', () {
      final _World t = _World()..route('tekdi', Sport.run);
      final Activity first = t.add('tekdi', DateTime(2026, 5, 2, 7, 0), km: 9);
      t.add('tekdi', DateTime(2026, 5, 9, 7, 0), km: 9);
      t.outings.setAll(0, t.outings.reversed.toList());
      expect(t.recap().longest, same(first));
    });

    test('regions and buddies are ranked, most first', () {
      expect(r.regions.map((RegionVisit v) => v.regionId).toList(), <String>[
        'sahyadri',
        'satpura',
        'konkan',
      ]);
      expect(r.regions.first.count, 4);
      expect(r.regions[1].km, closeTo(48, 1e-9));
      // Kabir three times (listed twice on one outing, counted once),
      // Meenal three, Gauri once; the author is never her own buddy.
      expect(r.buddies.map((BuddyCount b) => b.personId).toList(), <String>[
        'kabir',
        'meenal',
        'gauri',
      ]);
      expect(r.buddies.map((BuddyCount b) => b.count).toList(), <int>[3, 3, 1]);
    });

    test('highlights count once each, when the outing got that far', () {
      // The half-way outing on the peak reaches the temple and the fort;
      // the full one also the summit. The ridge summit at 0.7 is reached by
      // the full ride but not by the one cut short at 0.6.
      expect(r.highlights, 4);
      expect(r.summits, 2);
      expect(r.highlightIds.toSet(), <String>{
        'peak-temple',
        'peak-fort',
        'peak-top',
        'ridge-top',
      });
    });

    test('minutes by day add up to the total, keyed by date alone', () {
      expect(
        r.minutesByDay.values.fold<int>(0, (int s, int m) => s + m),
        r.minutes,
      );
      expect(r.minutesByDay.length, r.activeDays);
      expect(r.minutesByDay[DateTime(2026, 1, 4)], 225);
      for (final DateTime d in r.minutesByDay.keys) {
        expect(d, DateTime(d.year, d.month, d.day));
      }
    });
  });

  group('week streaks', () {
    int streak(List<DateTime> days) => Recap.longestWeekStreakOf(days);

    test('empty and single weeks', () {
      expect(streak(<DateTime>[]), 0);
      expect(streak(<DateTime>[DateTime(2026, 3, 4)]), 1);
      // Saturday and Sunday are the same week.
      expect(
        streak(<DateTime>[DateTime(2026, 12, 12), DateTime(2026, 12, 13)]),
        1,
      );
      // Monday to Sunday: Monday 7 and Sunday 13 December are one week.
      expect(
        streak(<DateTime>[
          DateTime(2026, 12, 7, 5),
          DateTime(2026, 12, 13, 22),
        ]),
        1,
      );
    });

    test('a Sunday and the next Monday are two weeks in a row', () {
      expect(
        streak(<DateTime>[
          DateTime(2026, 12, 13, 18),
          DateTime(2026, 12, 14, 6),
        ]),
        2,
      );
    });

    test('a gap breaks the run', () {
      expect(
        streak(<DateTime>[
          DateTime(2026, 2, 2),
          DateTime(2026, 2, 10),
          DateTime(2026, 2, 26),
          DateTime(2026, 3, 3),
          DateTime(2026, 3, 11),
        ]),
        3,
      );
    });

    test('weeks run across the turn of the year', () {
      // Monday 28 December 2026 to Sunday 3 January 2027 is one week.
      expect(
        streak(<DateTime>[
          DateTime(2026, 12, 21, 7),
          DateTime(2026, 12, 31, 7),
          DateTime(2027, 1, 3, 7),
          DateTime(2027, 1, 5, 7),
        ]),
        3,
      );
      // 2025 ended on a Wednesday: 29 December 2025 to 4 January 2026.
      expect(
        streak(<DateTime>[
          DateTime(2025, 12, 29),
          DateTime(2026, 1, 4),
          DateTime(2026, 1, 5),
        ]),
        2,
      );
    });

    test('order and repeats do not matter', () {
      expect(
        streak(<DateTime>[
          DateTime(2026, 6, 20),
          DateTime(2026, 6, 6),
          DateTime(2026, 6, 13),
          DateTime(2026, 6, 13, 18),
        ]),
        3,
      );
    });
  });

  group('the year an explorer has', () {
    // Each world leans hard one way and stays plain in every other: one
    // sport, no early starts, half the outings at weekends, short and flat,
    // outside the monsoon.
    _World plain(
      Sport sport, {
      required void Function(_World w, String id) fill,
    }) {
      final _World w = _World()..route('r', sport);
      fill(w, 'r');
      return w;
    }

    void expectType(_World w, ExplorerType type) {
      final Recap r = w.recap();
      expect(r.type, type, reason: _scores(r));
      expect(r.traits.first.score, greaterThan(0.6), reason: _scores(r));
      expect(
        r.traits[1].score,
        lessThan(r.traits.first.score - 0.3),
        reason: _scores(r),
      );
    }

    // Mondays and Saturdays alternate, so half the outings fall at weekends.
    DateTime day(int i, int month, int hour) =>
        DateTime(2026, month, 2 + (i ~/ 2) * 7 + (i.isEven ? 0 : 5), hour);

    test('monsoon chaser', () {
      expectType(
        plain(
          Sport.hike,
          fill: (_World w, String id) {
            for (int i = 0; i < 8; i++) {
              w.add(id, DateTime(2026, 6 + i % 4, 1 + i, 8), km: 8, up: 200);
            }
          },
        ),
        ExplorerType.monsoonChaser,
      );
    });

    test('summit seeker', () {
      final _World w = _World()
        ..route(
          'peak',
          Sport.hike,
          highlights: <Highlight>[_spot('peak-top', HighlightKind.summit, 0.5)],
        );
      for (int i = 0; i < 8; i++) {
        w.add('peak', day(i, 2, 8), km: 8, up: 1100, maxAlt: 2000);
      }
      expectType(w, ExplorerType.summitSeeker);
    });

    test('dawn patroller', () {
      expectType(
        plain(
          Sport.run,
          fill: (_World w, String id) {
            for (int i = 0; i < 8; i++) {
              w.add(id, day(i, 3, 5), km: 8, up: 50);
            }
          },
        ),
        ExplorerType.dawnPatroller,
      );
    });

    test('long hauler', () {
      expectType(
        plain(
          Sport.ride,
          fill: (_World w, String id) {
            for (int i = 0; i < 8; i++) {
              w.add(id, day(i, 11, 8), km: 110, up: 600);
            }
          },
        ),
        ExplorerType.longHauler,
      );
    });

    test('weekend wanderer', () {
      expectType(
        plain(
          Sport.hike,
          fill: (_World w, String id) {
            for (int i = 0; i < 8; i++) {
              // The Saturdays and Sundays of January.
              w.add(
                id,
                DateTime(2026, 1, 3 + (i ~/ 2) * 7 + i % 2, 8),
                km: 8,
                up: 200,
              );
            }
          },
        ),
        ExplorerType.weekendWanderer,
      );
    });

    test('all-rounder', () {
      final _World w = _World()
        ..route('h', Sport.hike)
        ..route('r', Sport.run)
        ..route('b', Sport.ride)
        ..route('m', Sport.mtb);
      const List<String> ids = <String>['h', 'r', 'b', 'm'];
      for (int i = 0; i < 8; i++) {
        w.add(ids[i % 4], day(i, 3, 8), km: 10, up: 150);
      }
      expectType(w, ExplorerType.allRounder);
    });

    test('an ordinary year leans nowhere hard', () {
      // Twenty outings spread over the months, most at weekends, a few
      // early starts, hikes and rides, some summits, nothing very long.
      final _World w = _World()
        ..route(
          'peak',
          Sport.hike,
          highlights: <Highlight>[_spot('peak-top', HighlightKind.summit, 0.5)],
        )
        ..route('hill', Sport.hike)
        ..route('road', Sport.ride);
      DateTime nth(int month, int weekday, int n) {
        DateTime d = DateTime(2026, month, 1);
        while (d.weekday != weekday) {
          d = DateTime(d.year, d.month, d.day + 1);
        }
        return DateTime(d.year, d.month, d.day + 7 * n);
      }

      for (int i = 0; i < 20; i++) {
        final int month = 1 + i * 12 ~/ 20;
        final DateTime day = nth(
          month,
          i % 10 < 7 ? DateTime.saturday : DateTime.wednesday,
          i.isOdd ? 1 : 0,
        );
        final DateTime start = DateTime(
          day.year,
          day.month,
          day.day,
          i % 4 == 0 ? 6 : 8,
        );
        if (i % 5 < 3) {
          w.add(i.isEven ? 'peak' : 'hill', start, km: 10, up: 500);
        } else {
          w.add('road', start, km: 40, up: 400);
        }
      }
      final Recap r = w.recap();
      expect(r.count, 20);
      expect(r.traits.first.score, lessThan(0.6), reason: _scores(r));
      expect(
        r.traits.where((TraitScore t) => t.score >= 0.4),
        hasLength(lessThanOrEqualTo(1)),
        reason: _scores(r),
      );
    });

    test('scores stay between 0 and 1, every type once, highest first', () {
      for (final Recap r in <Recap>[
        _World().recap(),
        Demo.recap(Demo.seedState()),
      ]) {
        expect(
          r.traits.map((TraitScore t) => t.type).toSet(),
          ExplorerType.values.toSet(),
        );
        expect(r.traits, hasLength(ExplorerType.values.length));
        for (int i = 0; i < r.traits.length; i++) {
          expect(r.traits[i].score, inInclusiveRange(0.0, 1.0));
          if (i > 0) {
            expect(r.traits[i].score, lessThanOrEqualTo(r.traits[i - 1].score));
          }
        }
      }
    });

    test(
      'every type has a title, a tagline and a two-sentence description',
      () {
        for (final ExplorerType t in ExplorerType.values) {
          expect(t.title, startsWith('The '));
          expect(t.tagline, isNotEmpty);
          expect(
            RegExp(r'[.?](\s|$)').allMatches(t.description).length,
            2,
            reason: t.name,
          );
          expect(
            RegExp(
              r'\byou(r)?\b',
              caseSensitive: false,
            ).hasMatch(t.description),
            isTrue,
          );
        }
      },
    );
  });

  test('an empty year does not crash', () {
    final Recap r = Recap.from(
      year: 2026,
      activities: const <Activity>[],
      statsOf: (Activity a) => throw StateError('no outings to measure'),
      tourOf: (Activity a) => null,
    );
    expect(r.isEmpty, isTrue);
    expect(r.count, 0);
    expect(r.km, 0);
    expect(r.ascentM, 0);
    expect(r.minutes, 0);
    expect(r.activeDays, 0);
    expect(r.bySport, isEmpty);
    expect(r.months, hasLength(12));
    expect(r.months.every((MonthTotal m) => m.count == 0 && m.km == 0), isTrue);
    expect(r.busiestMonth, inInclusiveRange(1, 12));
    expect(r.longest, isNull);
    expect(r.biggestClimb, isNull);
    expect(r.highest, isNull);
    expect(r.highestAltM, 0);
    expect(r.earliestStart, isNull);
    expect(r.dawnStarts, 0);
    expect(r.longestWeekStreak, 0);
    expect(r.regions, isEmpty);
    expect(r.buddies, isEmpty);
    expect(r.kudos, 0);
    expect(r.highlights, 0);
    expect(r.summits, 0);
    expect(r.everests, 0);
    expect(r.marathons, 0);
    expect(r.minutesByDay, isEmpty);
    expect(r.type, ExplorerType.allRounder);
    expect(r.traits.every((TraitScore t) => t.score == 0), isTrue);
    expect(Demo.recapOf('nobody', Demo.seedState()).isEmpty, isTrue);
    expect(Demo.recap(Demo.seedState(), year: 2019).isEmpty, isTrue);
  });

  group('Tara’s Safarnama 2026', () {
    final AppState state = Demo.seedState();
    final Recap r = Demo.recap(state);
    final List<Activity> mine = Demo.activitiesOf(Demo.meId)
        .where((Activity a) => a.start.year == 2026)
        .toList();

    test('is cached and the same for every state without recorded outings', () {
      expect(identical(Demo.recap(state), r), isTrue);
      expect(identical(Demo.recap(Demo.seedState()), r), isTrue);
      expect(identical(Demo.recapOf(Demo.meId, state), r), isTrue);
    });

    test('every total equals the sum over her outings', () {
      expect(r.count, mine.length);
      double km = 0;
      double up = 0;
      int minutes = 0;
      int kudos = 0;
      int dawn = 0;
      final Set<DateTime> days = <DateTime>{};
      for (final Activity a in mine) {
        final ActivityStats s = Demo.statsOf(a);
        km += s.distanceKm;
        up += s.ascentM;
        minutes += s.movingMinutes;
        kudos += a.kudos;
        if (a.start.hour * 60 + a.start.minute < 6 * 60 + 30) dawn++;
        days.add(DateTime(a.start.year, a.start.month, a.start.day));
      }
      expect(r.km, closeTo(km, 1e-6));
      expect(r.ascentM, closeTo(up, 1e-6));
      expect(r.minutes, minutes);
      expect(r.kudos, kudos);
      expect(r.dawnStarts, dawn);
      expect(r.activeDays, days.length);
      expect(r.everests, closeTo(up / 8849, 1e-9));
      expect(r.marathons, closeTo(km / 42.195, 1e-9));

      for (int m = 1; m <= 12; m++) {
        final List<Activity> inMonth = mine
            .where((Activity a) => a.start.month == m)
            .toList();
        final MonthTotal t = r.months[m - 1];
        expect(t.count, inMonth.length);
        expect(
          t.km,
          closeTo(
            inMonth.fold<double>(
              0,
              (double s, Activity a) => s + Demo.statsOf(a).distanceKm,
            ),
            1e-6,
          ),
        );
        expect(
          t.minutes,
          inMonth.fold<int>(
            0,
            (int s, Activity a) => s + Demo.statsOf(a).movingMinutes,
          ),
        );
      }
      expect(
        r.months.fold<int>(0, (int s, MonthTotal m) => s + m.count),
        r.count,
      );
      expect(
        r.months.fold<double>(0, (double s, MonthTotal m) => s + m.ascentM),
        closeTo(r.ascentM, 1e-6),
      );

      for (final Sport sport in Sport.values) {
        final List<Activity> ofSport = mine
            .where((Activity a) => Demo.tourOf(a)!.sport == sport)
            .toList();
        expect(r.bySport[sport]?.count ?? 0, ofSport.length);
        expect(
          r.bySport[sport]?.km ?? 0,
          closeTo(
            ofSport.fold<double>(
              0,
              (double s, Activity a) => s + Demo.statsOf(a).distanceKm,
            ),
            1e-6,
          ),
        );
      }
      expect(
        r.bySport.values.fold<double>(0, (double s, SportTotal t) => s + t.km),
        closeTo(r.km, 1e-6),
      );
      expect(
        r.bySport.values.fold<int>(0, (int s, SportTotal t) => s + t.minutes),
        r.minutes,
      );

      expect(
        r.minutesByDay.values.fold<int>(0, (int s, int v) => s + v),
        r.minutes,
      );
      expect(
        r.longestWeekStreak,
        _longestRun(mine.map((Activity a) => _weekIndex(a.start))),
      );
    });

    test('records come from the right outings', () {
      // Oldest first, so a shared record stays with the earlier outing.
      Activity most(double Function(ActivityStats s) of) =>
          mine.reversed.reduce(
            (Activity a, Activity b) =>
                of(Demo.statsOf(b)) > of(Demo.statsOf(a)) ? b : a,
          );
      expect(r.longest, same(most((ActivityStats s) => s.distanceKm)));
      expect(r.biggestClimb, same(most((ActivityStats s) => s.ascentM)));
      expect(r.highest!.tourId, 'khardung-la');
      expect(r.highestAltM, closeTo(5359, 1.5));
      expect(r.earliestStart!.id, 'a-tara-021');
      expect(r.busiestMonth, 7);
    });

    test('regions and buddies', () {
      final Map<String, int> perRegion = <String, int>{};
      for (final Activity a in mine) {
        final String region = Demo.tourOf(a)!.regionId;
        perRegion[region] = (perRegion[region] ?? 0) + 1;
      }
      expect(<String, int>{
        for (final RegionVisit v in r.regions) v.regionId: v.count,
      }, perRegion);
      expect(r.regions.first.regionId, 'sahyadri');
      expect(
        r.regions.map((RegionVisit v) => v.regionId).toSet(),
        hasLength(7),
      );

      final Map<String, int> together = <String, int>{};
      for (final Activity a in mine) {
        for (final String id in a.companionIds.toSet()) {
          together[id] = (together[id] ?? 0) + 1;
        }
      }
      expect(<String, int>{
        for (final BuddyCount b in r.buddies) b.personId: b.count,
      }, together);
      expect(
        r.buddies.take(3).map((BuddyCount b) => b.personId).toList(),
        <String>['kabir', 'meenal', 'gauri'],
      );
      expect(
        r.buddies[2].count,
        greaterThan(r.buddies[3].count + 2),
        reason: 'a clear top three',
      );
    });

    test('highlights passed are the distinct ones her outings reached', () {
      final Set<String> reached = <String>{};
      final Set<String> summits = <String>{};
      for (final Activity a in mine) {
        for (final Highlight h in Demo.tourOf(a)!.highlights) {
          if (h.at <= a.fraction + 1e-9) {
            reached.add(h.id);
            if (h.kind == HighlightKind.summit) summits.add(h.id);
          }
        }
      }
      expect(r.highlights, reached.length);
      expect(r.summits, summits.length);
      expect(r.highlights, greaterThan(20));
    });

    test('makes her a Monsoon Chaser, with a clear lead', () {
      expect(r.type, ExplorerType.monsoonChaser, reason: _scores(r));
      expect(
        r.traits[0].score - r.traits[1].score,
        greaterThanOrEqualTo(0.15),
        reason: _scores(r),
      );
      expect(
        r.traits.where((TraitScore t) => t.score >= 0.95),
        isEmpty,
        reason: 'no trait maxed out',
      );
    });

    test('counts an outing recorded this session', () {
      final AppState s = Demo.seedState();
      final Activity walk = Activity(
        id: s.nextRecordedId(),
        personId: Demo.meId,
        tourId: 'kalsubai',
        start: Demo.now,
      );
      s.addRecorded(walk);
      final Recap after = Demo.recap(s);
      expect(after.count, r.count + 1);
      expect(after.km, closeTo(r.km + Demo.statsOf(walk, s).distanceKm, 1e-6));
      expect(after.months[11].count, r.months[11].count + 1);
      expect(
        identical(Demo.recap(s), after),
        isTrue,
        reason: 'cached while nothing changes',
      );
      expect(
        identical(Demo.recap(Demo.seedState()), r),
        isTrue,
        reason: 'the base year is untouched',
      );
    });

    test('profiles of others use the same maths', () {
      final Recap kabir = Demo.recapOf('kabir', state);
      final List<Activity> his = Demo.activitiesOf('kabir')
          .where((Activity a) => a.start.year == 2026)
          .toList();
      expect(kabir.count, his.length);
      expect(
        kabir.km,
        closeTo(
          his.fold<double>(
            0,
            (double s, Activity a) => s + Demo.statsOf(a).distanceKm,
          ),
          1e-6,
        ),
      );
      expect(identical(Demo.recapOf('kabir', state), kabir), isTrue);
    });

    test('headline numbers', () {
      String km(double v) => v.toStringAsFixed(0);
      String name(Activity? a) => a == null
          ? '-'
          : '${Demo.titleOf(a)} (${Fmt.date(a.start)}, ${km(Demo.statsOf(a).distanceKm)} km, '
                'up ${Demo.statsOf(a).ascentM.round()} m)';
      final StringBuffer out = StringBuffer()
        ..writeln()
        ..writeln('Safarnama ${r.year} for ${Demo.me.name}')
        ..writeln(
          '  outings ${r.count} on ${r.activeDays} days, ${km(r.km)} km, '
          'up ${r.ascentM.round()} m, ${(r.minutes / 60).toStringAsFixed(0)} h moving',
        )
        ..writeln(
          '  = ${r.everests.toStringAsFixed(2)} Everests, ${r.marathons.toStringAsFixed(1)} marathons',
        )
        ..writeln(
          '  by sport: ${r.bySport.values.map((SportTotal t) => '${t.sport.label} ${t.count} '
              '(${km(t.km)} km, up ${t.ascentM.round()} m, ${(t.minutes / 60).toStringAsFixed(0)} h)').join('; ')}',
        )
        ..writeln(
          '  months: ${r.months.map((MonthTotal m) => '${Fmt.monthShort(m.month)} ${m.count}').join(', ')}',
        )
        ..writeln('  busiest month ${Fmt.monthName(r.busiestMonth)}')
        ..writeln('  longest: ${name(r.longest)}')
        ..writeln('  biggest climb: ${name(r.biggestClimb)}')
        ..writeln('  highest: ${name(r.highest)} at ${r.highestAltM.round()} m')
        ..writeln(
          '  earliest start: ${name(r.earliestStart)} at ${Fmt.timeOfDay(r.earliestStart!.start)}',
        )
        ..writeln(
          '  dawn starts ${r.dawnStarts}, longest week streak ${r.longestWeekStreak}',
        )
        ..writeln(
          '  regions: ${r.regions.map((RegionVisit v) => '${v.regionId} ${v.count}').join(', ')}',
        )
        ..writeln(
          '  buddies: ${r.buddies.map((BuddyCount b) => '${b.personId} ${b.count}').join(', ')}',
        )
        ..writeln(
          '  cheers ${r.kudos}, highlights ${r.highlights}, summits ${r.summits}',
        )
        ..writeln('  type: ${r.type.title}')
        ..writeln('  traits: ${_scores(r)}');
      // ignore: avoid_print
      print(out);

      // A keen amateur with a job: well over a thousand kilometres, many
      // tens of thousands of metres up, but nowhere near a professional.
      expect(r.km, inInclusiveRange(900, 2000));
      expect(r.ascentM, inInclusiveRange(20000, 60000));
      expect(r.minutes / 60, inInclusiveRange(120, 300));
      // Every week of the monsoon, and not every week of the year.
      expect(r.longestWeekStreak, inInclusiveRange(12, 26));
    });
  });
}

String _scores(Recap r) => r.traits
    .map((TraitScore t) => '${t.type.name} ${t.score.toStringAsFixed(2)}')
    .join(', ');
