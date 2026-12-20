import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/models.dart';

import 'shots.dart';

/// Checks and debug pictures for the hardcoded route catalogue.
///
/// The catalogue is written by hand, region by region, so these helpers keep
/// every part to the same rules:
///
///     void main() {
///       checkTours(kSahyadriTours, anchorsFor(<String>['sahyadri']));
///       printTourTable(kSahyadriTours);
///     }
///
/// and, in a shots test,
///
///     void main() => tourSheets('sahyadri', kSahyadriTours);

/// The fixed facts of one catalogue route: what the brief decided before any
/// route was drawn. Distances are total kilometres, altitudes metres.
@immutable
class TourAnchor {
  const TourAnchor(
    this.id,
    this.name,
    this.sport,
    this.kind,
    this.km,
    this.low,
    this.high,
    this.difficulty,
    this.regionId,
    this.place,
  );

  final String id;
  final String name;
  final Sport sport;
  final RouteKind kind;
  final double km;
  final double low;
  final double high;
  final Difficulty difficulty;
  final String regionId;
  final String place;
}

const Sport _hike = Sport.hike;
const Sport _run = Sport.run;
const Sport _ride = Sport.ride;
const Sport _mtb = Sport.mtb;
const RouteKind _oab = RouteKind.outAndBack;
const RouteKind _loop = RouteKind.loop;
const RouteKind _p2p = RouteKind.pointToPoint;
const Difficulty _easy = Difficulty.easy;
const Difficulty _mod = Difficulty.moderate;
const Difficulty _hard = Difficulty.hard;

/// The seven regions, in catalogue order.
const List<String> kRegionIds = <String>[
  'sahyadri',
  'dhauladhar',
  'garhwal',
  'satpura',
  'western-ghats',
  'konkan',
  'ladakh',
];

