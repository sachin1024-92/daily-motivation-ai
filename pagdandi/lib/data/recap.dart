import 'package:flutter/foundation.dart';
import 'package:pagdandi/core/models.dart';

/// The year in numbers behind Safarnama: a pure function of a list of
/// outings and two lookups, so the same maths serves the user's recap, the
/// profile pages of everyone else and the tests.

/// What one sport added up to over a year.
@immutable
class SportTotal {
  const SportTotal({
    required this.sport,
    required this.count,
    required this.km,
    required this.ascentM,
    required this.minutes,
  });

  final Sport sport;
  final int count;
  final double km;
  final double ascentM;
  final int minutes;
}

/// What one calendar month added up to.
@immutable
class MonthTotal {
  const MonthTotal({
    required this.month,
    required this.count,
    required this.km,
    required this.ascentM,
    required this.minutes,
  });

  /// 1 for January to 12 for December.
  final int month;
  final int count;
  final double km;
  final double ascentM;
  final int minutes;
}

/// Outings in one region over a year.
@immutable
class RegionVisit {
  const RegionVisit({
    required this.regionId,
    required this.count,
    required this.km,
  });

  final String regionId;
  final int count;
  final double km;
}

/// How many outings someone came along on.
@immutable
class BuddyCount {
  const BuddyCount({required this.personId, required this.count});

  final String personId;
  final int count;
}

/// How strongly a year shows one personality, from 0 to 1.
@immutable
class TraitScore {
  const TraitScore(this.type, this.score);

  final ExplorerType type;
  final double score;
}

/// The personalities Safarnama can give a year.
enum ExplorerType {
  monsoonChaser(
    title: 'The Monsoon Chaser',
    tagline: 'Rain on the hood, cloud on the ridge, mud on the boots.',
    description:
        'You went out most when the rain came down. While others waited for '
        'the season to pass, you were on the forts and in the ghats, chasing '
        'waterfalls through the cloud.',
  ),
  summitSeeker(
    title: 'The Summit Seeker',
    tagline: 'If there is a top, you want to stand on it.',
    description:
        'You climbed steeply and often, and your walks kept ending on '
        'summits. A good day for you is measured in contour lines.',
  ),
  dawnPatroller(
    title: 'The Dawn Patroller',
    tagline: 'Out before the sun, home before the traffic.',
    description:
        'You set off in the dark more often than most people would think '
        'reasonable. Your best views came with first light, long before the '
        'rest of the city had its tea.',
  ),
  longHauler(
    title: 'The Long Hauler',
    tagline: 'The long way round is the right way.',
    description:
        'Most of your distance came in big days out. You pack for the day, '
        'not the hour, and you finish what you start.',
  ),
  weekendWanderer(
    title: 'The Weekend Wanderer',
    tagline: 'Weekdays for work, weekends for the hills.',
    description:
        'You saved yourself for Saturdays and Sundays and made every one of '
        'them count. Come Friday evening, your bag was already packed.',
  ),
  allRounder(
    title: 'The All-Rounder',
    tagline: 'Boots, wheels, running shoes: you use them all.',
    description:
        'You spread your year across every way of getting outdoors. Hike one '
        'week, ride the next, run in between, and never the same twice.',
  );

  const ExplorerType({
    required this.title,
    required this.tagline,
    required this.description,
  });

  /// E.g. "The Monsoon Chaser".
  final String title;

  /// One line under the title.
  final String tagline;

  /// Two sentences written to the user.
  final String description;
}

/// One counted outing with what it amounted to.
typedef _Row = ({Activity activity, ActivityStats stats, Tour tour});

/// A year of outings in numbers.
///
/// Every figure is a sum or a pick over the outings of [year], so the story
/// screens, the stats page and a profile can never disagree with the
/// outings they are made of.
@immutable
class Recap {
  const Recap._({
    required this.year,
    required this.activities,
    required this.count,
    required this.km,
    required this.ascentM,
    required this.minutes,
    required this.activeDays,
    required this.bySport,
    required this.months,
    required this.busiestMonth,
    required this.longest,
    required this.biggestClimb,
    required this.highest,
    required this.highestAltM,
    required this.earliestStart,
    required this.dawnStarts,
    required this.weekendOutings,
    required this.monsoonOutings,
    required this.longestWeekStreak,
    required this.regions,
    required this.buddies,
    required this.kudos,
    required this.highlightIds,
    required this.summitIds,
    required this.minutesByDay,
    required this.traits,
  });

