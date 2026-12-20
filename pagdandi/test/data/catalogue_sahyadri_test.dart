import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/network.dart';
import 'package:pagdandi/data/tours/sahyadri.dart';

import '../support/catalogue_harness.dart';

/// The Sahyadri routes against the catalogue rules, and the planner network
/// that covers the same country.
void main() {
  checkTours(kSahyadriTours, anchorsFor(<String>['sahyadri']));
  printTourTable(kSahyadriTours);

  group('planner network', () {
    final TrailNetworkSpec spec = kPlannerNetwork;
    final TrailNetwork net = TrailNetwork(spec);
    final List<String> ids = <String>[
      for (final TrailNode n in spec.nodes) n.id,
    ];

    TrailEdge edgeBetween(String a, String b) => spec.edges.firstWhere(
      (TrailEdge e) => (e.a == a && e.b == b) || (e.a == b && e.b == a),
    );

    test('ids are unique and every edge joins two known places', () {
      expect(ids.toSet(), hasLength(ids.length));
      for (final TrailEdge e in spec.edges) {
        expect(ids, contains(e.a), reason: '${e.a}-${e.b}');
        expect(ids, contains(e.b), reason: '${e.a}-${e.b}');
        expect(e.a, isNot(e.b));
        expect(e.sports, isNotEmpty);
      }
    });

    test('names and blurbs are drawable and free of figures', () {
      for (final TrailNode n in spec.nodes) {
        for (final String text in <String>[n.name, n.blurb]) {
          expect(text.trim(), isNotEmpty, reason: n.id);
          expect(undrawable(text), isEmpty, reason: '${n.id}: $text');
          expect(RegExp(r'\d').hasMatch(text), isFalse, reason: text);
          expect(text.contains('!'), isFalse, reason: text);
        }
      }
    });

    test('the network is connected', () {
      final Set<String> reached = <String>{ids.first};
      final List<String> todo = <String>[ids.first];
      while (todo.isNotEmpty) {
        for (final TrailEdge e in net.edgesAt(todo.removeLast())) {
          for (final String id in <String>[e.a, e.b]) {
            if (reached.add(id)) todo.add(id);
          }
        }
      }
      expect(reached, ids.toSet());
    });

    test('a hiker can get between any two places', () {
      for (final String a in ids) {
        for (final String b in ids) {
          if (a == b) continue;
          expect(
            net.plan(<String>[a, b], Sport.hike),
            isNotNull,
            reason: '$a to $b',
          );
        }
      }
    });

    test('a road bike gets between any two places joined by tarmac', () {
      // Places joined to each other by asphalt roads a road bike may use.
      final Map<String, Set<String>> road = <String, Set<String>>{
        for (final String id in ids) id: <String>{},
      };
      for (final TrailEdge e in spec.edges) {
        if (e.surface == Surface.asphalt && net.allows(e, Sport.ride)) {
          road[e.a]!.add(e.b);
          road[e.b]!.add(e.a);
        }
      }
      final Set<String> tarmac = <String>{'khadakwasla-dam'};
      final List<String> todo = <String>['khadakwasla-dam'];
      while (todo.isNotEmpty) {
        for (final String next in road[todo.removeLast()]!) {
          if (tarmac.add(next)) todo.add(next);
        }
      }
      expect(tarmac, containsAll(<String>['warje', 'sinhagad', 'panshet-dam']));
      for (final String a in tarmac) {
        for (final String b in tarmac) {
          if (a == b) continue;
          final PlannedPath? path = net.plan(<String>[a, b], Sport.ride);
          expect(path, isNotNull, reason: '$a to $b');
          expect(
            path!.edges.every((TrailEdge e) => e.surface == Surface.asphalt),
            isTrue,
            reason: '$a to $b',
          );
        }
      }
      // Off the tarmac a road bike has nowhere to go.
      for (final String off in ids.where((String id) => !tarmac.contains(id))) {
        expect(
          net.plan(<String>['khadakwasla-dam', off], Sport.ride),
          isNull,
          reason: off,
        );
        expect(
          net.plan(<String>['khadakwasla-dam', off], Sport.mtb),
          isNotNull,
          reason: off,
        );
      }
    });

    test('bikes are kept off the Atkarwadi foot trail', () {
      final TrailEdge trail = edgeBetween('atkarwadi', 'sinhagad');
      expect(net.allows(trail, Sport.hike), isTrue);
      expect(net.allows(trail, Sport.run), isTrue);
      expect(net.allows(trail, Sport.ride), isFalse);
      expect(net.allows(trail, Sport.mtb), isFalse);
      for (final Sport bike in <Sport>[Sport.ride, Sport.mtb]) {
        final PlannedPath path = net.plan(<String>[
          'atkarwadi',
          'sinhagad',
        ], bike)!;
        expect(path.edges, isNot(contains(same(trail))), reason: bike.name);
        expect(
          path.nodes.map((TrailNode n) => n.id),
          contains('donje'),
          reason: bike.name,
        );
      }
      final PlannedPath walk = net.plan(<String>[
        'atkarwadi',
        'sinhagad',
      ], Sport.hike)!;
      expect(walk.edges.single, same(trail));
    });

    test('Sinhagad is the highest place and stands on its summit', () {
      final TrailNode fort = net.node('sinhagad');
      expect(fort.kind, HighlightKind.fort);
      final double top = net.altitudeOf(fort.pos);
      expect(top, inInclusiveRange(1290, 1350));
      for (final TrailNode n in spec.nodes) {
        if (n.id == fort.id) continue;
        expect(net.altitudeOf(n.pos), lessThan(top - 150), reason: n.id);
      }
      // Nothing on the map is meaningfully higher than the fort itself.
      for (int j = 0; j <= 100; j++) {
        for (int i = 0; i <= 100; i++) {
          expect(net.altitudeOf(Offset(i / 100, j / 100)), lessThan(top + 5));
        }
      }
    });

    test('places stand on dry land and ways keep out of the water', () {
      for (final TrailNode n in spec.nodes) {
        expect(net.terrain.isWater(n.pos.dx, n.pos.dy), isFalse, reason: n.id);
      }
      for (final TrailEdge e in spec.edges) {
        final List<Offset> line = net.polylineOf(e);
        final int wet = line
            .where((Offset p) => net.terrain.isWater(p.dx, p.dy))
            .length;
        expect(
          wet,
          lessThanOrEqualTo(line.length ~/ 100),
          reason: '${e.a}-${e.b}',
        );
      }
      // The reservoirs really are there, under the lake shore places.
      expect(
        net.terrain.isWater(0.6, 0.235),
        isTrue,
        reason: 'Khadakwasla lake',
      );
      expect(net.terrain.isWater(0.08, 0.29), isTrue, reason: 'Varasgaon lake');
      expect(net.terrain.isWater(0.08, 0.515), isTrue, reason: 'Panshet lake');
    });

    test('planned distances and climbs make sense', () {
      double straightKm(String a, String b) =>
          (net.node(a).pos - net.node(b).pos).distance * spec.kmPerUnit;

      // Round the lake by road is longer than across the water.
      final PlannedPath lake = net.plan(<String>[
        'khadakwasla-dam',
        'khanapur',
      ], Sport.ride)!;
      expect(
        lake.geometry.distanceKm,
        greaterThan(straightKm('khadakwasla-dam', 'khanapur')),
      );

      // The ghat road winds; the foot trail goes straight up.
      final PlannedPath ghat = net.plan(<String>[
        'donje',
        'sinhagad',
      ], Sport.ride)!;
      final PlannedPath trail = net.plan(<String>[
        'atkarwadi',
        'sinhagad',
      ], Sport.hike)!;
      expect(
        ghat.geometry.distanceKm,
        greaterThan(trail.geometry.distanceKm * 1.5),
      );
      expect(
        ghat.geometry.distanceKm,
        greaterThan(straightKm('donje', 'sinhagad')),
      );
      expect(ghat.geometry.stats.ascentM, greaterThan(500));
      expect(trail.geometry.stats.ascentM, greaterThan(400));

      // The ridge walk from Katraj ends high on the fort.
      final PlannedPath ridge = net.plan(<String>[
        'katraj-tunnel',
        'sinhagad',
      ], Sport.hike)!;
      expect(ridge.nodes.map((TrailNode n) => n.id), contains('ridge-saddle'));
      expect(ridge.geometry.distanceKm, inInclusiveRange(8, 16));
      expect(
        ridge.geometry.stats.maxAltM,
        closeTo(net.altitudeOf(net.node('sinhagad').pos), 2),
      );

      // Every way is a few kilometres long, never a stub or a marathon.
      for (final TrailEdge e in spec.edges) {
        expect(
          net.lengthKmOf(e),
          inInclusiveRange(2, 16),
          reason: '${e.a}-${e.b}',
        );
        expect(
          net.lengthKmOf(e),
          greaterThanOrEqualTo(straightKm(e.a, e.b) - 1e-6),
        );
      }
    });
  });
}