/// Every catalogue route, in catalogue order.
const List<TourAnchor> kTourAnchors = <TourAnchor>[
  // Sahyadri, the home region around Pune.
  TourAnchor(
    'kalsubai',
    'Kalsubai Peak',
    _hike,
    _oab,
    11,
    760,
    1646,
    _mod,
    'sahyadri',
    'Bari village, Bhandardara',
  ),
  TourAnchor(
    'harishchandragad',
    'Harishchandragad via Pachnai',
    _hike,
    _oab,
    9.5,
    820,
    1424,
    _mod,
    'sahyadri',
    'Pachnai village',
  ),
  TourAnchor(
    'sinhagad-trail',
    'Sinhagad Fort trail',
    _hike,
    _oab,
    5.6,
    720,
    1312,
    _mod,
    'sahyadri',
    'Atkarwadi, near Pune',
  ),
  TourAnchor(
    'katraj-sinhagad',
    'Katraj to Sinhagad ridge',
    _hike,
    _p2p,
    16,
    880,
    1312,
    _hard,
    'sahyadri',
    'Old Katraj tunnel, Pune',
  ),
  TourAnchor(
    'torna',
    'Torna Fort',
    _hike,
    _oab,
    9,
    700,
    1403,
    _mod,
    'sahyadri',
    'Velhe',
  ),
  TourAnchor(
    'rajgad',
    'Rajgad Fort',
    _hike,
    _oab,
    10,
    740,
    1376,
    _mod,
    'sahyadri',
    'Gunjavane',
  ),
  TourAnchor(
    'lohagad',
    'Lohagad Fort via Bhaje',
    _hike,
    _oab,
    11,
    620,
    1033,
    _easy,
    'sahyadri',
    'Malavli station',
  ),
  TourAnchor(
    'andharban',
    'Andharban forest trail',
    _hike,
    _p2p,
    13,
    110,
    700,
    _mod,
    'sahyadri',
    'Pimpri, Tamhini',
  ),
  TourAnchor(
    'rajmachi-trail-ride',
    'Lonavala to Rajmachi',
    _mtb,
    _oab,
    30,
    600,
    830,
    _mod,
    'sahyadri',
    'Tungarli, Lonavala',
  ),
  TourAnchor(
    'panshet-trail-ride',
    'Panshet backwaters loop',
    _mtb,
    _loop,
    26,
    590,
    760,
    _mod,
    'sahyadri',
    'Panshet dam',
  ),
  TourAnchor(
    'sinhagad-climb',
    'Sinhagad ghat climb',
    _ride,
    _oab,
    42,
    580,
    1290,
    _hard,
    'sahyadri',
    'Khadakwasla dam',
  ),
  TourAnchor(
    'lavasa-ride',
    'Pune to Lavasa over Temghar',
    _ride,
    _oab,
    96,
    560,
    1060,
    _hard,
    'sahyadri',
    'Chandani Chowk, Pune',
  ),
  TourAnchor(
    'tamhini-ride',
    'Mulshi to Tamhini Ghat',
    _ride,
    _oab,
    54,
    560,
    720,
    _mod,
    'sahyadri',
    'Mulshi dam',
  ),
  TourAnchor(
    'khadakwasla-spin',
    'Khadakwasla lakeside spin',
    _ride,
    _oab,
    24,
    570,
    640,
    _easy,
    'sahyadri',
    'Khadakwasla dam',
  ),
  TourAnchor(
    'vetal-tekdi-run',
    'Vetal Tekdi trail loop',
    _run,
    _loop,
    7.5,
    600,
    800,
    _easy,
    'sahyadri',
    'Law College Road, Pune',
  ),
  TourAnchor(
    'taljai-run',
    'Taljai forest loop',
    _run,
    _loop,
    6,
    620,
    700,
    _easy,
    'sahyadri',
    'Taljai, Pune',
  ),
  // Dhauladhar.
  TourAnchor(
    'triund',
    'Triund Ridge',
    _hike,
    _oab,
    12,
    2130,
    2850,
    _mod,
    'dhauladhar',
    'Gallu Devi temple, McLeod Ganj',
  ),
  TourAnchor(
    'bir-billing-climb',
    'Bir to Billing',
    _ride,
    _oab,
    28,
    1400,
    2400,
    _hard,
    'dhauladhar',
    'Bir',
  ),
  // Garhwal.
  TourAnchor(
    'tungnath-chandrashila',
    'Tungnath and Chandrashila',
    _hike,
    _oab,
    10,
    2680,
    4000,
    _mod,
    'garhwal',
    'Chopta',
  ),
  TourAnchor(
    'kedarkantha',
    'Kedarkantha summit',
    _hike,
    _oab,
    20,
    1950,
    3810,
    _hard,
    'garhwal',
    'Sankri',
  ),
  TourAnchor(
    'valley-of-flowers',
    'Valley of Flowers',
    _hike,
    _oab,
    10,
    3050,
    3550,
    _mod,
    'garhwal',
    'Ghangaria',
  ),
  TourAnchor(
    'nag-tibba',
    'Nag Tibba',
    _hike,
    _oab,
    16,
    1420,
    3022,
    _hard,
    'garhwal',
    'Pantwari',
  ),
  // Satpura.
  TourAnchor(
    'dhoopgarh',
    'Dhoopgarh sunset trail',
    _hike,
    _oab,
    9,
    1060,
    1352,
    _easy,
    'satpura',
    'Pachmarhi',
  ),
  TourAnchor(
    'chauragarh',
    'Chauragarh temple steps',
    _hike,
    _oab,
    7.5,
    1000,
    1326,
    _mod,
    'satpura',
    'Mahadeo, Pachmarhi',
  ),
  TourAnchor(
    'pachmarhi-loop',
    'Pachmarhi viewpoints loop',
    _ride,
    _loop,
    24,
    1000,
    1100,
    _easy,
    'satpura',
    'Pachmarhi bazaar',
  ),
  TourAnchor(
    'bhedaghat',
    'Marble Rocks and Dhuandhar Falls',
    _hike,
    _p2p,
    5,
    370,
    400,
    _easy,
    'satpura',
    'Bhedaghat, Jabalpur',
  ),
  // Western Ghats.
  TourAnchor(
    'kudremukh',
    'Kudremukh Peak',
    _hike,
    _oab,
    18,
    1150,
    1894,
    _hard,
    'western-ghats',
    'Mullodi',
  ),
  TourAnchor(
    'kumara-parvatha',
    'Kumara Parvatha',
    _hike,
    _oab,
    22,
    130,
    1712,
    _hard,
    'western-ghats',
    'Kukke Subramanya',
  ),
  TourAnchor(
    'chembra',
    'Chembra heart lake trail',
    _hike,
    _oab,
    7,
    1150,
    1700,
    _mod,
    'western-ghats',
    'Meppadi, Wayanad',
  ),
  TourAnchor(
    'coonoor-kotagiri',
    'Coonoor to Kotagiri tea road',
    _ride,
    _oab,
    42,
    1750,
    2000,
    _mod,
    'western-ghats',
    'Coonoor',
  ),
  // Konkan coast.
  TourAnchor(
    'gokarna-beaches',
    'Gokarna beach trail',
    _hike,
    _p2p,
    9,
    0,
    90,
    _easy,
    'konkan',
    'Kudle Beach, Gokarna',
  ),
  TourAnchor(
    'cabo-de-rama-ride',
    'Palolem to Cabo de Rama',
    _ride,
    _oab,
    50,
    5,
    130,
    _mod,
    'konkan',
    'Palolem',
  ),
  TourAnchor(
    'divar-island',
    'Divar Island loop',
    _ride,
    _loop,
    18,
    2,
    60,
    _easy,
    'konkan',
    'Ribandar ferry',
  ),
  // Ladakh.
  TourAnchor(
    'khardung-la',
    'Leh to Khardung La',
    _ride,
    _oab,
    78,
    3500,
    5359,
    _hard,
    'ladakh',
    'Leh',
  ),
  TourAnchor(
    'leh-heritage-walk',
    'Shanti Stupa and Leh Palace loop',
    _hike,
    _loop,
    7,
    3500,
    3650,
    _easy,
    'ladakh',
    'Leh bazaar',
  ),
];

