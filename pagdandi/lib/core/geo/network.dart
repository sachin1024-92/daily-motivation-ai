import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:pagdandi/core/geo/polyline.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';

/// A junction, village or sight of a trail network.
class TrailNode {
  const TrailNode({
    required this.id,
    required this.name,
    required this.pos,
    this.kind = HighlightKind.village,
    this.blurb = '',
  });

  final String id;
  final String name;
  final String blurb;

  /// Position in map units.
  final Offset pos;
  final HighlightKind kind;
}

/// A way between two nodes of a trail network. It can be travelled both ways.
class TrailEdge {
  const TrailEdge({
    required this.a,
    required this.b,
    this.via = const <Offset>[],
    required this.surface,
    required this.wayType,
    this.sports = const <Sport>{Sport.hike, Sport.run, Sport.ride, Sport.mtb},
  });

  /// Node ids of the two ends.
  final String a;
  final String b;

  /// Shaping points between [a] and [b], in map units.
  final List<Offset> via;
  final Surface surface;
  final WayType wayType;

  /// The sports allowed on this way.
  final Set<Sport> sports;
}

/// A hardcoded network of trails and roads over a patch of terrain, which
/// the route planner finds its way through.
class TrailNetworkSpec {
  const TrailNetworkSpec({
    required this.name,
    required this.terrain,
    required this.nodes,
    required this.edges,
    required this.kmPerUnit,
    required this.minAlt,
    required this.maxAlt,
  });

  final String name;
  final TerrainSpec terrain;
  final List<TrailNode> nodes;
  final List<TrailEdge> edges;

  /// Kilometres per map unit.
  final double kmPerUnit;

  /// Altitude in metres of normalised height 0.
  final double minAlt;

  /// Altitude in metres of normalised height 1.
  final double maxAlt;
}

/// A route found by [TrailNetwork.plan].
class PlannedPath {
  PlannedPath._({
    required List<TrailNode> nodes,
    required List<TrailEdge> edges,
    required List<bool> forward,
    required this.geometry,
    required Map<Surface, double> surfaces,
    required Map<WayType, double> wayTypes,
    required this.minutes,
  })  : nodes = List<TrailNode>.unmodifiable(nodes),
        edges = List<TrailEdge>.unmodifiable(edges),
        forward = List<bool>.unmodifiable(forward),
        surfaces = Map<Surface, double>.unmodifiable(surfaces),
        wayTypes = Map<WayType, double>.unmodifiable(wayTypes);

  /// Every node passed, in travel order. A round trip ends where it began.
  final List<TrailNode> nodes;

  /// The edges travelled, in order.
  final List<TrailEdge> edges;

  /// For each of [edges], whether it is travelled from its `a` end to its
  /// `b` end.
  final List<bool> forward;

  /// The journey as a measured route.
  final RouteGeometry geometry;

  /// Share of the distance on each surface that occurs. Sums to 1.
  final Map<Surface, double> surfaces;

  /// Share of the distance on each way type that occurs. Sums to 1.
  final Map<WayType, double> wayTypes;

  /// What the planner minimised: estimated minutes, weighted by how much the
  /// sport likes each surface.
  final double minutes;
}

/// A trail network ready for planning: edge polylines, lengths, climbing and
/// fastest paths for each sport.
class TrailNetwork {
  /// The network of [spec]. The same spec instance always gives the same
  /// object.
  factory TrailNetwork(TrailNetworkSpec spec) =>
      _memo[spec] ??= TrailNetwork._(spec);

  TrailNetwork._(this.spec) : terrain = Terrain(spec.terrain) {
    for (int i = 0; i < spec.nodes.length; i++) {
      _index.putIfAbsent(spec.nodes[i].id, () => i);
    }
    _links = List<List<int>>.generate(spec.nodes.length, (_) => <int>[]);
    for (int e = 0; e < spec.edges.length; e++) {
      final TrailEdge edge = spec.edges[e];
      final int? a = _index[edge.a];
      final int? b = _index[edge.b];
      if (a == null || b == null || a == b) continue;
      // A link is an edge index times two, plus one when travelled b to a.
      _links[a].add(2 * e);
      _links[b].add(2 * e + 1);
    }
  }

  static final Expando<TrailNetwork> _memo = Expando<TrailNetwork>('trail network');

  final TrailNetworkSpec spec;

  /// The terrain under the network.
  final Terrain terrain;

  final Map<String, int> _index = <String, int>{};
  late final List<List<int>> _links;

  /// The node with [id]. Throws an [ArgumentError] for an unknown id.
  TrailNode node(String id) {
    final int? i = _index[id];
    if (i == null) throw ArgumentError.value(id, 'id', 'No node with this id in ${spec.name}');
    return spec.nodes[i];
  }

  /// Whether the network has a node with [id].
  bool hasNode(String id) => _index.containsKey(id);

