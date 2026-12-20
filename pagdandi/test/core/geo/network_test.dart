import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/kinds.dart';

const Set<Sport> _onFoot = <Sport>{Sport.hike, Sport.run, Sport.mtb};

/// Two villages joined three ways: a straight trail that road bikes may not
/// use, a road over a northern pass and a gravel track to the south. Stone
/// steps lead on from the far village to a temple, for walkers only. The
/// ground is held at one altitude, so only distance and surface decide.
const TrailNetworkSpec _flat = TrailNetworkSpec(
  name: 'Test valley',
  terrain: TerrainSpec(seed: 404, roughness: 0.3),
  kmPerUnit: 10,
  minAlt: 500,
  maxAlt: 500,
  nodes: <TrailNode>[
    TrailNode(id: 'a', name: 'Amboli', pos: Offset(0.1, 0.5)),
    TrailNode(id: 'c', name: 'Chorla', pos: Offset(0.9, 0.5)),
    TrailNode(id: 'r', name: 'Road pass', pos: Offset(0.5, 0.15), kind: HighlightKind.pass),
    TrailNode(id: 'g', name: 'Gravel pit', pos: Offset(0.5, 0.85)),
    TrailNode(id: 'f', name: 'Temple', pos: Offset(0.9, 0.85), kind: HighlightKind.temple),
    TrailNode(id: 'x', name: 'Island', pos: Offset(0.2, 0.2)),
  ],
  edges: <TrailEdge>[
    TrailEdge(a: 'a', b: 'c', surface: Surface.trail, wayType: WayType.footpath, sports: _onFoot),
    TrailEdge(a: 'a', b: 'r', surface: Surface.asphalt, wayType: WayType.road),
    TrailEdge(a: 'r', b: 'c', surface: Surface.asphalt, wayType: WayType.road),
    TrailEdge(a: 'a', b: 'g', via: <Offset>[Offset(0.25, 0.75)], surface: Surface.gravel, wayType: WayType.forestTrack),
    TrailEdge(a: 'g', b: 'c', surface: Surface.gravel, wayType: WayType.forestTrack),
    TrailEdge(a: 'c', b: 'f', surface: Surface.steps, wayType: WayType.stairs, sports: <Sport>{Sport.hike}),
  ],
);

/// A valley floor and a summit, joined by one trail.
const TrailNetworkSpec _hill = TrailNetworkSpec(
  name: 'Test hill',
  terrain: TerrainSpec(
    seed: 405,
    roughness: 0.2,
    landforms: <Landform>[
      Landform(0.2, 0.5, radius: 0.15, height: -0.6),
      Landform(0.8, 0.5, radius: 0.15, height: 0.9),
    ],
  ),
  kmPerUnit: 8,
  minAlt: 200,
  maxAlt: 1400,
  nodes: <TrailNode>[
    TrailNode(id: 'low', name: 'Valley', pos: Offset(0.2, 0.5)),
    TrailNode(id: 'top', name: 'Summit', pos: Offset(0.8, 0.5), kind: HighlightKind.summit),
  ],
  edges: <TrailEdge>[
    TrailEdge(a: 'low', b: 'top', via: <Offset>[Offset(0.5, 0.42)], surface: Surface.rocky, wayType: WayType.mountainPath),
  ],
);

List<String> _ids(PlannedPath path) => path.nodes.map((TrailNode n) => n.id).toList();

double _sum(Iterable<double> values) => values.fold(0, (double a, double b) => a + b);

/// The cost of the cheapest simple path from [from] to [to] for [sport],
/// found by trying every one, or null if there is none.
double? _cheapest(TrailNetwork net, String from, String to, Sport sport) {
  double? best;
  final Set<String> visited = <String>{from};
  void go(String at, double cost) {
    if (best != null && cost >= best!) return;
    if (at == to) {
      best = cost;
      return;
    }
    for (final TrailEdge e in net.spec.edges) {
      if (e.a == e.b || !e.sports.contains(sport)) continue;
      final bool forward = e.a == at;
      if (!forward && e.b != at) continue;
      final String next = forward ? e.b : e.a;
      if (!visited.add(next)) continue;
      go(next, cost + net.costOf(e, sport, reverse: !forward));
      visited.remove(next);
    }
  }

  go(from, 0);
  return best;
}

double _costOf(TrailNetwork net, PlannedPath path, Sport sport) {
  double cost = 0;
  for (int i = 0; i < path.edges.length; i++) {
    cost += net.costOf(path.edges[i], sport, reverse: !path.forward[i]);
  }
  return cost;
}