/// The anchors of the given regions, in catalogue order.
List<TourAnchor> anchorsFor(Iterable<String> regionIds) {
  final wanted = regionIds.toSet();
  final unknown = wanted.difference(kRegionIds.toSet());
  if (unknown.isNotEmpty) {
    throw ArgumentError('Unknown region ids: ${unknown.join(', ')}');
  }
  return kTourAnchors
      .where((TourAnchor a) => wanted.contains(a.regionId))
      .toList(growable: false);
}

/// Characters beyond ASCII that the bundled fonts can draw.
const String kAllowedSymbols = '·–—•…’‘“”×°½é';

/// The characters of [text] that the bundled fonts cannot draw.
Set<String> undrawable(String text) {
  final bad = <String>{};
  for (final int rune in text.runes) {
    if (rune == 0x0A) continue;
    if (rune >= 0x20 && rune < 0x7F) continue;
    final char = String.fromCharCode(rune);
    if (!kAllowedSymbols.contains(char)) bad.add(char);
  }
  return bad;
}

/// Every piece of text a tour shows, labelled for error messages.
Map<String, String> tourTexts(Tour tour) {
  return <String, String>{
    'name': tour.name,
    'place': tour.place,
    'summary': tour.summary,
    'description': tour.description,
    for (var i = 0; i < tour.tips.length; i++) 'tip $i': tour.tips[i],
    for (final Highlight h in tour.highlights) ...<String, String>{
      'highlight ${h.id} name': h.name,
      'highlight ${h.id} blurb': h.blurb,
    },
  };
}

int _sentences(String text) {
  return RegExp(r'[.?!](\s|$)').allMatches(text.trim()).length;
}