  /// Edges that start or end at the node with [id].
  List<TrailEdge> edgesAt(String id) {
    final int? i = _index[id];
    if (i == null) return const <TrailEdge>[];
    return <TrailEdge>[for (final int link in _links[i]) spec.edges[link >> 1]];
  }

  final Map<TrailEdge, List<Offset>> _polylines = HashMap<TrailEdge, List<Offset>>.identity();
  final Map<TrailEdge, (double, double, double)> _measures =
      HashMap<TrailEdge, (double, double, double)>.identity();

  /// Spacing of edge polylines, in map units.
  static const double _spacing = 1 / 320;

  /// A dense polyline from the edge's `a` node to its `b` node, smoothed
  /// through its shaping points like a route.
  List<Offset> polylineOf(TrailEdge edge) {
    final List<Offset>? cached = _polylines[edge];
    if (cached != null) return cached;
    final Offset from = node(edge.a).pos;
    final Offset to = node(edge.b).pos;
    final List<Offset> control = cleanPoints(<Offset>[from, ...edge.via, to]);
    List<Offset> line;
    if (control.length < 2) {
      line = <Offset>[from, to];
    } else {
      final List<Offset> curve = splineThrough(control, closed: false);
      final double length = arcLengths(curve).last;
      final int segments = (length / _spacing).ceil().clamp(4, 4000);
      line = resampleEven(curve, segments);
      line[0] = from;
      line[line.length - 1] = to;
    }
    return _polylines[edge] = List<Offset>.unmodifiable(line);
  }

  /// Length of [edge] in kilometres.
  double lengthKmOf(TrailEdge edge) => _measure(edge).$1;

  /// Metres climbed and descended along [edge] from its `a` end to its `b`
  /// end. The other way round they swap.
  (double, double) climbOfEdge(TrailEdge edge) {
    final (_, double up, double down) = _measure(edge);
    return (up, down);
  }

  (double, double, double) _measure(TrailEdge edge) {
    final (double, double, double)? cached = _measures[edge];
    if (cached != null) return cached;
    final List<Offset> line = polylineOf(edge);
    final double km = arcLengths(line).last * _kmPerUnit;
    final (double up, double down) = climbOf(<double>[for (final Offset p in line) altitudeOf(p)]);
    return _measures[edge] = (km, up, down);
  }

  double get _kmPerUnit => spec.kmPerUnit.isFinite && spec.kmPerUnit > 0 ? spec.kmPerUnit : 0;

  /// Altitude in metres of any map point: `minAlt` at normalised height 0,
  /// `maxAlt` at 1, held within that range. Water counts as its surface.
  double altitudeOf(Offset point) {
    double h = terrain.surfaceAt(point.dx, point.dy);
    h = h < 0 ? 0 : (h > 1 ? 1 : h);
    final double metres = spec.minAlt + h * (spec.maxAlt - spec.minAlt);
    return metres.isFinite ? metres : 0;
  }

  /// Whether [sport] may use [edge].
  bool allows(TrailEdge edge, Sport sport) => edge.sports.contains(sport);

  /// How much [sport] dislikes [surface]: a factor on the travel time.
  static double surfaceFactor(Sport sport, Surface surface) {
    switch (sport) {
      case Sport.ride:
        if (surface == Surface.asphalt) return 1.0;
        if (surface == Surface.gravel) return 1.6;
        return 1.9;
      case Sport.mtb:
        return surface == Surface.asphalt ? 1.15 : 1.0;
      case Sport.hike:
      case Sport.run:
        return surface == Surface.asphalt ? 1.25 : 1.0;
    }
  }

  /// Weighted minutes for [sport] to travel [edge] from `a` to `b`, or from
  /// `b` to `a` when [reverse] is set: the sport's time estimate for the
  /// distance and the climbing that way, times its [surfaceFactor].
  double costOf(TrailEdge edge, Sport sport, {bool reverse = false}) {
    final (double km, double up, double down) = _measure(edge);
    final int minutes = reverse ? sport.minutesFor(km, down, up) : sport.minutesFor(km, up, down);
    return minutes * surfaceFactor(sport, edge.surface);
  }

  final Map<Sport, Float64List> _costs = <Sport, Float64List>{};

  /// Cost of every link for [sport]; infinite where the sport may not go.
  Float64List _costsFor(Sport sport) {
    return _costs[sport] ??= () {
      final Float64List costs = Float64List(2 * spec.edges.length);
      for (int e = 0; e < spec.edges.length; e++) {
        final TrailEdge edge = spec.edges[e];
        final bool usable = allows(edge, sport) && _index.containsKey(edge.a) && _index.containsKey(edge.b);
        costs[2 * e] = usable ? costOf(edge, sport) : double.infinity;
        costs[2 * e + 1] = usable ? costOf(edge, sport, reverse: true) : double.infinity;
      }
      return costs;
    }();
  }