void main() {
  final TrailNetwork flat = TrailNetwork(_flat);
  final TrailNetwork hill = TrailNetwork(_hill);

  group('the network', () {
    test('is memoised per spec and knows its nodes', () {
      expect(identical(TrailNetwork(_flat), flat), isTrue);
      expect(flat.spec, same(_flat));
      expect(flat.terrain.spec, same(_flat.terrain));
      expect(flat.node('c').name, 'Chorla');
      expect(() => flat.node('nowhere'), throwsArgumentError);
      expect(flat.hasNode('f'), isTrue);
      expect(flat.edgesAt('c').length, 4);
    });

    test('edge polylines run from a to b through their shaping points', () {
      for (final TrailEdge edge in _flat.edges) {
        final List<Offset> line = flat.polylineOf(edge);
        expect(line.first, flat.node(edge.a).pos);
        expect(line.last, flat.node(edge.b).pos);
        expect(line.length, greaterThan(4));
        expect(identical(flat.polylineOf(edge), line), isTrue);
        double length = 0;
        for (int i = 1; i < line.length; i++) {
          length += (line[i] - line[i - 1]).distance;
        }
        expect(flat.lengthKmOf(edge), closeTo(length * _flat.kmPerUnit, 1e-9));
      }
      final TrailEdge curved = _flat.edges[3];
      final List<Offset> line = flat.polylineOf(curved);
      final double nearest = line.map((Offset p) => (p - curved.via.single).distance).reduce((double a, double b) => a < b ? a : b);
      expect(nearest, lessThan(0.005));
      // A straight edge is as long as the distance between its ends.
      expect(flat.lengthKmOf(_flat.edges[0]), closeTo(8, 1e-9));
    });

    test('altitudes follow the terrain between minAlt and maxAlt', () {
      expect(flat.altitudeOf(const Offset(0.3, 0.3)), 500);
      for (int i = 0; i <= 10; i++) {
        final double a = hill.altitudeOf(Offset(i / 10, 0.5));
        expect(a, inInclusiveRange(200, 1400));
      }
      expect(hill.altitudeOf(const Offset(0.8, 0.5)), greaterThan(hill.altitudeOf(const Offset(0.2, 0.5)) + 600));
    });

    test('sports are allowed only where the edge says so', () {
      expect(flat.allows(_flat.edges[0], Sport.hike), isTrue);
      expect(flat.allows(_flat.edges[0], Sport.ride), isFalse);
      expect(flat.allows(_flat.edges[1], Sport.ride), isTrue);
      expect(flat.allows(_flat.edges[5], Sport.run), isFalse);
    });

    test('going uphill costs more than coming down the same edge', () {
      final TrailEdge edge = _hill.edges.single;
      final (double up, double down) = hill.climbOfEdge(edge);
      expect(up, greaterThan(500));
      expect(up - down, closeTo(hill.altitudeOf(const Offset(0.8, 0.5)) - hill.altitudeOf(const Offset(0.2, 0.5)), 1));
      for (final Sport sport in Sport.values) {
        expect(hill.costOf(edge, sport), greaterThan(hill.costOf(edge, sport, reverse: true)), reason: sport.name);
      }
      final PlannedPath upward = hill.plan(<String>['low', 'top'], Sport.hike)!;
      final PlannedPath downward = hill.plan(<String>['top', 'low'], Sport.hike)!;
      expect(upward.minutes, greaterThan(downward.minutes));
      expect(upward.geometry.stats.ascentM, closeTo(downward.geometry.stats.descentM, 2));
    });

    test('surfaces weigh the cost the way each sport would', () {
      expect(TrailNetwork.surfaceFactor(Sport.ride, Surface.asphalt), 1.0);
      expect(TrailNetwork.surfaceFactor(Sport.ride, Surface.gravel), 1.6);
      expect(TrailNetwork.surfaceFactor(Sport.ride, Surface.trail), 1.9);
      expect(TrailNetwork.surfaceFactor(Sport.mtb, Surface.rocky), 1.0);
      expect(TrailNetwork.surfaceFactor(Sport.mtb, Surface.asphalt), 1.15);
      expect(TrailNetwork.surfaceFactor(Sport.hike, Surface.asphalt), 1.25);
      expect(TrailNetwork.surfaceFactor(Sport.run, Surface.forestRoad), 1.0);
      final TrailEdge road = _flat.edges[1];
      final double km = flat.lengthKmOf(road);
      expect(flat.costOf(road, Sport.hike), Sport.hike.minutesFor(km, 0, 0) * 1.25);
    });
  });

  group('planning', () {
    test('a walker takes the short trail', () {
      final PlannedPath path = flat.plan(<String>['a', 'c'], Sport.hike)!;
      expect(_ids(path), <String>['a', 'c']);
      expect(path.edges.single, same(_flat.edges[0]));
      expect(path.forward, <bool>[true]);
    });

    test('a road bike keeps off the trail it may not use', () {
      final PlannedPath path = flat.plan(<String>['a', 'c'], Sport.ride)!;
      expect(_ids(path), <String>['a', 'r', 'c']);
      expect(path.edges.every((TrailEdge e) => e.sports.contains(Sport.ride)), isTrue);
      expect(path.surfaces, <Surface, double>{Surface.asphalt: 1});
    });

    test('a trail bike takes the trail', () {
      expect(_ids(flat.plan(<String>['a', 'c'], Sport.mtb)!), <String>['a', 'c']);
    });

    test('impossible requests give null', () {
      expect(flat.plan(<String>['c', 'f'], Sport.ride), isNull, reason: 'the steps are for walkers');
      expect(flat.plan(<String>['a', 'x'], Sport.hike), isNull, reason: 'nothing reaches the island');
      expect(flat.plan(<String>['a', 'nowhere'], Sport.hike), isNull);
      expect(flat.plan(<String>['a'], Sport.hike), isNull);
      expect(flat.plan(<String>[], Sport.hike), isNull);
      expect(flat.plan(<String>['a', 'a'], Sport.hike), isNull);
      expect(flat.plan(<String>['a'], Sport.hike, roundTrip: true), isNull);
    });

    test('several stops are visited in order', () {
      final PlannedPath path = flat.plan(<String>['a', 'r', 'f'], Sport.hike)!;
      expect(_ids(path), <String>['a', 'r', 'c', 'f']);
      expect(path.forward, <bool>[true, true, true]);
      expect(path.edges.length, 3);
      // Repeated stops count once.
      expect(_ids(flat.plan(<String>['a', 'a', 'r', 'r', 'f'], Sport.hike)!), _ids(path));
    });

    test('a round trip comes back by the fastest way home', () {
      final PlannedPath trip = flat.plan(<String>['a', 'f'], Sport.hike, roundTrip: true)!;
      expect(trip.nodes.first.id, 'a');
      expect(trip.nodes.last.id, 'a');
      expect(_ids(trip), <String>['a', 'c', 'f', 'c', 'a']);
      expect(trip.forward, <bool>[true, true, false, false]);
      final PlannedPath home = flat.plan(<String>['f', 'a'], Sport.hike)!;
      expect(trip.edges.sublist(2), home.edges);
      expect(trip.geometry.points.first, trip.geometry.points.last);
      expect(trip.geometry.stats.ascentM, closeTo(trip.geometry.stats.descentM, 1));
      // Ending at the start already is a round trip in itself.
      expect(_ids(flat.plan(<String>['a', 'c', 'a'], Sport.ride, roundTrip: true)!), <String>['a', 'r', 'c', 'r', 'a']);
    });

    test('shares of surface and way type cover the whole distance', () {
      for (final (List<String>, Sport, bool) request in <(List<String>, Sport, bool)>[
        (<String>['a', 'c'], Sport.hike, false),
        (<String>['a', 'r', 'f'], Sport.hike, false),
        (<String>['a', 'f'], Sport.hike, true),
        (<String>['g', 'r'], Sport.ride, true),
      ]) {
        final PlannedPath path = flat.plan(request.$1, request.$2, roundTrip: request.$3)!;
        expect(_sum(path.surfaces.values), closeTo(1, 1e-9));
        expect(_sum(path.wayTypes.values), closeTo(1, 1e-9));
        expect(path.surfaces.values.every((double v) => v > 0), isTrue);
        expect(path.surfaces.keys.toSet(), path.edges.map((TrailEdge e) => e.surface).toSet());
        expect(path.wayTypes.keys.toSet(), path.edges.map((TrailEdge e) => e.wayType).toSet());
      }
      final PlannedPath mixed = flat.plan(<String>['a', 'r', 'f'], Sport.hike)!;
      final double road = flat.lengthKmOf(_flat.edges[1]) + flat.lengthKmOf(_flat.edges[2]);
      final double steps = flat.lengthKmOf(_flat.edges[5]);
      expect(mixed.surfaces[Surface.asphalt], closeTo(road / (road + steps), 1e-12));
      expect(mixed.wayTypes[WayType.stairs], closeTo(steps / (road + steps), 1e-12));
    });

    test('the geometry is the joined edges, as long as their sum', () {
      final PlannedPath path = flat.plan(<String>['g', 'r', 'f'], Sport.hike)!;
      final double sum = _sum(path.edges.map(flat.lengthKmOf));
      expect(path.geometry.distanceKm, closeTo(sum, 1e-9));
      expect(path.geometry.stats.distanceKm, closeTo(sum, 1e-9));
      expect(path.geometry.points.first, flat.node('g').pos);
      expect(path.geometry.points.last, flat.node('f').pos);
      for (final TrailNode node in path.nodes) {
        expect(path.geometry.points, contains(node.pos));
      }
      for (int i = 1; i < path.geometry.points.length; i++) {
        expect(path.geometry.points[i], isNot(path.geometry.points[i - 1]), reason: 'no doubled points at the joints');
      }
      expect(path.geometry.terrain, same(_flat.terrain));
      expect(path.geometry.kmPerUnit, _flat.kmPerUnit);
      expect(path.geometry.altitudeOf(const Offset(0.4, 0.4)), 500);
      expect(path.geometry.turns.first.kind, TurnKind.depart);
    });

    test('plans are as cheap as an exhaustive search finds, on random networks', () {
      final math.Random random = math.Random(20261212);
      Offset somewhere() => Offset(0.1 + 0.8 * random.nextDouble(), 0.1 + 0.8 * random.nextDouble());
      for (int round = 0; round < 60; round++) {
        final int n = 4 + random.nextInt(5);
        final List<TrailEdge> edges = <TrailEdge>[];
        for (int e = n + random.nextInt(2 * n); e > 0; e--) {
          final int a = random.nextInt(n);
          final int b = (a + 1 + random.nextInt(n - 1)) % n;
          edges.add(TrailEdge(
            a: 'n$a',
            b: 'n$b',
            via: random.nextBool() ? <Offset>[somewhere()] : const <Offset>[],
            surface: Surface.values[random.nextInt(Surface.values.length)],
            wayType: WayType.values[random.nextInt(WayType.values.length)],
            sports: <Sport>{
              for (final Sport s in Sport.values)
                if (random.nextDouble() < 0.7) s,
            },
          ));
        }
        final TrailNetwork net = TrailNetwork(TrailNetworkSpec(
          name: 'Random $round',
          terrain: TerrainSpec(seed: 7000 + round, roughness: random.nextDouble()),
          nodes: <TrailNode>[
            for (int i = 0; i < n; i++) TrailNode(id: 'n$i', name: 'N$i', pos: somewhere()),
          ],
          edges: edges,
          kmPerUnit: 5 + 20 * random.nextDouble(),
          minAlt: 100,
          maxAlt: 100 + 2000 * random.nextDouble(),
        ));
        for (final Sport sport in Sport.values) {
          for (int q = 0; q < 4; q++) {
            final String from = 'n${random.nextInt(n)}';
            final String to = 'n${random.nextInt(n)}';
            if (from == to) continue;
            final String why = 'round $round, $sport, $from to $to';
            final double? best = _cheapest(net, from, to, sport);
            final PlannedPath? path = net.plan(<String>[from, to], sport);
            if (best == null) {
              expect(path, isNull, reason: why);
              continue;
            }
            expect(path, isNotNull, reason: why);
            expect(_costOf(net, path!, sport), closeTo(best, 1e-9), reason: why);
            expect(path.edges.every((TrailEdge e) => e.sports.contains(sport)), isTrue, reason: why);
            // Each edge runs from the node before it to the node after it.
            for (int i = 0; i < path.edges.length; i++) {
              final TrailEdge e = path.edges[i];
              expect(path.nodes[i].id, path.forward[i] ? e.a : e.b, reason: why);
              expect(path.nodes[i + 1].id, path.forward[i] ? e.b : e.a, reason: why);
            }
            expect(path.geometry.distanceKm, closeTo(_sum(path.edges.map(net.lengthKmOf)), 1e-9), reason: why);
            // A round trip adds the cheapest way back.
            final PlannedPath? trip = net.plan(<String>[from, to], sport, roundTrip: true);
            final double? back = _cheapest(net, to, from, sport);
            if (back == null) {
              expect(trip, isNull, reason: why);
            } else {
              expect(_costOf(net, trip!, sport), closeTo(best + back, 1e-9), reason: why);
              expect(trip.nodes.first.id, from, reason: why);
              expect(trip.nodes.last.id, from, reason: why);
            }
          }
        }
      }
    });

    test('the same request gives the same answer', () {
      final PlannedPath a = flat.plan(<String>['a', 'f'], Sport.hike)!;
      final PlannedPath b = TrailNetwork(_flat).plan(<String>['a', 'f'], Sport.hike)!;
      expect(_ids(a), _ids(b));
      expect(a.geometry.distanceKm, b.geometry.distanceKm);
    });
  });
}