/// Declares the tests every part of the catalogue must pass.
///
/// [tours] must be exactly the routes of [anchors], in the same order.
void checkTours(List<Tour> tours, List<TourAnchor> anchors) {
  group('catalogue rules', () {
    test('the routes are exactly the anchored ones, in order', () {
      expect(
        tours.map((Tour t) => t.id).toList(),
        anchors.map((TourAnchor a) => a.id).toList(),
      );
    });

    final byId = <String, TourAnchor>{
      for (final TourAnchor a in anchors) a.id: a,
    };

    for (final Tour tour in tours) {
      final anchor = byId[tour.id];
      group(tour.id, () {
        test('matches its anchor', () {
          expect(anchor, isNotNull, reason: 'not in the anchor table');
          final a = anchor!;
          expect(tour.name, a.name);
          expect(tour.sport, a.sport);
          expect(tour.route.kind, a.kind);
          expect(tour.regionId, a.regionId);
          expect(tour.place, a.place);
          expect(tour.difficulty, a.difficulty);
          expect(tour.route.distanceKm, a.km);
          expect(tour.route.minAlt, a.low);
          expect(tour.route.maxAlt, a.high);
          expect(tour.custom, isFalse);
        });

        test('computed distance and altitudes agree with the anchor', () {
          final g = RouteGeometry.of(tour.route);
          final s = g.stats;
          expect(
            g.distanceKm,
            closeTo(
              tour.route.distanceKm,
              0.005 * tour.route.distanceKm + 0.01,
            ),
          );
          expect(
            s.distanceKm,
            closeTo(
              tour.route.distanceKm,
              0.005 * tour.route.distanceKm + 0.01,
            ),
          );
          expect(s.minAltM, closeTo(tour.route.minAlt, 1.5));
          expect(s.maxAltM, closeTo(tour.route.maxAlt, 1.5));
          expect(s.ascentM, greaterThan(0));
          if (tour.route.kind != RouteKind.pointToPoint) {
            expect(
              s.ascentM,
              closeTo(s.descentM, 1.5),
              reason: 'a route that ends where it began climbs as much as it descends',
            );
          }
          expect(g.profile.length, 161);
        });

        test('the line is well drawn', () {
          final spec = tour.route;
          expect(
            spec.points.length,
            inInclusiveRange(6, 14),
            reason: 'use 6 to 14 control points',
          );
          for (final Offset p in spec.points) {
            expect(
              p.dx,
              inInclusiveRange(0.08, 0.92),
              reason: 'control point $p is too close to the edge',
            );
            expect(
              p.dy,
              inInclusiveRange(0.08, 0.92),
              reason: 'control point $p is too close to the edge',
            );
          }
          final bounds = RouteGeometry.of(spec).bounds;
          expect(
            math.max(bounds.width, bounds.height),
            greaterThanOrEqualTo(0.5),
            reason: 'the route should span at least half the square in its longer direction',
          );
        });

        test('the line stays off the water', () {
          final g = RouteGeometry.of(tour.route);
          final terrain = Terrain(tour.route.terrain);
          if (tour.route.terrain.waterLevel <= 0) return;
          final wet = g.points
              .where((Offset p) => terrain.isWater(p.dx, p.dy))
              .length;
          expect(
            wet / g.points.length,
            lessThanOrEqualTo(0.01),
            reason:
                '$wet of ${g.points.length} points of the line are on water',
          );
        });

        test('shares, months, rating and author are sensible', () {
          double sum(Iterable<double> v) =>
              v.fold(0, (double a, double b) => a + b);
          expect(tour.surfaces, isNotEmpty);
          expect(tour.wayTypes, isNotEmpty);
          expect(sum(tour.surfaces.values), closeTo(1, 1e-9));
          expect(sum(tour.wayTypes.values), closeTo(1, 1e-9));
          expect(tour.surfaces.values.every((double v) => v > 0), isTrue);
          expect(tour.wayTypes.values.every((double v) => v > 0), isTrue);
          expect(tour.bestMonths, isNotEmpty);
          expect(tour.bestMonths.toSet().length, tour.bestMonths.length);
          expect(tour.bestMonths.every((int m) => m >= 1 && m <= 12), isTrue);
          expect(tour.rating, inInclusiveRange(4.0, 4.9));
          expect(tour.ratingCount, inInclusiveRange(40, 3000));
          expect(tour.authorId, isNotNull);
        });

        test('highlights are real stops along the way', () {
          final hs = tour.highlights;
          expect(hs.length, inInclusiveRange(2, 5));
          expect(hs.map((Highlight h) => h.id).toSet().length, hs.length);
          var previous = -1.0;
          for (final Highlight h in hs) {
            expect(
              h.id.startsWith('${tour.id}-'),
              isTrue,
              reason: '${h.id} should start with "${tour.id}-"',
            );
            expect(h.at, inInclusiveRange(0.0, 1.0));
            expect(
              h.at,
              greaterThanOrEqualTo(previous),
              reason: 'highlights must be in travel order',
            );
            if (tour.route.kind == RouteKind.outAndBack) {
              expect(
                h.at,
                lessThanOrEqualTo(0.5),
                reason: 'on an out-and-back, place ${h.id} on the way out',
              );
            }
            expect(h.saves, greaterThanOrEqualTo(0));
            previous = h.at;
          }
        });

        test('the words follow the house rules', () {
          expect(tour.summary.trim(), isNotEmpty);
          expect(
            tour.summary.length,
            lessThanOrEqualTo(80),
            reason: 'summary is for a card: keep it to about 70 characters',
          );
          expect(tour.description.trim(), isNotEmpty);
          expect(
            _sentences(tour.description),
            inInclusiveRange(2, 5),
            reason: 'two to four sentences',
          );
          expect(tour.tips.length, inInclusiveRange(2, 4));
          expect(tour.tips.every((String t) => t.trim().isNotEmpty), isTrue);
          for (final String field in <String>[tour.summary, tour.description]) {
            expect(
              RegExp(r'\d').hasMatch(field),
              isFalse,
              reason:
                  'no figures in summary or description, they would contradict the computed stats: "$field"',
            );
          }
          tourTexts(tour).forEach((String label, String text) {
            expect(
              undrawable(text),
              isEmpty,
              reason: '$label uses characters the fonts cannot draw',
            );
            expect(
              text.contains('!'),
              isFalse,
              reason: '$label: no exclamation marks',
            );
          });
        });
      });
    }

    test('seeds are unique', () {
      final seeds = tours.map((Tour t) => t.route.terrain.seed).toList();
      expect(seeds.toSet().length, seeds.length);
    });
  });
}