  /// Works out the recap of [year] from [activities].
  ///
  /// Outings that did not start in [year] are ignored, and so are outings
  /// whose route [tourOf] cannot find, because nothing about them can be
  /// measured. The order of [activities] does not matter: ties between
  /// outings are always settled in favour of the earlier one.
  factory Recap.from({
    required int year,
    required List<Activity> activities,
    required ActivityStats Function(Activity) statsOf,
    required Tour? Function(Activity) tourOf,
  }) {
    final List<_Row> rows = <_Row>[];
    for (final Activity activity in activities) {
      if (activity.start.year != year) continue;
      final Tour? tour = tourOf(activity);
      if (tour == null) continue;
      rows.add((activity: activity, stats: statsOf(activity), tour: tour));
    }
    rows.sort((_Row a, _Row b) {
      final int byStart = a.activity.start.compareTo(b.activity.start);
      return byStart != 0 ? byStart : a.activity.id.compareTo(b.activity.id);
    });

    double km = 0;
    double ascent = 0;
    int minutes = 0;
    int kudos = 0;
    int dawn = 0;
    int weekend = 0;
    int monsoon = 0;
    _Row? longest;
    _Row? biggestClimb;
    _Row? highest;
    _Row? earliest;
    final Map<Sport, _Tally> sports = <Sport, _Tally>{};
    final List<_Tally> months = List<_Tally>.generate(12, (_) => _Tally());
    final Map<String, _Tally> regions = <String, _Tally>{};
    final Map<String, int> buddies = <String, int>{};
    final Map<DateTime, int> byDay = <DateTime, int>{};
    final List<String> highlightIds = <String>[];
    final List<String> summitIds = <String>[];
    final Set<String> passed = <String>{};

    for (final _Row row in rows) {
      final Activity a = row.activity;
      final ActivityStats s = row.stats;
      km += s.distanceKm;
      ascent += s.ascentM;
      minutes += s.movingMinutes;
      kudos += a.kudos;
      if (isDawn(a.start)) dawn++;
      if (isWeekend(a.start)) weekend++;
      if (isMonsoon(a.start)) monsoon++;

      sports.putIfAbsent(row.tour.sport, _Tally.new).add(s);
      months[a.start.month - 1].add(s);
      regions.putIfAbsent(row.tour.regionId, _Tally.new).add(s);
      for (final String id in a.companionIds.toSet()) {
        if (id == a.personId) continue;
        buddies[id] = (buddies[id] ?? 0) + 1;
      }
      final DateTime day = DateTime(a.start.year, a.start.month, a.start.day);
      byDay[day] = (byDay[day] ?? 0) + s.movingMinutes;
      for (final Highlight h in row.tour.highlights) {
        if (!reaches(a, h) || !passed.add(h.id)) continue;
        highlightIds.add(h.id);
        if (h.kind == HighlightKind.summit) summitIds.add(h.id);
      }

      // Strictly greater, so the earliest outing keeps a record it shares.
      if (longest == null || s.distanceKm > longest.stats.distanceKm) {
        longest = row;
      }
      if (biggestClimb == null || s.ascentM > biggestClimb.stats.ascentM) {
        biggestClimb = row;
      }
      if (highest == null || s.maxAltM > highest.stats.maxAltM) highest = row;
      if (earliest == null ||
          _timeOfDay(a.start) < _timeOfDay(earliest.activity.start)) {
        earliest = row;
      }
    }

    final List<MonthTotal> monthTotals = List<MonthTotal>.unmodifiable(
      <MonthTotal>[
        for (int m = 1; m <= 12; m++) months[m - 1].toMonth(m),
      ],
    );
    int busiest = 1;
    for (final MonthTotal m in monthTotals) {
      final MonthTotal best = monthTotals[busiest - 1];
      if (m.count > best.count || (m.count == best.count && m.km > best.km)) {
        busiest = m.month;
      }
    }

    final List<MapEntry<Sport, _Tally>> sportOrder = sports.entries.toList()
      ..sort((MapEntry<Sport, _Tally> a, MapEntry<Sport, _Tally> b) {
        final int byCount = b.value.count.compareTo(a.value.count);
        return byCount != 0 ? byCount : a.key.index.compareTo(b.key.index);
      });

    final List<RegionVisit> visits = <RegionVisit>[
      for (final MapEntry<String, _Tally> e in regions.entries)
        RegionVisit(regionId: e.key, count: e.value.count, km: e.value.km),
    ]..sort((RegionVisit a, RegionVisit b) {
        final int byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
        final int byKm = b.km.compareTo(a.km);
        return byKm != 0 ? byKm : a.regionId.compareTo(b.regionId);
      });

    final List<BuddyCount> company = <BuddyCount>[
      for (final MapEntry<String, int> e in buddies.entries)
        BuddyCount(personId: e.key, count: e.value),
    ]..sort((BuddyCount a, BuddyCount b) {
        final int byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.personId.compareTo(b.personId);
      });

    return Recap._(
      year: year,
      activities: List<Activity>.unmodifiable(
        rows.map((_Row r) => r.activity),
      ),
      count: rows.length,
      km: km,
      ascentM: ascent,
      minutes: minutes,
      activeDays: byDay.length,
      bySport: Map<Sport, SportTotal>.unmodifiable(<Sport, SportTotal>{
        for (final MapEntry<Sport, _Tally> e in sportOrder)
          e.key: e.value.toSport(e.key),
      }),
      months: monthTotals,
      busiestMonth: busiest,
      longest: longest?.activity,
      biggestClimb: biggestClimb?.activity,
      highest: highest?.activity,
      highestAltM: highest?.stats.maxAltM ?? 0,
      earliestStart: earliest?.activity,
      dawnStarts: dawn,
      weekendOutings: weekend,
      monsoonOutings: monsoon,
      longestWeekStreak: longestWeekStreakOf(
        rows.map((_Row r) => r.activity.start),
      ),
      regions: List<RegionVisit>.unmodifiable(visits),
      buddies: List<BuddyCount>.unmodifiable(company),
      kudos: kudos,
      highlightIds: List<String>.unmodifiable(highlightIds),
      summitIds: List<String>.unmodifiable(summitIds),
      minutesByDay: Map<DateTime, int>.unmodifiable(byDay),
      traits: List<TraitScore>.unmodifiable(_scoreTraits(rows)),
    );
  }