  /// Fastest links from node [from] to node [to] for [sport], or null.
  List<int>? _fastest(int from, int to, Sport sport) {
    final Float64List costs = _costsFor(sport);
    final int n = spec.nodes.length;
    final Float64List best = Float64List(n)..fillRange(0, n, double.infinity);
    final Int32List via = Int32List(n)..fillRange(0, n, -1);
    final List<bool> done = List<bool>.filled(n, false);
    best[from] = 0;
    while (true) {
      int u = -1;
      for (int i = 0; i < n; i++) {
        if (!done[i] && best[i] < double.infinity && (u < 0 || best[i] < best[u])) u = i;
      }
      if (u < 0) return null;
      if (u == to) break;
      done[u] = true;
      for (final int link in _links[u]) {
        final double cost = costs[link];
        if (cost == double.infinity) continue;
        final TrailEdge edge = spec.edges[link >> 1];
        final int v = _index[link.isEven ? edge.b : edge.a]!;
        if (done[v]) continue;
        final double total = best[u] + cost;
        if (total < best[v]) {
          best[v] = total;
          via[v] = link;
        }
      }
    }
    final List<int> links = <int>[];
    for (int at = to; at != from;) {
      final int link = via[at];
      links.add(link);
      final TrailEdge edge = spec.edges[link >> 1];
      at = _index[link.isEven ? edge.a : edge.b]!;
    }
    return links.reversed.toList();
  }

  final Map<String, PlannedPath?> _plans = <String, PlannedPath?>{};

  /// The fastest way for [sport] through [stops] (node ids) in order, each
  /// leg found separately. With [roundTrip] the path then returns to the
  /// first stop by the fastest way back, which need not be the way out.
  ///
  /// Repeated consecutive stops count once. Returns null when fewer than two
  /// stops remain, a stop is unknown, or a leg cannot be done on edges that
  /// allow [sport].
  PlannedPath? plan(List<String> stops, Sport sport, {bool roundTrip = false}) {
    final List<String> route = <String>[];
    for (final String id in stops) {
      if (route.isEmpty || route.last != id) route.add(id);
    }
    if (roundTrip && route.length > 1 && route.last != route.first) route.add(route.first);
    if (route.length < 2) return null;
    final String key = '${sport.name}|${route.join('\u0000')}';
    if (_plans.containsKey(key)) return _plans[key];

    PlannedPath? result;
    final List<int> links = <int>[];
    bool possible = true;
    for (int i = 0; i + 1 < route.length && possible; i++) {
      final int? from = _index[route[i]];
      final int? to = _index[route[i + 1]];
      final List<int>? leg = from == null || to == null ? null : _fastest(from, to, sport);
      if (leg == null) {
        possible = false;
      } else {
        links.addAll(leg);
      }
    }
    if (possible) result = _assemble(route.first, links, sport);
    if (_plans.length >= 16) _plans.remove(_plans.keys.first);
    _plans[key] = result;
    return result;
  }

  PlannedPath _assemble(String startId, List<int> links, Sport sport) {
    final Float64List costs = _costsFor(sport);
    final List<TrailNode> nodes = <TrailNode>[node(startId)];
    final List<TrailEdge> edges = <TrailEdge>[];
    final List<bool> forward = <bool>[];
    final List<Offset> points = <Offset>[];
    final Map<Surface, double> surfaceKm = <Surface, double>{};
    final Map<WayType, double> wayKm = <WayType, double>{};
    double totalKm = 0;
    double minutes = 0;
    for (final int link in links) {
      final TrailEdge edge = spec.edges[link >> 1];
      final bool ahead = link.isEven;
      final List<Offset> line = polylineOf(edge);
      final Iterable<Offset> along = ahead ? line : line.reversed;
      points.addAll(points.isEmpty ? along : along.skip(1));
      edges.add(edge);
      forward.add(ahead);
      nodes.add(node(ahead ? edge.b : edge.a));
      final double km = lengthKmOf(edge);
      totalKm += km;
      surfaceKm[edge.surface] = (surfaceKm[edge.surface] ?? 0) + km;
      wayKm[edge.wayType] = (wayKm[edge.wayType] ?? 0) + km;
      minutes += costs[link];
    }
    Map<K, double> shares<K>(Map<K, double> km) {
      if (!(totalKm > 0)) {
        final K? first = km.keys.isEmpty ? null : km.keys.first;
        return first == null ? <K, double>{} : <K, double>{first: 1};
      }
      return <K, double>{
        for (final MapEntry<K, double> e in km.entries)
          if (e.value > 0) e.key: e.value / totalKm,
      };
    }

    return PlannedPath._(
      nodes: nodes,
      edges: edges,
      forward: forward,
      geometry: RouteGeometry.fromPolyline(
        points: points,
        kmPerUnit: _kmPerUnit,
        altitudeAt: altitudeOf,
        terrain: spec.terrain,
      ),
      surfaces: shares<Surface>(surfaceKm),
      wayTypes: shares<WayType>(wayKm),
      minutes: minutes,
    );
  }
}