String _clock(int minutes) =>
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

/// Declares a test that prints every route's computed numbers as a table,
/// for reading with a walker's and a cyclist's common sense.
void printTourTable(List<Tour> tours) {
  test('computed stats table', () {
    final out = StringBuffer()
      ..writeln()
      ..writeln(
        '${'id'.padRight(24)}${'sport'.padRight(6)}${'kind'.padRight(15)}'
        '${'km'.padLeft(7)}${'low'.padLeft(7)}${'high'.padLeft(7)}${'up'.padLeft(7)}${'down'.padLeft(7)}'
        '${'up/km'.padLeft(7)}${'time'.padLeft(7)}  grade (estimate)',
      );
    for (final Tour t in tours) {
      final s = RouteGeometry.of(t.route).stats;
      final estimate = Difficulty.estimate(t.sport, s.distanceKm, s.ascentM);
      out.writeln(
        '${t.id.padRight(24)}${t.sport.name.padRight(6)}${t.route.kind.name.padRight(15)}'
        '${s.distanceKm.toStringAsFixed(1).padLeft(7)}${s.minAltM.round().toString().padLeft(7)}'
        '${s.maxAltM.round().toString().padLeft(7)}${s.ascentM.round().toString().padLeft(7)}'
        '${s.descentM.round().toString().padLeft(7)}${(s.ascentM / s.distanceKm).round().toString().padLeft(7)}'
        '${_clock(s.minutesFor(t.sport)).padLeft(7)}  ${t.difficulty.name} (${estimate.name})',
      );
    }
    // ignore: avoid_print
    print(out);
  });
}