  /// Metres in an Everest, for "you climbed Everest this many times".
  static const double everestM = 8849;

  /// Kilometres in a marathon.
  static const double marathonKm = 42.195;

  /// Outings that start before this many minutes after midnight count as
  /// dawn starts: 6:30 am.
  static const int dawnCutoffMinutes = 6 * 60 + 30;

  /// June to September, the months of the south-west monsoon.
  static const Set<int> monsoonMonths = <int>{6, 7, 8, 9};

  final int year;

  /// The outings counted, oldest first.
  final List<Activity> activities;

  final int count;
  final double km;
  final double ascentM;
  final int minutes;

  /// Calendar days with at least one outing.
  final int activeDays;

  /// Totals per sport, only for sports that occur, most outings first.
  final Map<Sport, SportTotal> bySport;

  /// Always twelve, January first.
  final List<MonthTotal> months;

  /// The month with the most outings, 1 to 12. Ties go to the month with
  /// more kilometres, then to the earlier month, so a year without outings
  /// gives January.
  final int busiestMonth;

  /// The outing that covered the most distance.
  final Activity? longest;

  /// The outing that climbed the most.
  final Activity? biggestClimb;

  /// The outing that went highest, and the altitude it reached in metres.
  final Activity? highest;
  final double highestAltM;

  /// The outing that set off earliest in the day.
  final Activity? earliestStart;

  /// Outings that set off before 6:30 am.
  final int dawnStarts;

  /// Outings that set off on a Saturday or a Sunday.
  final int weekendOutings;

  /// Outings that set off between June and September.
  final int monsoonOutings;

  /// The most consecutive calendar weeks, Monday to Sunday, with at least
  /// one outing.
  final int longestWeekStreak;

  /// Regions visited, most outings first.
  final List<RegionVisit> regions;

  /// People who came along, most outings together first.
  final List<BuddyCount> buddies;

  /// Cheers received over the year.
  final int kudos;

  /// Highlights passed, each once, in the order they were first reached.
  final List<String> highlightIds;

  /// The summits among [highlightIds].
  final List<String> summitIds;

  /// Minutes outdoors per calendar day, keyed by local midnight
  /// (`DateTime(year, month, day)`), oldest first. Only days with outings
  /// appear.
  final Map<DateTime, int> minutesByDay;

