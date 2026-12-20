import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/collections.dart';
import 'package:pagdandi/data/offline_maps.dart';
import 'package:pagdandi/data/people.dart';
import 'package:pagdandi/data/regions.dart';
import 'package:pagdandi/data/tours.dart';

import '../support/catalogue_harness.dart';

/// Rules that tie the whole catalogue together: the gathered route list,
/// regions, collections, offline maps and the people routes point to.
/// Each region's own routes are checked in detail by its own test.
void main() {
  final Set<String> tourIds = <String>{for (final Tour t in kTours) t.id};
  final Set<String> regionIds = <String>{for (final Region r in kRegions) r.id};
  final Set<String> personIds = <String>{for (final Person p in kPeople) p.id};

  group('routes', () {
    test('kTours is exactly the anchored routes, in catalogue order', () {
      expect(
        kTours.map((Tour t) => t.id).toList(),
        kTourAnchors.map((TourAnchor a) => a.id).toList(),
      );
    });

    test('every route keeps the sport, region and kind of its anchor', () {
      final Map<String, TourAnchor> anchors = <String, TourAnchor>{
        for (final TourAnchor a in kTourAnchors) a.id: a,
      };
      for (final Tour t in kTours) {
        final TourAnchor? a = anchors[t.id];
        expect(a, isNotNull, reason: '${t.id} is not in the anchor table');
        if (a == null) continue;
        expect(t.sport, a.sport, reason: t.id);
        expect(t.regionId, a.regionId, reason: t.id);
        expect(t.route.kind, a.kind, reason: t.id);
      }
    });

    test('every region and author resolves', () {
      for (final Tour t in kTours) {
        expect(regionIds, contains(t.regionId), reason: t.id);
        expect(personIds, contains(t.authorId), reason: t.id);
      }
    });

    test('highlight ids are unique across the catalogue', () {
      final List<String> ids = <String>[
        for (final Tour t in kTours)
          for (final Highlight h in t.highlights) h.id,
      ];
      final Set<String> seen = <String>{};
      final List<String> twice = <String>[
        for (final String id in ids)
          if (!seen.add(id)) id,
      ];
      expect(twice, isEmpty);
    });

    test('no two routes share a terrain', () {
      final Map<int, String> bySeed = <int, String>{};
      for (final Tour t in kTours) {
        final String? other = bySeed[t.route.terrain.seed];
        expect(
          other,
          isNull,
          reason: '${t.id} and $other use terrain seed ${t.route.terrain.seed}',
        );
        bySeed[t.route.terrain.seed] = t.id;
      }
    });
  });

  group('regions and offline maps', () {
    test('the regions are the seven of the catalogue, in order', () {
      expect(kRegions.map((Region r) => r.id).toList(), kRegionIds);
    });

    test('every region has routes', () {
      for (final Region r in kRegions) {
        expect(
          kTours.where((Tour t) => t.regionId == r.id),
          isNotEmpty,
          reason: r.id,
        );
      }
    });

    test('offline maps cover the same regions, once each', () {
      expect(
        kOfflineMaps.map((OfflineMap m) => m.regionId).toList(),
        kRegionIds,
      );
      for (final OfflineMap m in kOfflineMaps) {
        expect(m.sizeMb, inInclusiveRange(10, 500), reason: m.regionId);
      }
    });
  });

  group('collections', () {
    test('there are six, with unique ids', () {
      expect(kCollections, hasLength(6));
      expect(
        kCollections.map((Collection c) => c.id).toSet(),
        hasLength(kCollections.length),
      );
    });

    for (final Collection c in kCollections) {
      test('${c.id} holds three to six existing routes, each once', () {
        expect(c.tourIds.length, inInclusiveRange(3, 6));
        expect(c.tourIds.toSet(), hasLength(c.tourIds.length));
        for (final String id in c.tourIds) {
          expect(tourIds, contains(id), reason: '${c.id} lists $id');
        }
      });
    }
  });

  test('every string can be drawn by the bundled fonts', () {
    final Map<String, String> texts = <String, String>{
      for (final Tour t in kTours)
        ...tourTexts(t).map(
          (String label, String text) =>
              MapEntry<String, String>('${t.id} $label', text),
        ),
      for (final Region r in kRegions) ...<String, String>{
        'region ${r.id} name': r.name,
        'region ${r.id} area': r.area,
        'region ${r.id} blurb': r.blurb,
      },
      for (final Collection c in kCollections) ...<String, String>{
        'collection ${c.id} title': c.title,
        'collection ${c.id} subtitle': c.subtitle,
        'collection ${c.id} blurb': c.blurb,
      },
    };
    texts.forEach((String label, String text) {
      expect(text.trim(), isNotEmpty, reason: label);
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
}