/// Declares screenshot tests that draw contact sheets of [tours], six to a
/// sheet, to `build/shots/catalogue_<part>_<n>.png` (with `PG_SHOTS=1`).
///
/// Each panel shows the terrain with contours and water, the route with its
/// start (ring) and end (square), highlights as numbered dots, an elevation
/// sparkline and the computed numbers.
void tourSheets(String part, List<Tour> tours) {
  const perSheet = 6;
  const columns = 3;
  const panel = Size(320, 420);
  for (var first = 0; first < tours.length; first += perSheet) {
    final batch = tours.sublist(
      first,
      math.min(first + perSheet, tours.length),
    );
    final rows = (batch.length / columns).ceil();
    final sheet = Size(columns * panel.width + 16, rows * panel.height + 16);
    final index = first ~/ perSheet + 1;
    testShot('catalogue $part sheet $index', (WidgetTester tester) async {
      await pumpBare(
        tester,
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            children: <Widget>[
              for (final Tour t in batch)
                SizedBox.fromSize(size: panel, child: _TourPanel(t)),
            ],
          ),
        ),
      );
      await shot(tester, 'catalogue_${part}_$index');
    }, size: sheet);
  }
}

/// Declares a screenshot test that draws [spec] large, with every node and
/// edge, to `build/shots/catalogue_<part>_network.png` (with `PG_SHOTS=1`).
void networkSheet(String part, TrailNetworkSpec spec) {
  testShot('catalogue $part network', (WidgetTester tester) async {
    await pumpBare(
      tester,
      Padding(
        padding: const EdgeInsets.all(16),
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(painter: _NetworkPainter(TrailNetwork(spec))),
        ),
      ),
    );
    await shot(tester, 'catalogue_${part}_network');
  }, size: const Size(840, 840));
}

const TextStyle _caption = TextStyle(
  fontFamily: 'Figtree',
  fontSize: 11,
  height: 1.25,
  color: Color(0xFF2B2620),
);
const TextStyle _title = TextStyle(
  fontFamily: 'Figtree',
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: Color(0xFF1C1915),
);