  /// Every personality with its score, highest first.
  final List<TraitScore> traits;

  /// Distinct highlights passed.
  int get highlights => highlightIds.length;

  /// Distinct summits reached.
  int get summits => summitIds.length;

  /// Ascent in Everests.
  double get everests => ascentM / everestM;

  /// Distance in marathons.
  double get marathons => km / marathonKm;

  /// The winning personality: the first of [traits].
  ExplorerType get type => traits.first.type;

  /// The score of [explorer] in this year.
  double scoreOf(ExplorerType explorer) =>
      traits.firstWhere((TraitScore t) => t.type == explorer).score;

  bool get isEmpty => count == 0;

  double get dawnShare => count == 0 ? 0 : dawnStarts / count;
  double get weekendShare => count == 0 ? 0 : weekendOutings / count;
  double get monsoonShare => count == 0 ? 0 : monsoonOutings / count;

  /// Whether [start] is before 6:30 am.
  static bool isDawn(DateTime start) =>
      start.hour * 60 + start.minute < dawnCutoffMinutes;

  /// Whether [start] falls on a Saturday or a Sunday.
  static bool isWeekend(DateTime start) =>
      start.weekday == DateTime.saturday || start.weekday == DateTime.sunday;

  /// Whether [start] falls in the monsoon months.
  static bool isMonsoon(DateTime start) => monsoonMonths.contains(start.month);

  /// Whether [activity] got as far as [highlight] along its route.
  static bool reaches(Activity activity, Highlight highlight) =>
      highlight.at <= activity.fraction + 1e-9;

  /// The most consecutive calendar weeks (Monday to Sunday) that contain at
  /// least one of [starts]. Weeks are counted across year boundaries, so a
  /// week from Monday 29 December to Sunday 4 January is one week.
  static int longestWeekStreakOf(Iterable<DateTime> starts) {
    final Set<int> mondays = <int>{};
    for (final DateTime s in starts) {
      // Calendar arithmetic in UTC, where every day is exactly as long.
      final DateTime day = DateTime.utc(s.year, s.month, s.day);
      final DateTime monday = day.subtract(Duration(days: day.weekday - 1));
      mondays.add(monday.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay);
    }
    final List<int> sorted = mondays.toList()..sort();
    int best = 0;
    int run = 0;
    for (int i = 0; i < sorted.length; i++) {
      run = i > 0 && sorted[i] - sorted[i - 1] == 7 ? run + 1 : 1;
      if (run > best) best = run;
    }
    return best;
  }

  /// Distance from which an outing counts as a long one, per sport.
  static double longOutingKm(Sport sport) => switch (sport) {
        Sport.hike => 15,
        Sport.run => 15,
        Sport.ride => 60,
        Sport.mtb => 35,
      };

  static int _timeOfDay(DateTime t) =>
      ((t.hour * 60 + t.minute) * 60 + t.second) * 1000 + t.millisecond;

  /// 0 at or below [low], 1 at or above [high], a straight line between.
  static double _ramp(double value, double low, double high) {
    if (!(value > low)) return 0;
    if (value >= high) return 1;
    return (value - low) / (high - low);
  }

  /// Scores every personality from 0 to 1.
  ///
  /// Each score maps a share of the year onto 0..1 with a ramp that starts
  /// where an ordinary year with a job sits and tops out where a year is
  /// clearly built around the habit, so a typical year lands in the middle
  /// of most scales and only a real habit reaches the top:
  ///
  /// * Monsoon Chaser: the share of outings between June and September.
  ///   Four months are a third of the year, but most people go out less in
  ///   the rains, so a quarter scores 0 and half or more scores 1.
  /// * Summit Seeker: the mean of two ramps, climbing per kilometre on foot
  ///   (hikes and runs; 40 m/km scores 0, as steep as a fort path at
  ///   120 m/km scores 1) and the share of hikes that reach a summit
  ///   highlight (a fifth scores 0, seven in ten score 1).
  /// * Dawn Patroller: the share of outings that start before 6:30 am.
  ///   Early starts beat the heat, so a fifth is ordinary (0) and seven in
  ///   ten make a habit (1).
  /// * Long Hauler: the share of the distance covered in long outings (see
  ///   [longOutingKm]); a fifth scores 0, seven in ten score 1.
  /// * Weekend Wanderer: the share of outings on Saturdays and Sundays.
  ///   With a working week most outings fall at weekends anyway, so 60
  ///   percent scores 0 and 95 percent scores 1.
  /// * All-Rounder: how evenly the outings spread over all four sports, as
  ///   the effective number of sports (one over the sum of squared shares)
  ///   rescaled to 0 for one sport and 1 for four equal ones; half way
  ///   scores 0, a perfectly even spread scores 1.
  ///
  /// Highest first; ties go to the All-Rounder, then to the order of
  /// [ExplorerType], so a year without outings is an All-Rounder.
  static List<TraitScore> _scoreTraits(List<_Row> rows) {
    final int n = rows.length;
    if (n == 0) {
      return _ranked(<ExplorerType, double>{
        for (final ExplorerType t in ExplorerType.values) t: 0,
      });
    }

    int monsoon = 0;
    int dawn = 0;
    int weekend = 0;
    double footKm = 0;
    double footUp = 0;
    int hikes = 0;
    int hikesAtSummit = 0;
    double totalKm = 0;
    double longKm = 0;
    final Map<Sport, int> perSport = <Sport, int>{};
    for (final _Row row in rows) {
      final Activity a = row.activity;
      final Sport sport = row.tour.sport;
      final double km = row.stats.distanceKm;
      if (isMonsoon(a.start)) monsoon++;
      if (isDawn(a.start)) dawn++;
      if (isWeekend(a.start)) weekend++;
      if (sport == Sport.hike || sport == Sport.run) {
        footKm += km;
        footUp += row.stats.ascentM;
      }
      if (sport == Sport.hike) {
        hikes++;
        final bool summit = row.tour.highlights.any(
          (Highlight h) => h.kind == HighlightKind.summit && reaches(a, h),
        );
        if (summit) hikesAtSummit++;
      }
      totalKm += km;
      if (km >= longOutingKm(sport)) longKm += km;
      perSport[sport] = (perSport[sport] ?? 0) + 1;
    }

    final double climbScore =
        footKm > 0 ? _ramp(footUp / footKm, 40, 120) : 0;
    final double summitShareScore =
        hikes > 0 ? _ramp(hikesAtSummit / hikes, 0.2, 0.7) : 0;

    double sumOfSquares = 0;
    for (final int c in perSport.values) {
      sumOfSquares += (c / n) * (c / n);
    }
    final int kinds = Sport.values.length;
    final double evenness = (1 / sumOfSquares - 1) / (kinds - 1);

    return _ranked(<ExplorerType, double>{
      ExplorerType.monsoonChaser: _ramp(monsoon / n, 0.25, 0.5),
      ExplorerType.summitSeeker: (climbScore + summitShareScore) / 2,
      ExplorerType.dawnPatroller: _ramp(dawn / n, 0.2, 0.7),
      ExplorerType.longHauler:
          totalKm > 0 ? _ramp(longKm / totalKm, 0.2, 0.7) : 0,
      ExplorerType.weekendWanderer: _ramp(weekend / n, 0.6, 0.95),
      ExplorerType.allRounder: _ramp(evenness, 0.5, 1),
    });
  }

  static List<TraitScore> _ranked(Map<ExplorerType, double> scores) {
    int tieRank(ExplorerType t) =>
        t == ExplorerType.allRounder ? -1 : t.index;
    return <TraitScore>[
      for (final MapEntry<ExplorerType, double> e in scores.entries)
        TraitScore(e.key, e.value.clamp(0.0, 1.0)),
    ]..sort((TraitScore a, TraitScore b) {
        final int byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : tieRank(a.type).compareTo(tieRank(b.type));
      });
  }
}

/// Running totals while a recap is worked out.
class _Tally {
  int count = 0;
  double km = 0;
  double ascentM = 0;
  int minutes = 0;

  void add(ActivityStats s) {
    count++;
    km += s.distanceKm;
    ascentM += s.ascentM;
    minutes += s.movingMinutes;
  }

  SportTotal toSport(Sport sport) => SportTotal(
        sport: sport,
        count: count,
        km: km,
        ascentM: ascentM,
        minutes: minutes,
      );

  MonthTotal toMonth(int month) => MonthTotal(
        month: month,
        count: count,
        km: km,
        ascentM: ascentM,
        minutes: minutes,
      );
}