class _TourPanel extends StatelessWidget {
  const _TourPanel(this.tour);

  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final g = RouteGeometry.of(tour.route);
    final s = g.stats;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CustomPaint(painter: _TerrainRoutePainter(tour, g)),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 40,
            child: CustomPaint(size: Size.infinite, painter: _SparkPainter(g)),
          ),
          const SizedBox(height: 2),
          Text(
            tour.id,
            style: _title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${tour.sport.name} · ${tour.route.kind.name} · ${s.distanceKm.toStringAsFixed(1)} km · '
            '${s.minAltM.round()}-${s.maxAltM.round()} m · up ${s.ascentM.round()} m · '
            '${_clock(s.minutesFor(tour.sport))} h · ${tour.route.terrain.look.name}',
            style: _caption,
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

Color _groundColour(TerrainSpec spec, double h, double shade, double forest) {
  final t = h.clamp(0.0, 1.0);
  Color base;
  switch (spec.look) {
    case TerrainLook.lush:
      base = Color.lerp(const Color(0xFFB9D39A), const Color(0xFFE6E0BC), t)!;
    case TerrainLook.dry:
      base = Color.lerp(const Color(0xFFE8D3A6), const Color(0xFFC49A6C), t)!;
    case TerrainLook.alpine:
      base = Color.lerp(const Color(0xFFB7CD98), const Color(0xFFB3ADA4), t)!;
    case TerrainLook.coastal:
      base = Color.lerp(
        const Color(0xFFEBDDB0),
        const Color(0xFFB9D39A),
        math.min(1, t * 2.5),
      )!;
  }
  if (spec.snowline != null && h > spec.snowline!) {
    base = const Color(0xFFF4F6F8);
  }
  base = Color.lerp(base, const Color(0xFF6E9A5E), forest * 0.45)!;
  final light = (shade - 0.5) * 1.1;
  return light >= 0
      ? Color.lerp(base, Colors.white, light.clamp(0.0, 1.0) * 0.6)!
      : Color.lerp(
          base,
          const Color(0xFF3A3328),
          (-light).clamp(0.0, 1.0) * 0.7,
        )!;
}

void _paintTerrain(Canvas canvas, Size size, Terrain terrain, {int n = 100}) {
  final grid = terrain.grid(n: n);
  final spec = terrain.spec;
  final side = grid.side;
  final cell = Size(size.width / grid.n, size.height / grid.n);
  final paint = Paint()..isAntiAlias = false;
  for (var row = 0; row < grid.n; row++) {
    for (var col = 0; col < grid.n; col++) {
      final i = row * side + col;
      final h =
          (grid.heights[i] +
              grid.heights[i + 1] +
              grid.heights[i + side] +
              grid.heights[i + side + 1]) /
          4;
      final shade =
          (grid.shades[i] +
              grid.shades[i + 1] +
              grid.shades[i + side] +
              grid.shades[i + side + 1]) /
          4;
      final forest =
          (grid.forest[i] +
              grid.forest[i + 1] +
              grid.forest[i + side] +
              grid.forest[i + side + 1]) /
          4;
      paint.color = spec.waterLevel > 0 && h < spec.waterLevel
          ? const Color(0xFF8DBBD9)
          : _groundColour(spec, h, shade, forest);
      canvas.drawRect(
        Rect.fromLTWH(
          col * cell.width,
          row * cell.height,
          cell.width + 0.6,
          cell.height + 0.6,
        ),
        paint,
      );
    }
  }
  final contour = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  for (final ContourLine line in terrain.contours()) {
    if (spec.waterLevel > 0 && line.level < spec.waterLevel) continue;
    contour
      ..color = const Color(0xFF7A5A3A)
          .withValues(alpha: line.isIndex ? 0.55 : 0.28)
      ..strokeWidth = line.isIndex ? 1.0 : 0.6;
    final path = Path();
    for (var k = 0; k < line.points.length; k++) {
      final p = Offset(
        line.points[k].dx * size.width,
        line.points[k].dy * size.height,
      );
      if (k == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    if (line.closed) path.close();
    canvas.drawPath(path, contour);
  }
  if (spec.waterLevel > 0) {
    final shore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFF4F87AE);
    for (final ContourLine line in terrain.isoline(spec.waterLevel)) {
      final path = Path()
        ..addPolygon(<Offset>[
          for (final Offset p in line.points)
            Offset(p.dx * size.width, p.dy * size.height),
        ], line.closed);
      canvas.drawPath(path, shore);
    }
  }
}

void _label(
  Canvas canvas,
  Offset at,
  String text, {
  double size = 10,
  Color color = const Color(0xFF1C1915),
}) {
  final style = TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: color,
  );
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final halo = TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: 0.85),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  halo.paint(canvas, at);
  painter.paint(canvas, at);
}

class _TerrainRoutePainter extends CustomPainter {
  _TerrainRoutePainter(this.tour, this.geometry);

  final Tour tour;
  final RouteGeometry geometry;

  @override
  void paint(Canvas canvas, Size size) {
    _paintTerrain(canvas, size, Terrain(tour.route.terrain));
    Offset px(Offset p) => Offset(p.dx * size.width, p.dy * size.height);

    final line = Path()..addPolygon(geometry.points.map(px).toList(), false);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = Colors.white,
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFB5452A),
    );
    for (final Offset c in tour.route.points) {
      canvas.drawCircle(
        px(c),
        2,
        Paint()..color = const Color(0xFF1E4A42).withValues(alpha: 0.6),
      );
    }
    // The end first, so that on a loop or an out-and-back the start ring
    // stays visible on top of it.
    final end = px(geometry.pointAt(1));
    canvas.drawRect(
      Rect.fromCenter(center: end, width: 11, height: 11),
      Paint()..color = const Color(0xFF1C1915),
    );
    final start = px(geometry.pointAt(0));
    canvas.drawCircle(start, 6, Paint()..color = Colors.white);
    canvas.drawCircle(
      start,
      5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF1E4A42),
    );
    for (var i = 0; i < tour.highlights.length; i++) {
      final p = px(geometry.pointAt(tour.highlights[i].at));
      canvas.drawCircle(p, 6.5, Paint()..color = const Color(0xFFF0A428));
      _label(canvas, p + const Offset(-3, -6.5), '${i + 1}', size: 9);
    }
  }

  @override
  bool shouldRepaint(_TerrainRoutePainter oldDelegate) =>
      oldDelegate.tour != tour;
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.geometry);

  final RouteGeometry geometry;

  @override
  void paint(Canvas canvas, Size size) {
    final profile = geometry.profile;
    final lo = geometry.stats.minAltM;
    final hi = math.max(geometry.stats.maxAltM, lo + 1);
    Offset at(ProfilePoint p) => Offset(
      p.t * size.width,
      size.height - (p.alt - lo) / (hi - lo) * (size.height - 4) - 2,
    );
    final fill = Path()..moveTo(0, size.height);
    for (final ProfilePoint p in profile) {
      final o = at(p);
      fill.lineTo(o.dx, o.dy);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF1ECE2),
    );
    canvas.drawPath(
      fill,
      Paint()..color = const Color(0xFFB5452A).withValues(alpha: 0.25),
    );
    final line = Path()..addPolygon(profile.map(at).toList(), false);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFB5452A),
    );
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) =>
      oldDelegate.geometry != geometry;
}

/// One letter per sport for edge labels: H hike, R run, B bike ride, M mountain bike.
String _sportLetter(Sport sport) => switch (sport) {
  Sport.hike => 'H',
  Sport.run => 'R',
  Sport.ride => 'B',
  Sport.mtb => 'M',
};

class _NetworkPainter extends CustomPainter {
  _NetworkPainter(this.network);

  final TrailNetwork network;

  @override
  void paint(Canvas canvas, Size size) {
    final spec = network.spec;
    _paintTerrain(canvas, size, network.terrain, n: 168);
    Offset px(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    for (final TrailEdge e in spec.edges) {
      final points = network.polylineOf(e).map(px).toList();
      final colour = switch (e.wayType) {
        WayType.road => const Color(0xFF3A3328),
        WayType.cycleway => const Color(0xFF2F6FA3),
        WayType.forestTrack => const Color(0xFF6B4A2B),
        WayType.singletrack => const Color(0xFF8A3D7A),
        WayType.stairs => const Color(0xFFB5452A),
        WayType.footpath || WayType.mountainPath => const Color(0xFFB5452A),
      };
      final bikeable = e.sports.contains(Sport.ride);
      canvas.drawPath(
        Path()..addPolygon(points, false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = bikeable ? 3.2 : 2.2
          ..strokeJoin = StrokeJoin.round
          ..color = colour.withValues(alpha: bikeable ? 0.9 : 0.75),
      );
      final mid = points[points.length ~/ 2];
      final km = network.lengthKmOf(e).toStringAsFixed(1);
      final sports = Sport.values
          .where(e.sports.contains)
          .map(_sportLetter)
          .join();
      _label(
        canvas,
        mid + const Offset(4, -6),
        '$km km $sports',
        size: 9,
        color: colour,
      );
    }
    for (final TrailNode node in spec.nodes) {
      final p = px(node.pos);
      canvas.drawCircle(p, 6, Paint()..color = Colors.white);
      canvas.drawCircle(p, 4.5, Paint()..color = const Color(0xFF1E4A42));
      final alt = network.altitudeOf(node.pos).round();
      _label(
        canvas,
        p + const Offset(8, -7),
        '${node.name} ($alt m)',
        size: 11,
      );
    }
    _label(
      canvas,
      const Offset(8, 8),
      '${spec.name} · ${spec.kmPerUnit} km per unit · ${spec.minAlt.round()}-${spec.maxAlt.round()} m · H hike, R run, B ride, M mountain bike',
      size: 12,
    );
  }

  @override
  bool shouldRepaint(_NetworkPainter oldDelegate) =>
      oldDelegate.network != network;
}
