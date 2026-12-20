import 'dart:collection';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/map/ground_layer.dart';
import 'package:pagdandi/widgets/map/map_camera.dart';
import 'package:pagdandi/widgets/map/map_data.dart';
import 'package:pagdandi/widgets/map/map_pins.dart';
import 'package:pagdandi/widgets/map/map_routes.dart';
import 'package:pagdandi/widgets/map/map_style.dart';

export 'package:pagdandi/widgets/map/map_data.dart';

/// A route drawn on a [TopoMap].
@immutable
class MapRoute {
  const MapRoute(this.geometry, {this.progress, this.muted = false});

  final RouteGeometry geometry;

  /// 0..1: the part already travelled is drawn in the "done" colour.
  final double? progress;

  /// Thin and pale: an alternative, or a route shown for context.
  final bool muted;

  @override
  bool operator ==(Object other) =>
      other is MapRoute &&
      identical(other.geometry, geometry) &&
      other.progress == progress &&
      other.muted == muted;

  @override
  int get hashCode => Object.hash(identityHashCode(geometry), progress, muted);
}

/// Moves the camera of a [TopoMap] from outside (zoom buttons, "show the
/// whole route") and converts between map units and the map's pixels.
///
/// Notifies its listeners when the camera comes to rest and when the zoom
/// reaches or leaves a limit.
class TopoMapController extends ChangeNotifier {
  /// Smallest zoom, relative to the initial framing.
  static const double minZoom = 0.8;

  /// Largest zoom, relative to the initial framing.
  static const double maxZoom = 8;

  _TopoMapState? _map;

  /// Scale relative to the initial framing: 1 at first, 2 after zooming in
  /// once.
  double get zoom => _map?._zoom ?? 1;

  bool get canZoomIn => zoom < maxZoom * 0.999;

  bool get canZoomOut => zoom > minZoom * 1.001;

  /// The map point at the centre of the padded area, or null before the map
  /// is laid out.
  Offset? get center => _map?._scene.view?.center;

  /// The part of the map the whole box shows, in map units.
  Rect? get visibleRegion => _map?._visible;

  /// Zooms in twofold about the centre of the padded area, animated.
  void zoomIn() => _map?._zoomBy(2);

  /// Zooms out twofold about the centre of the padded area, animated.
  void zoomOut() => _map?._zoomBy(0.5);

  /// Animates the camera to frame [region], given in map units.
  void fit(Rect region) => _map?._flyToRegion(region);

  /// Animates back to the initial framing.
  void reset() => _map?._flyHome();

  /// Where map point [point] is drawn, in the map's local pixels, or null
  /// before the map is laid out.
  Offset? toScreen(Offset point) => _map?._toScreen(point);

  /// The map point under the local pixel [local].
  Offset? toMap(Offset local) => _map?._toMap(local);

  void _changed() => notifyListeners();
}

/// A procedurally drawn topographic map: relief-shaded ground, water,
/// contours, trails, routes, pins and labels.
///
/// The ground is recorded once into a picture for the visible region and
/// transformed while the camera moves; it is redrawn only when the camera
/// settles somewhere the picture no longer covers sharply. Routes, the
/// marker and pins are cheap overlays repainted on their own.
class TopoMap extends StatefulWidget {
  const TopoMap({
    super.key,
    required this.terrain,
    this.routes = const <MapRoute>[],
    this.trails = const <MapTrail>[],
    this.pins = const <MapPin>[],
    this.focus,
    this.padding = const EdgeInsets.all(24),
    this.interactive = false,
    this.controller,
    this.follow,
    this.marker,
    this.onTapPin,
    this.onTapMap,
    this.kmPerUnit,
    this.showAttribution = true,
    this.showScale = false,
    this.detail = MapDetail.full,
    this.semanticLabel,
    this.altitudeRange,
  });

  final TerrainSpec terrain;
  final List<MapRoute> routes;
  final List<MapTrail> trails;
  final List<MapPin> pins;

  /// Map-unit region framed at first. Defaults to the bounds of the routes,
  /// else of the pins, with a margin, else the unit square.
  final Rect? focus;

  /// Margins in pixels that the framed content stays clear of: app bars and
  /// sheets laid over the map.
  final EdgeInsets padding;

  /// One-finger pan, pinch zoom and double-tap zoom. When false the map
  /// ignores gestures, so a parent list can scroll and a parent card can
  /// take taps.
  ///
  /// Inside a vertical scroll view the scroll view claims vertical drags
  /// first, so there the map pans only sideways. A map that must pan freely
  /// wants a screen of its own.
  final bool interactive;

  final TopoMapController? controller;

  /// When set, the camera glides to keep this map point centred.
  final Offset? follow;

  /// 0..1 along `routes.first`: a highlighted dot there, driven by scrubbing
  /// the elevation chart. When `routes.first` is muted, the dot follows the
  /// first route that is not.
  final double? marker;

  final ValueChanged<MapPin>? onTapPin;

  /// Receives the tapped position in map units.
  final ValueChanged<Offset>? onTapMap;

  /// Scale for the scale bar. Without it the scale bar uses the scale of the
  /// route [marker] follows.
  final double? kmPerUnit;

  /// The small "Illustrative map · not for navigation" tag.
  final bool showAttribution;

  /// A scale bar in the user's units.
  final bool showScale;

  final MapDetail detail;
  final String? semanticLabel;

  /// Altitudes in metres of normalised heights 0 and 1, such as a trail
  /// network's minAlt and maxAlt, for contour levels and labels when no
  /// route gives a vertical scale.
  final RangeValues? altitudeRange;

  /// How many static layers have been drawn from scratch so far, for tests
  /// that check that overlays update without redrawing the ground.
  @visibleForTesting
  static int get debugLayerBuilds => GroundLayer.debugBuilds;

  @override
  State<TopoMap> createState() => _TopoMapState();
}

/// What the painters read: the frame, the camera and the static layers.
/// Changes made outside a build notify the painters directly.
class _Scene extends ChangeNotifier {
  MapFrame? frame;
  MapView? view;
  GroundLayer? _detail;
  GroundLayer? _backdrop;

  /// The layer drawn for the current view.
  GroundLayer? get detail => _detail;
  set detail(GroundLayer? layer) => _detail = _swap(_detail, layer);

  /// A coarse layer over the whole reachable map, shown where the camera
  /// has outrun [detail].
  GroundLayer? get backdrop => _backdrop;
  set backdrop(GroundLayer? layer) => _backdrop = _swap(_backdrop, layer);

  /// Holds [next] and lets go of [previous], in that order, so that handing
  /// the scene the layer it already has keeps it alive.
  static GroundLayer? _swap(GroundLayer? previous, GroundLayer? next) {
    if (identical(previous, next)) return next;
    next?.retain();
    previous?.release();
    return next;
  }

  /// Bumped on every change, so painters made in a build can tell whether
  /// they need to repaint.
  int version = 0;

  void touch() => version++;

  void changed() {
    version++;
    notifyListeners();
  }

  @override
  void dispose() {
    detail = null;
    backdrop = null;
    super.dispose();
  }
}

/// An animated camera move. With a pivot, that map point stays under the
/// same pixel all the way, which is what zooming about a finger needs.
class _Flight {
  _Flight(this.from, this.to, this.seconds, {this.pivot, this.pivotLocal});

  final MapView from;
  final MapView to;
  final double seconds;
  final Offset? pivot;
  final Offset? pivotLocal;
  double elapsed = 0;

  MapView at(double t, MapFrame frame) {
    final double scale = from.scale * math.pow(to.scale / from.scale, t);
    final Offset? p = pivot;
    final Offset? local = pivotLocal;
    if (p != null && local != null) {
      return MapView(p - (local - frame.anchor) / scale, scale);
    }
    return MapView(Offset.lerp(from.center, to.center, t)!, scale);
  }
}

class _TopoMapState extends State<TopoMap> with TickerProviderStateMixin {
  final _Scene _scene = _Scene();
  final PinArtist _pinArtist = PinArtist();
  late final Ticker _ticker = createTicker(_tick);
  AnimationController? _pulse;
  Timer? _settleTimer;
  Timer? _followTimer;

  // Read from the context in build.
  PgColors _colors = PgColors.light;
  PgColors _ground = PgColors.light;
  MapStyle _style = MapStyle.of(PgColors.light);
  UnitSystem _units = UnitSystem.metric;
  double _textScale = 1;
  bool _reduceMotion = false;

  // Derived from the widget.
  late Terrain _terrain;
  late Rect _focus;
  late Rect _bounds;
  HeightScale? _heights;
  List<List<Offset>> _avoid = const <List<Offset>>[];
  List<List<Offset>> _routeLines = const <List<Offset>>[];
  List<List<Offset>> _trailLines = const <List<Offset>>[];
  List<Offset> _marks = const <Offset>[];
  List<RouteInk> _inks = const <RouteInk>[];
  List<MapPin> _pinOrder = const <MapPin>[];

  // Camera.
  MapView? _home;
  bool _custom = false;
  bool _gesturing = false;
  double _gestureScale = 1;
  Offset _velocity = Offset.zero;
  _Flight? _flight;
  Duration _lastTick = Duration.zero;
  bool _followPaused = false;
  Offset? _doubleTapAt;
  bool _caught = false;
  bool _wasAtMin = false;
  bool _wasAtMax = false;

  static const Duration _settleDelay = Duration(milliseconds: 140);
  static const Duration _followResume = Duration(milliseconds: 2500);

  /// Coarse ground for the rare moments the camera outruns the detailed
  /// layer.
  static const GroundLook _backdropLook = GroundLook(
    cellPx: 12,
    contourPx: 9,
    contourWidth: 0.6,
    indexWidth: 1.1,
    shoreWidth: 1.2,
    trailWidth: 1,
  );

  /// Cheap ground for card maps drawn with [MapDetail.thumb]: fewer
  /// contours, but cells fine enough that the relief stays crisp on a card.
  static const GroundLook _cheapLook = GroundLook(
    cellPx: 7,
    contourPx: 15,
    contourWidth: 0.55,
    indexWidth: 0.95,
    shoreWidth: 1.1,
    trailWidth: 0.8,
    minLevels: 3,
  );

  MapFrame? get _frame => _scene.frame;
  MapView? get _view => _scene.view;

  double get _zoom {
    final MapView? v = _view;
    final MapView? h = _home;
    return v == null || h == null ? 1 : v.scale / h.scale;
  }

  Rect? get _visible {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    return f == null || v == null ? null : f.visible(v);
  }

  bool get _moving =>
      _gesturing || _flight != null || _velocity != Offset.zero;

  Offset? _toScreen(Offset point) {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    return f == null || v == null ? null : f.toScreen(v, point);
  }

  Offset? _toMap(Offset local) {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    return f == null || v == null ? null : f.toMap(v, local);
  }

  // --------------------------------------------------------------- lifecycle

  @override
  void initState() {
    super.initState();
    _derive(null);
    widget.controller?._map = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncPulse();
  }

  @override
  void didUpdateWidget(TopoMap old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, widget.controller)) {
      if (old.controller?._map == this) old.controller!._map = null;
      widget.controller?._map = this;
    }
    if (!identical(old.terrain, widget.terrain)) {
      _custom = false;
      _flight = null;
      _velocity = Offset.zero;
    }
    if (_gesturing && old.interactive && !widget.interactive) {
      // The recogniser went with the gesture detector and will never report
      // the end of the gesture it was following; left set, the flag would
      // block redrawing at rest and every controller move for good.
      _gesturing = false;
      _scheduleSettle();
      _resumeFollowLater();
    }
    _derive(old);
    if (widget.follow != old.follow) {
      if (widget.follow == null) {
        _followPaused = false;
        _followTimer?.cancel();
      } else if (!_followPaused) {
        _run();
      }
    }
    _syncPulse();
  }

  @override
  void dispose() {
    if (widget.controller?._map == this) widget.controller!._map = null;
    _settleTimer?.cancel();
    _followTimer?.cancel();
    _ticker.dispose();
    _pulse?.dispose();
    _pinArtist.dispose();
    _scene.dispose();
    super.dispose();
  }

  void _derive(TopoMap? old) {
    final TopoMap w = widget;
    if (old == null || !identical(old.terrain, w.terrain)) {
      _terrain = Terrain(w.terrain);
    }
    if (old == null || !listEquals(old.routes, w.routes)) {
      _inks = <RouteInk>[
        for (final MapRoute r in w.routes)
          RouteInk(
            r.geometry.points,
            done: r.progress == null || r.muted
                ? null
                : r.geometry.pointsUpTo(r.progress!),
            muted: r.muted,
          ),
      ];
      _avoid = <List<Offset>>[
        for (final MapRoute r in w.routes) r.geometry.points,
      ];
      // Kept while only progress changes, so that the travelled part
      // moving on does not make the pins lay their labels out again. Muted
      // routes count too: a label on a pale line is still a label on a line.
      final List<List<Offset>> lines = <List<Offset>>[
        for (final MapRoute r in w.routes) r.geometry.points,
      ];
      if (!_sameLines(lines, _routeLines)) _routeLines = lines;
    }
    if (old == null || !listEquals(old.trails, w.trails)) {
      _trailLines = <List<Offset>>[for (final MapTrail t in w.trails) t.points];
    }
    if (old == null || !listEquals(old.pins, w.pins)) {
      // A pin with no usable position is left out altogether: it cannot be
      // drawn or tapped, and as a NaN it would never compare equal, making
      // the ground look out of date on every frame.
      final List<MapPin> usable = <MapPin>[
        for (final MapPin p in w.pins)
          if (p.position.isFinite) p,
      ];
      _pinOrder = PinArtist.drawOrder(usable);
      final List<Offset> marks = <Offset>[
        for (final MapPin p in usable)
          if (p.kind != MapPinKind.user && (p.label?.isNotEmpty ?? false))
            p.position,
      ];
      // Selecting a pin changes the list but not where labels are, and must
      // not redraw the ground.
      if (!listEquals(marks, _marks)) _marks = marks;
    }
    _heights = _verticalScale(w);
    _focus = MapFrame.solid(w.focus ?? _defaultFocus(w));
    Rect bounds = Terrain.unit.inflate(0.3).expandToInclude(_focus.inflate(0.1));
    final Offset? follow = w.follow;
    if (follow != null && follow.isFinite) {
      bounds = bounds.expandToInclude(Rect.fromCircle(center: follow, radius: 0.1));
    }
    _bounds = bounds;
  }

  /// The route the map is about: the first that is not muted, or simply the
  /// first when all are. The marker and the scale bar follow it, so a muted
  /// alternative listed before it cannot take them over.
  static MapRoute? _mainRoute(List<MapRoute> routes) {
    for (final MapRoute r in routes) {
      if (!r.muted) return r;
    }
    return routes.isEmpty ? null : routes.first;
  }

  static bool _sameLines(List<List<Offset>> a, List<List<Offset>> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  static Rect _defaultFocus(TopoMap w) {
    Rect? box;
    for (final MapRoute r in w.routes) {
      if (r.geometry.points.isEmpty) continue;
      final Rect b = r.geometry.bounds;
      box = box == null ? b : box.expandToInclude(b);
    }
    if (box != null) {
      return box.inflate(math.max(box.longestSide * 0.05, 0.01));
    }
    if (w.pins.isNotEmpty) {
      Rect b = Rect.fromCircle(center: w.pins.first.position, radius: 0);
      for (final MapPin p in w.pins) {
        b = b.expandToInclude(Rect.fromCircle(center: p.position, radius: 0));
      }
      return b.inflate(math.max(b.longestSide * 0.12, 0.04));
    }
    return Terrain.unit;
  }

  static HeightScale? _verticalScale(TopoMap w) {
    for (final MapRoute r in w.routes) {
      if (r.muted) continue;
      final HeightScale? s = routeHeightScale(r.geometry);
      if (s != null) return s;
    }
    final RangeValues? range = w.altitudeRange;
    if (range != null) {
      final HeightScale s = HeightScale(range.start, range.end - range.start);
      if (s.usable) return s;
    }
    return null;
  }

  void _syncPulse() {
    final bool want = !_reduceMotion &&
        _pinOrder.any((MapPin p) => p.kind == MapPinKind.user);
    if (want) {
      final AnimationController pulse = _pulse ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      );
      if (!pulse.isAnimating) pulse.repeat();
    } else {
      _pulse?.stop();
    }
  }

  // ------------------------------------------------------------------ layers

  GroundLook _lookFor(double scale) {
    final Size size = _frame?.size ?? Size.zero;
    final double side = size.shortestSide;
    if (widget.detail == MapDetail.thumb) {
      return side < 120 ? GroundLook.thumb : _cheapLook;
    }
    final GroundLook base = side >= 300 ? GroundLook.full : GroundLook.card;
    final MapView? home = _home;
    // Altitudes are worth reading once the map shows a small area: when
    // zoomed in, when following someone, or when the framing is already
    // close. Overviews stay calm without them.
    final bool close = home != null &&
        (scale >= home.scale * 1.3 ||
            widget.follow != null ||
            size.width / scale <= 0.25);
    return base.withLabels(side >= 200 && close);
  }

  GroundSpec _spec(
    Rect region,
    double scale,
    GroundLook look, {
    bool backdrop = false,
    List<Rect> hidden = const <Rect>[],
  }) =>
      GroundSpec(
        terrain: _terrain,
        style: _style,
        region: region,
        scale: scale,
        look: look,
        heights: _heights,
        units: _units,
        trails: widget.trails,
        avoid: backdrop ? const <List<Offset>>[] : _avoid,
        marks: backdrop ? const <Offset>[] : _marks,
        textScale: _textScale,
        hidden: hidden,
      );

  /// Whether [layer] was drawn from the current inputs, wherever it is and
  /// wherever the padding was: a pan is not a reason to redraw.
  bool _current(GroundLayer layer, {bool backdrop = false}) =>
      _spec(
        layer.region,
        layer.scale,
        layer.spec.look,
        backdrop: backdrop,
        hidden: layer.spec.hidden,
      ) ==
      layer.spec;

  /// Whether [s] was drawn in the colours, units, trails and text size the
  /// map has now.
  bool _sameInk(GroundSpec s) =>
      identical(s.style, _style) &&
      s.units == _units &&
      s.textScale == _textScale &&
      listEquals(s.trails, widget.trails);

  /// Whether the detailed layer should be redrawn for the camera as it is.
  bool _stale(GroundLayer layer, Rect visible, double scale) {
    if (!_current(layer)) return true;
    if (layer.spec.look != _lookFor(scale)) return true;
    if (!layer.covers(visible)) return true;
    final double k = scale / layer.scale;
    return k < 0.86 || k > 1.16;
  }

  GroundLayer _buildDetail(Rect visible, double scale, List<Rect> hidden) {
    final double margin = widget.follow != null
        ? 0.25
        : (!widget.interactive ? 0 : (_scene.detail == null ? 0.06 : 0.16));
    final Rect region = Rect.fromLTRB(
      visible.left - visible.width * margin,
      visible.top - visible.height * margin,
      visible.right + visible.width * margin,
      visible.bottom + visible.height * margin,
    );
    return GroundLayer(
      _spec(region, scale, _lookFor(scale), hidden: hidden),
    );
  }

  /// Redraws the detailed layer when it is stale (or [force]), returning
  /// whether it did. Notifies the painters unless called during a build.
  bool _refreshDetail({bool force = false, bool notify = true}) {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    if (f == null || v == null) return false;
    final Rect visible = f.visible(v);
    final GroundLayer? layer = _scene.detail;
    if (!force && layer != null && !_stale(layer, visible, v.scale)) {
      return false;
    }
    _scene.detail = _buildDetail(visible, v.scale, _covered(f, v));
    notify ? _scene.changed() : _scene.touch();
    return true;
  }

  /// The strips of the map under the padding, in map units: where app bars
  /// and sheets sit over it right now. Margins beyond the box are left out,
  /// so ground the camera may pan to keeps its labels.
  static List<Rect> _covered(MapFrame f, MapView v) {
    final Rect open = f.padded;
    final Rect box = Offset.zero & f.size;
    final List<Rect> strips = <Rect>[
      Rect.fromLTRB(box.left, box.top, box.right, open.top),
      Rect.fromLTRB(box.left, open.bottom, box.right, box.bottom),
      Rect.fromLTRB(box.left, open.top, open.left, open.bottom),
      Rect.fromLTRB(open.right, open.top, box.right, open.bottom),
    ];
    return <Rect>[
      for (final Rect strip in strips)
        if (strip.width > 0.5 && strip.height > 0.5)
          Rect.fromPoints(f.toMap(v, strip.topLeft), f.toMap(v, strip.bottomRight)),
    ];
  }

  /// Whether the static layers have ground for all of [visible].
  bool _grounded(Rect visible) =>
      (_scene.detail?.covers(visible) ?? false) ||
      (_scene.backdrop?.covers(visible) ?? false);

  /// Builds the coarse layer under the detailed one, once, the first time
  /// the camera can move.
  void _ensureBackdrop() {
    final MapFrame? f = _frame;
    final MapView? home = _home;
    if (f == null || home == null) return;
    // All the box can show with the camera anywhere it may go: the centre
    // stays inside the bounds, and at the smallest zoom the box reaches
    // this far from it on each side, further below than above when a
    // sheet deepens the bottom padding.
    final double s = home.scale * TopoMapController.minZoom;
    final Offset a = f.anchor;
    final Rect reach = Rect.fromLTRB(
      _bounds.left - a.dx / s,
      _bounds.top - a.dy / s,
      _bounds.right + (f.size.width - a.dx) / s,
      _bounds.bottom + (f.size.height - a.dy) / s,
    );
    final GroundLayer? existing = _scene.backdrop;
    if (existing != null &&
        _current(existing, backdrop: true) &&
        existing.covers(reach)) {
      return;
    }
    // A little more, so that a sheet moving the padding a little does not
    // call for a new one.
    final Rect region = reach.inflate(reach.longestSide * 0.05);
    final double scale = math.min(home.scale, 1500 / region.longestSide);
    _scene.backdrop = GroundLayer(
      _spec(region, scale, _backdropLook, backdrop: true),
    );
    _scene.changed();
  }

  // ------------------------------------------------------------------ camera

  MapView _initialView(MapView home) {
    final Offset? follow = widget.follow;
    return follow != null && follow.isFinite ? MapView(follow, home.scale) : home;
  }

  MapView _clamp(MapView v) {
    final MapView? home = _home;
    double scale = v.scale;
    if (home != null) {
      scale = scale.clamp(
        home.scale * TopoMapController.minZoom,
        home.scale * TopoMapController.maxZoom,
      );
    }
    final Offset c = Offset(
      v.center.dx.clamp(_bounds.left, _bounds.right),
      v.center.dy.clamp(_bounds.top, _bounds.bottom),
    );
    return MapView(c, scale);
  }

  void _setView(MapView v) {
    if (v == _view) return;
    _scene.view = v;
    _scene.changed();
    final bool atMin = _zoom <= TopoMapController.minZoom * 1.001;
    final bool atMax = _zoom >= TopoMapController.maxZoom * 0.999;
    if (atMin != _wasAtMin || atMax != _wasAtMax) {
      _wasAtMin = atMin;
      _wasAtMax = atMax;
      widget.controller?._changed();
    }
  }

  void _run() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _scheduleSettle() {
    _settleTimer?.cancel();
    _settleTimer = Timer(_settleDelay, _settle);
  }

  void _settle() {
    _settleTimer = null;
    if (!mounted || _moving) return;
    if (widget.interactive) _ensureBackdrop();
    _refreshDetail();
    widget.controller?._changed();
    // A rebuild gives the pins fresh semantics for where they now are.
    setState(() {});
  }

  void _tick(Duration elapsed) {
    final double raw = (elapsed - _lastTick).inMicroseconds / 1e6;
    // Momentum and gliding are integrated in small steps so a stalled frame
    // cannot throw the camera; a flight runs on the clock so it lands on time.
    final double dt = math.min(0.05, raw);
    _lastTick = elapsed;
    final MapFrame? f = _frame;
    final MapView? v = _view;
    if (f == null || v == null) {
      _ticker.stop();
      return;
    }
    bool active = false;
    MapView next = v;
    final _Flight? flight = _flight;
    if (flight != null) {
      flight.elapsed += raw;
      final double t = flight.seconds > 0
          ? (flight.elapsed / flight.seconds).clamp(0.0, 1.0)
          : 1.0;
      if (t >= 1) {
        next = flight.to;
        _flight = null;
      } else {
        next = flight.at(Mo.ease.transform(t), f);
        active = true;
      }
    } else if (_velocity != Offset.zero) {
      next = MapView(v.center - _velocity * dt / v.scale, v.scale);
      _velocity *= math.exp(-4.2 * dt);
      if (_velocity.distance < 18) {
        _velocity = Offset.zero;
      } else {
        active = true;
      }
    }
    final Offset? follow = widget.follow;
    if (follow != null &&
        follow.isFinite &&
        !_followPaused &&
        !_gesturing &&
        _flight == null) {
      final Offset gap = follow - next.center;
      if (!_reduceMotion && gap.distance * next.scale > 0.3) {
        final double k = 1 - math.exp(-dt / 0.28);
        next = MapView(next.center + gap * k, next.scale);
        active = true;
      } else {
        next = MapView(follow, next.scale);
      }
    }
    final MapView clamped = _clamp(next);
    if (clamped.center.dx != next.center.dx) {
      _velocity = Offset(0, _velocity.dy);
    }
    if (clamped.center.dy != next.center.dy) {
      _velocity = Offset(_velocity.dx, 0);
    }
    _setView(clamped);
    // Following never comes to rest for long, so it cannot wait for a settle
    // to redraw; it redraws only once the picture runs out, not every frame.
    if (widget.follow != null && !_gesturing && _flight == null) {
      final GroundLayer? layer = _scene.detail;
      if (layer == null || !layer.covers(f.visible(clamped))) {
        _refreshDetail(force: true);
      }
    }
    if (!active) {
      _ticker.stop();
      _scheduleSettle();
    }
  }

  void _flyTo(MapView target, Duration duration, {Offset? pivot, Offset? pivotLocal}) {
    final MapView? from = _view;
    if (from == null) return;
    final MapView to = _clamp(target);
    _velocity = Offset.zero;
    if (_reduceMotion || from == to) {
      _flight = null;
      _setView(to);
      _scheduleSettle();
      return;
    }
    // A pivot path only ends at the target when nothing was clamped.
    final bool keepPivot = pivot != null && to == target;
    _flight = _Flight(
      from,
      to,
      duration.inMicroseconds / 1e6,
      pivot: keepPivot ? pivot : null,
      pivotLocal: keepPivot ? pivotLocal : null,
    );
    _ensureBackdrop();
    _run();
  }

  void _zoomAbout(Offset local, double factor, Duration duration) {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    final MapView? home = _home;
    if (f == null || v == null || home == null) return;
    final double target = (v.scale * factor).clamp(
      home.scale * TopoMapController.minZoom,
      home.scale * TopoMapController.maxZoom,
    );
    if ((target - v.scale).abs() <= v.scale * 1e-6) return;
    _custom = true;
    _pauseFollow();
    final Offset pivot = f.toMap(v, local);
    _flyTo(
      MapView(pivot - (local - f.anchor) / target, target),
      duration,
      pivot: pivot,
      pivotLocal: local,
    );
    _resumeFollowLater();
  }

  void _zoomBy(double factor) {
    final MapFrame? f = _frame;
    // A finger already holds the camera, and a button must not fight it.
    if (f == null || _gesturing) return;
    _zoomAbout(f.anchor, factor, Mo.base);
  }

  void _flyToRegion(Rect region) {
    final MapFrame? f = _frame;
    if (f == null || _gesturing) return;
    _custom = true;
    _pauseFollow();
    _flyTo(f.fit(region), Mo.slow);
    _resumeFollowLater();
  }

  void _flyHome() {
    final MapView? home = _home;
    if (home == null || _gesturing) return;
    _custom = false;
    _flyTo(_initialView(home), Mo.slow);
  }

  void _pauseFollow() {
    if (widget.follow == null) return;
    _followPaused = true;
    _followTimer?.cancel();
  }

  void _resumeFollowLater() {
    if (widget.follow == null) return;
    _followTimer?.cancel();
    _followTimer = Timer(_followResume, () {
      if (!mounted) return;
      _followPaused = false;
      _run();
    });
  }

  // ---------------------------------------------------------------- gestures

  void _onScaleStart(ScaleStartDetails d) {
    if (_frame == null || _view == null) return;
    _gesturing = true;
    _custom = true;
    _flight = null;
    _velocity = Offset.zero;
    _gestureScale = 1;
    _settleTimer?.cancel();
    _pauseFollow();
    _ensureBackdrop();
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final MapFrame? f = _frame;
    final MapView? v = _view;
    final MapView? home = _home;
    if (!_gesturing || f == null || v == null || home == null) return;
    final double ratio = d.scale / _gestureScale;
    _gestureScale = d.scale;
    final double scale = (v.scale * (ratio.isFinite && ratio > 0 ? ratio : 1))
        .clamp(
          home.scale * TopoMapController.minZoom,
          home.scale * TopoMapController.maxZoom,
        );
    // Keep the map point that was under the fingers under them.
    final Offset under = f.toMap(v, d.localFocalPoint - d.focalPointDelta);
    _setView(_clamp(MapView(under - (d.localFocalPoint - f.anchor) / scale, scale)));
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (!_gesturing) return;
    _gesturing = false;
    final Offset v = d.velocity.pixelsPerSecond;
    if (d.pointerCount == 0 && v.distance > 80 && !_reduceMotion) {
      _velocity = v.distance > 4000 ? v / v.distance * 4000 : v;
      _run();
    } else {
      _scheduleSettle();
    }
    _resumeFollowLater();
  }

  /// A finger put down on a gliding map stops it, like a hand on a sliding
  /// sheet of paper, and the tap that did so is not also a tap on the map.
  void _onPointerDown(PointerDownEvent event) {
    _caught = _velocity.distance > 60;
    _velocity = Offset.zero;
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (PointerSignalEvent e) {
      final MapFrame? f = _frame;
      final MapView? v = _view;
      final MapView? home = _home;
      if (f == null || v == null || home == null || e is! PointerScrollEvent) return;
      // Limited before the pivot is worked out, so that scrolling on at a
      // limit leaves the map where it is instead of sliding it.
      final double scale = (v.scale * math.exp(-e.scrollDelta.dy / 240)).clamp(
        home.scale * TopoMapController.minZoom,
        home.scale * TopoMapController.maxZoom,
      );
      final Offset under = f.toMap(v, e.localPosition);
      _custom = true;
      _flight = null;
      _velocity = Offset.zero;
      _pauseFollow();
      _setView(_clamp(MapView(under - (e.localPosition - f.anchor) / scale, scale)));
      _scheduleSettle();
      _resumeFollowLater();
    });
  }

  void _onTapUp(TapUpDetails d) {
    if (_caught) {
      _caught = false;
      return;
    }
    final MapFrame? f = _frame;
    final MapView? v = _view;
    if (f == null || v == null) return;
    final ValueChanged<MapPin>? onPin = widget.onTapPin;
    if (onPin != null) {
      final MapPin? pin = PinArtist.hit(_placed(f, v, null), d.localPosition);
      if (pin != null) {
        onPin(pin);
        return;
      }
    }
    widget.onTapMap?.call(f.toMap(v, d.localPosition));
  }

  List<PlacedPin> _placed(MapFrame f, MapView v, Rect? within) => <PlacedPin>[
    for (final MapPin p in _pinOrder)
      if (within == null || within.contains(f.toScreen(v, p.position)))
        (pin: p, at: f.toScreen(v, p.position)),
  ];

  // ------------------------------------------------------------------ layout

  /// Fits the camera to [size] and makes sure there is ground to draw. Runs
  /// during layout, so it changes the scene without notifying anyone: the
  /// painters made in the same pass pick the changes up.
  void _layout(Size size) {
    final MapFrame frame = _frameFor(size);
    final MapView home = frame.fit(_focus);
    final bool resized = _frame != null && frame != _frame;
    final bool reframed = frame != _frame || home != _home;
    final MapView? before = _view;
    _scene.frame = frame;
    _home = home;
    if (before == null) {
      _scene.view = _clamp(_initialView(home));
    } else if (reframed) {
      if (!_custom && _flight == null) {
        _scene.view = _clamp(
          widget.follow != null ? MapView(before.center, home.scale) : home,
        );
      } else {
        _scene.view = _clamp(before);
      }
    }
    if (reframed || _scene.view != before) _scene.touch();

    final MapView view = _scene.view!;
    final GroundLayer? layer = _scene.detail;
    if (layer == null || !identical(layer.spec.terrain, _terrain)) {
      // Nothing to show yet, or a different place: draw it now.
      _refreshDetail(force: true, notify: false);
    } else if (!_moving && !_sameInk(layer.spec)) {
      // A new theme, unit system, trail set or text size: waiting for a
      // rest would show the old colours and words meanwhile.
      _refreshDetail(force: true, notify: false);
    } else if (!_moving && !resized && !_grounded(frame.visible(view))) {
      // New routes or a new focus, and the camera jumped to frame them:
      // waiting for a rest would leave bare ground in view meanwhile. A box
      // that is being resized, by a sheet or a hero flight, waits instead,
      // so that it is not redrawn on every frame of the change.
      _refreshDetail(force: true, notify: false);
    } else if (_stale(layer, frame.visible(view), view.scale)) {
      // A resized box or edited routes can wait for the camera to rest;
      // meanwhile the old picture is drawn where it belongs.
      _scheduleSettle();
    }
    final GroundLayer? back = _scene.backdrop;
    if (back != null && !identical(back.spec.terrain, _terrain)) {
      _scene.backdrop = null;
    }
    final GroundLayer? backdrop = _scene.backdrop;
    if (widget.interactive &&
        _settleTimer == null &&
        (backdrop == null || !_current(backdrop, backdrop: true))) {
      _scheduleSettle();
    }
  }

  // ------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    _colors = c;
    _ground = _canonicalPalette(c);
    _style = MapStyle.of(_ground);
    _units = context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier?.units ??
        UnitSystem.metric;
    _textScale = MediaQuery.textScalerOf(context).scale(10).clamp(10, 13) / 10;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.constrain(
          Size(
            constraints.hasBoundedWidth ? constraints.maxWidth : 320,
            constraints.hasBoundedHeight ? constraints.maxHeight : 220,
          ),
        );
        _layout(size);
        return _compose(context, size);
      },
    );
  }

  RouteWeight _routeWeight(Size size) {
    if (widget.detail == MapDetail.thumb) {
      return size.shortestSide < 120 ? RouteWeight.thumb : RouteWeight.card;
    }
    return size.shortestSide >= 300 ? RouteWeight.full : _cardWeight;
  }

  static const RouteWeight _cardWeight = RouteWeight(3.8, 1.5, chevrons: false);

  String _semanticLabel() {
    final String? given = widget.semanticLabel;
    if (given != null) return given;
    for (final MapRoute r in widget.routes) {
      if (r.muted) continue;
      return 'Route map, ${Fmt.distance(r.geometry.distanceKm, _units)}';
    }
    return 'Map';
  }

  Widget _compose(BuildContext context, Size size) {
    final PgColors c = _colors;
    final int version = _scene.version;
    final double? marker = widget.marker;
    final MapRoute? main = _mainRoute(widget.routes);
    final Offset? markerAt = marker != null && marker.isFinite && main != null
        ? main.geometry.pointAt(marker)
        : null;
    final AnimationController? pulse = _pulse;
    final bool pulsing = pulse != null && pulse.isAnimating;
    Widget map = Stack(
      clipBehavior: Clip.hardEdge,
      children: <Widget>[
        RepaintBoundary(
          child: CustomPaint(
            size: size,
            isComplex: true,
            painter: _GroundPainter(_scene, version, _ground.mapLand),
          ),
        ),
        if (_inks.isNotEmpty)
          RepaintBoundary(
            key: const ValueKey<String>('routes'),
            child: CustomPaint(
              size: size,
              painter: _RoutePainter(
                scene: _scene,
                version: version,
                inks: _inks,
                colors: c,
                weight: _routeWeight(size),
              ),
            ),
          ),
        // On a layer of its own, so that scrubbing a chart moves a dot
        // without repainting the routes under it.
        if (markerAt != null)
          RepaintBoundary(
            key: const ValueKey<String>('marker'),
            child: CustomPaint(
              size: size,
              painter: _MarkerPainter(
                scene: _scene,
                version: version,
                at: markerAt,
                colors: c,
              ),
            ),
          ),
        if (_pinOrder.isNotEmpty)
          RepaintBoundary(
            key: const ValueKey<String>('pins'),
            child: CustomPaint(
              size: size,
              painter: _PinPainter(
                scene: _scene,
                version: version,
                pins: _pinOrder,
                artist: _pinArtist,
                colors: c,
                pulse: pulsing ? pulse : null,
                textScale: _textScale,
                onTap: widget.onTapPin,
                lines: _routeLines,
                trails: _trailLines,
              ),
            ),
          ),
        ..._furniture(size),
      ],
    );
    final bool taps = widget.onTapPin != null || widget.onTapMap != null;
    if (widget.interactive) {
      map = Listener(
        onPointerDown: _onPointerDown,
        onPointerSignal: _onPointerSignal,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onDoubleTapDown: (TapDownDetails d) => _doubleTapAt = d.localPosition,
          onDoubleTap: () {
            final MapFrame? f = _frame;
            if (f == null) return;
            _zoomAbout(_doubleTapAt ?? f.anchor, 2, Mo.base);
          },
          onTapUp: taps ? _onTapUp : null,
          child: map,
        ),
      );
    } else if (taps) {
      map = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: _onTapUp,
        child: map,
      );
    }
    return Semantics(
      container: true,
      label: _semanticLabel(),
      child: SizedBox.fromSize(size: size, child: map),
    );
  }

  /// Whether the attribution fits in [size], and the map's kilometres per
  /// unit when the scale bar is wanted and fits, else null.
  (bool, double?) _furnitureFor(Size size) {
    final double? km = widget.kmPerUnit ?? _mainRoute(widget.routes)?.geometry.kmPerUnit;
    final bool scale = widget.showScale &&
        km != null &&
        km.isFinite &&
        km > 0 &&
        size.width >= 120 &&
        size.height >= 64;
    final bool attribution =
        widget.showAttribution && size.width >= 150 && size.height >= 64;
    return (attribution, scale ? km : null);
  }

  static double _inset(double padding) => math.max(6, padding - 16);

  /// The frame for [size]: [TopoMap.padding], deepened at the bottom when
  /// the attribution or scale bar sits there, so that the focus is framed
  /// above them rather than under them.
  MapFrame _frameFor(Size size) {
    final MapFrame plain = MapFrame(size, widget.padding);
    final (bool attribution, double? km) = _furnitureFor(size);
    if (!attribution && km == null) return plain;
    final double tall = (km != null ? 27.0 : 18.0) * math.min(_textScale, 1.15);
    final EdgeInsets p = plain.padding;
    final double need = _inset(p.bottom) + tall + 4;
    if (need <= p.bottom) return plain;
    return MapFrame(size, p.copyWith(bottom: need));
  }

  List<Widget> _furniture(Size size) {
    final (bool attribution, double? km) = _furnitureFor(size);
    final bool scale = km != null;
    if (!scale && !attribution) return const <Widget>[];
    // Placed by the padding the caller gave, not by the deepened frame.
    final EdgeInsets pad = MapFrame(size, widget.padding).padding;
    return <Widget>[
      Positioned(
        left: _inset(pad.left),
        right: _inset(pad.right),
        bottom: _inset(pad.bottom),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (attribution) const Flexible(child: _Attribution()),
              if (attribution && scale) const SizedBox(width: Sp.x2),
              if (scale) _ScaleBar(scene: _scene, kmPerUnit: km, units: _units),
            ],
          ),
        ),
      ),
    ];
  }
}

// ------------------------------------------------------------------ painters

class _GroundPainter extends CustomPainter {
  _GroundPainter(this.scene, this.version, this.base) : super(repaint: scene);

  final _Scene scene;
  final int version;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    canvas.drawRect(box, Paint()..color = base);
    final MapFrame? f = scene.frame;
    final MapView? v = scene.view;
    if (f == null || v == null) return;
    canvas.save();
    canvas.clipRect(box);
    final GroundLayer? detail = scene.detail;
    final GroundLayer? back = scene.backdrop;
    if (back != null && !(detail?.covers(f.visible(v)) ?? false)) {
      back.paint(canvas, f.toScreen(v, back.region.topLeft), v.scale);
    }
    detail?.paint(canvas, f.toScreen(v, detail.region.topLeft), v.scale);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GroundPainter old) =>
      old.version != version || old.base != base || !identical(old.scene, scene);
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({
    required this.scene,
    required this.version,
    required this.inks,
    required this.colors,
    required this.weight,
  }) : super(repaint: scene);

  final _Scene scene;
  final int version;
  final List<RouteInk> inks;
  final PgColors colors;
  final RouteWeight weight;

  @override
  void paint(Canvas canvas, Size size) {
    final MapFrame? f = scene.frame;
    final MapView? v = scene.view;
    if (f == null || v == null) return;
    RouteArtist.paint(
      canvas,
      size,
      f.toScreen(v, Offset.zero),
      v.scale,
      inks,
      colors,
      weight,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.version != version ||
      !identical(old.inks, inks) ||
      !identical(old.colors, colors) ||
      !identical(old.weight, weight);
}

class _MarkerPainter extends CustomPainter {
  _MarkerPainter({
    required this.scene,
    required this.version,
    required this.at,
    required this.colors,
  }) : super(repaint: scene);

  final _Scene scene;
  final int version;

  /// Where the dot is, in map units.
  final Offset at;
  final PgColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final MapFrame? f = scene.frame;
    final MapView? v = scene.view;
    if (f == null || v == null) return;
    RouteArtist.paintMarker(canvas, f.toScreen(v, at), colors);
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.version != version || old.at != at || !identical(old.colors, colors);
}

class _PinPainter extends CustomPainter {
  _PinPainter({
    required this.scene,
    required this.version,
    required this.pins,
    required this.artist,
    required this.colors,
    required this.pulse,
    required this.textScale,
    required this.onTap,
    required this.lines,
    required this.trails,
  }) : super(
         repaint: pulse == null
             ? scene
             : Listenable.merge(<Listenable>[scene, pulse]),
       );

  final _Scene scene;
  final int version;
  final List<MapPin> pins;
  final PinArtist artist;
  final PgColors colors;
  final Animation<double>? pulse;
  final double textScale;
  final ValueChanged<MapPin>? onTap;

  /// Routes the labels keep clear of, in map units.
  final List<List<Offset>> lines;

  /// Trails the labels keep clear of where they can, in map units.
  final List<List<Offset>> trails;

  /// [polylines] in local pixels, thinned to a point every few pixels.
  List<List<Offset>> _project(Size size, List<List<Offset>> polylines) {
    final MapFrame? f = scene.frame;
    final MapView? v = scene.view;
    if (f == null || v == null) return const <List<Offset>>[];
    final Rect near = (Offset.zero & size).inflate(24);
    final List<List<Offset>> out = <List<Offset>>[];
    for (final List<Offset> line in polylines) {
      List<Offset> run = <Offset>[];
      for (final Offset p in line) {
        final Offset q = f.toScreen(v, p);
        if (!near.contains(q)) {
          if (run.length > 1) out.add(run);
          run = <Offset>[];
          continue;
        }
        if (run.isEmpty || (q - run.last).distanceSquared > 9) run.add(q);
      }
      if (run.length > 1) out.add(run);
    }
    return out;
  }

  List<PlacedPin> _placed(Size size) {
    final MapFrame? f = scene.frame;
    final MapView? v = scene.view;
    if (f == null || v == null) return const <PlacedPin>[];
    final Rect near = (Offset.zero & size).inflate(48);
    return <PlacedPin>[
      for (final MapPin p in pins)
        if (near.contains(f.toScreen(v, p.position)))
          (pin: p, at: f.toScreen(v, p.position)),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    artist.paint(
      canvas,
      size,
      _placed(size),
      colors,
      pulse: pulse?.value,
      textScale: textScale,
      avoid: () => _project(size, lines),
      avoidSoftly: () => _project(size, trails),
      layoutKey: (scene.version, pins, lines, trails, size, textScale, colors),
    );
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (Size size) {
    final Rect box = Offset.zero & size;
    final ValueChanged<MapPin>? tap = onTap;
    return <CustomPainterSemantics>[
      for (final PlacedPin p in _placed(size))
        if (box.contains(p.at))
          CustomPainterSemantics(
            rect: Rect.fromCircle(
              center: p.at + PinArtist.bodyOffset(p.pin),
              radius: 24,
            ),
            properties: SemanticsProperties(
              label: PinArtist.describe(p.pin),
              textDirection: TextDirection.ltr,
              button: tap != null,
              selected: p.pin.selected,
              onTap: tap == null ? null : () => tap(p.pin),
            ),
          ),
    ];
  };

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.version != version ||
      !identical(old.pins, pins) ||
      !identical(old.colors, colors) ||
      !identical(old.lines, lines) ||
      !identical(old.trails, trails) ||
      old.pulse != pulse ||
      old.textScale != textScale;

  @override
  bool shouldRebuildSemantics(_PinPainter old) =>
      old.version != version ||
      !identical(old.pins, pins) ||
      (old.onTap == null) != (onTap == null);
}

// ----------------------------------------------------------------- furniture

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: c.isDark ? 0.72 : 0.8),
          borderRadius: BorderRadius.circular(Rd.xs),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            'Illustrative map · not for navigation',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: PgFonts.ui,
              fontSize: 9.5,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

/// A round distance and a bar as long as that distance at the current
/// zoom, redrawn as the camera moves.
class _ScaleBar extends StatelessWidget {
  const _ScaleBar({required this.scene, required this.kmPerUnit, required this.units});

  final _Scene scene;
  final double kmPerUnit;
  final UnitSystem units;

  static const double _maxPx = 96;

  static const List<double> _metricKm = <double>[
    0.01, 0.02, 0.05, 0.1, 0.2, 0.5, //
    1, 2, 5, 10, 20, 50, 100, 200, 500,
  ];
  static const List<double> _feet = <double>[20, 50, 100, 200, 500, 1000];
  static const List<double> _miles = <double>[
    0.25, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500,
  ];
  static const double _kmPerFoot = 0.0003048;
  static const double _kmPerMile = 1.609344;

  /// The longest round distance that fits in [_maxPx] at [pxPerKm], as its
  /// length in pixels and its label.
  static (double, String) pick(double pxPerKm, UnitSystem units) {
    final List<(double, String)> options = units == UnitSystem.metric
        ? <(double, String)>[
            for (final double km in _metricKm)
              (
                km,
                km < 1
                    ? '${Fmt.count(km * 1000)} ${Fmt.elevationUnit(units)}'
                    : '${Fmt.count(km)} ${Fmt.distanceUnit(units)}',
              ),
          ]
        : <(double, String)>[
            for (final double ft in _feet)
              (ft * _kmPerFoot, '${Fmt.count(ft)} ${Fmt.elevationUnit(units)}'),
            for (final double mi in _miles)
              (
                mi * _kmPerMile,
                '${mi < 1 ? mi.toString() : Fmt.count(mi)} ${Fmt.distanceUnit(units)}',
              ),
          ];
    (double, String) best = options.first;
    for (final (double, String) o in options) {
      if (o.$1 * pxPerKm <= _maxPx) best = o;
    }
    return (best.$1 * pxPerKm, best.$2);
  }

  @override
  Widget build(BuildContext context) {
    final PgColors c = context.pg;
    return ListenableBuilder(
      listenable: scene,
      builder: (BuildContext context, Widget? _) {
        final MapView? v = scene.view;
        if (v == null) return const SizedBox.shrink();
        final (double px, String label) = pick(v.scale / kmPerUnit, units);
        final double bar = px.isFinite ? px.clamp(12.0, _maxPx) : 12.0;
        return Semantics(
          container: true,
          label: 'Scale bar, $label',
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface.withValues(alpha: c.isDark ? 0.72 : 0.8),
                borderRadius: BorderRadius.circular(Rd.xs),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontFamily: PgFonts.ui,
                        fontSize: 9.5,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: c.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    CustomPaint(
                      size: Size(bar, 5),
                      painter: _BarPainter(c.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.square;
    final double y = size.height - 0.7;
    canvas.drawLine(Offset(0.7, y), Offset(size.width - 0.7, y), p);
    canvas.drawLine(const Offset(0.7, 0), Offset(0.7, y), p);
    canvas.drawLine(Offset(size.width - 0.7, 0), Offset(size.width - 0.7, y), p);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.color != color;
}

// ------------------------------------------------------------- vertical scale

final Expando<List<HeightScale?>> _heightScales = Expando<List<HeightScale?>>('height scale');

/// The vertical scale of [geometry]: altitude in metres as a linear function
/// of normalised terrain height, recovered from `altitudeOf` at the lowest
/// and highest dry points along the route. Null for flat routes and routes
/// without terrain.
HeightScale? routeHeightScale(RouteGeometry geometry) =>
    (_heightScales[geometry] ??= <HeightScale?>[_measureHeightScale(geometry)]).first;

HeightScale? _measureHeightScale(RouteGeometry g) {
  final TerrainSpec? spec = g.terrain;
  if (spec == null || g.points.length < 2) return null;
  final Terrain terrain = Terrain(spec);
  Offset? lo;
  Offset? hi;
  double hLo = double.infinity;
  double hHi = double.negativeInfinity;
  final int step = math.max(1, g.points.length ~/ 200);
  for (int i = 0; i < g.points.length; i += step) {
    final Offset p = g.points[i];
    if (terrain.isWater(p.dx, p.dy)) continue;
    final double h = terrain.heightAt(p.dx, p.dy);
    if (h < hLo) {
      hLo = h;
      lo = p;
    }
    if (h > hHi) {
      hHi = h;
      hi = p;
    }
  }
  if (lo == null || hi == null || !(hHi - hLo > 1e-4)) return null;
  final double aLo = g.altitudeOf(lo);
  final double span = (g.altitudeOf(hi) - aLo) / (hHi - hLo);
  final HeightScale s = HeightScale(aLo - span * hLo, span);
  return s.usable ? s : null;
}

// --------------------------------------------------------------- RouteThumb

/// The canonical palette of [c]'s brightness. Recorded pictures use it, so
/// that a theme animation, a new blend on every frame, records them again
/// once at the switch rather than on every frame or only after it ends.
PgColors _canonicalPalette(PgColors c) =>
    identical(c, PgColors.light) || identical(c, PgColors.dark)
        ? c
        : (c.isDark ? PgColors.dark : PgColors.light);

/// A small picture of a route on its terrain for cards and list rows. It
/// fills its box, draws coarse ground with a few contours and no labels, and
/// is recorded once per geometry, size and palette.
class RouteThumb extends StatelessWidget {
  const RouteThumb({super.key, required this.geometry, this.borderRadius});

  final RouteGeometry geometry;
  final BorderRadius? borderRadius;

  /// How many thumbnails are recorded and kept, for tests that check the
  /// cache stays bounded.
  @visibleForTesting
  static int get debugCachedThumbs => _Thumbs.count;

  @override
  Widget build(BuildContext context) {
    final PgColors c = _canonicalPalette(context.pg);
    Widget thumb = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.constrain(
          Size(
            constraints.hasBoundedWidth ? constraints.maxWidth : 72,
            constraints.hasBoundedHeight ? constraints.maxHeight : 72,
          ),
        );
        return CustomPaint(
          size: size,
          isComplex: true,
          painter: _ThumbPainter(geometry, c, size),
        );
      },
    );
    final BorderRadius? radius = borderRadius;
    if (radius != null) thumb = ClipRRect(borderRadius: radius, child: thumb);
    return Semantics(
      image: true,
      label: 'Route map',
      child: RepaintBoundary(child: thumb),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.geometry, this.colors, this.size);

  final RouteGeometry geometry;
  final PgColors colors;
  final Size size;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.drawPicture(_Thumbs.of(geometry, colors, size));
  }

  @override
  bool shouldRepaint(_ThumbPainter old) =>
      !identical(old.geometry, geometry) ||
      !identical(old.colors, colors) ||
      old.size != size;
}

/// Recorded thumbnails, least recently drawn first.
///
/// A thumbnail painter asks for its picture on every paint and keeps no
/// reference to it, and a picture already drawn into a frame is kept alive
/// by that frame, so an evicted picture can be freed at once.
abstract final class _Thumbs {
  static final LinkedHashMap<(RouteGeometry, int, int, bool), ui.Picture> _memo =
      LinkedHashMap<(RouteGeometry, int, int, bool), ui.Picture>();

  /// Enough for a few screens of cards in both themes.
  static const int _capacity = 48;

  static ui.Picture of(RouteGeometry g, PgColors c, Size size) {
    final (RouteGeometry, int, int, bool) key = (
      g,
      (size.width * 2).round(),
      (size.height * 2).round(),
      c.isDark,
    );
    final ui.Picture? hit = _memo.remove(key);
    if (hit != null) {
      _memo[key] = hit;
      return hit;
    }
    final ui.Picture picture = _draw(g, c, size);
    _memo[key] = picture;
    if (_memo.length > _capacity) _memo.remove(_memo.keys.first)!.dispose();
    return picture;
  }

  /// How many thumbnails are recorded, for tests.
  static int get count => _memo.length;

  static ui.Picture _draw(RouteGeometry g, PgColors c, Size size) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder, Offset.zero & size);
    final Rect box = Offset.zero & size;
    canvas.drawRect(box, Paint()..color = c.mapLand);
    final MapFrame frame = MapFrame(size, EdgeInsets.all(size.shortestSide * 0.13));
    final Rect bounds = g.points.isEmpty ? Terrain.unit : g.bounds;
    final MapView view = frame.fit(bounds);
    final TerrainSpec? spec = g.terrain;
    GroundLayer? ground;
    if (spec != null) {
      final Rect region = frame.visible(view);
      ground = GroundLayer.uncached(
        GroundSpec(
          terrain: Terrain(spec),
          style: MapStyle.of(c),
          region: region,
          scale: view.scale,
          look: GroundLook.thumb,
          heights: routeHeightScale(g),
        ),
      );
      ground.paint(canvas, frame.toScreen(view, region.topLeft), view.scale);
    }
    if (g.points.length > 1) {
      final double w = (size.shortestSide / 30).clamp(1.8, 3.4);
      RouteArtist.paint(
        canvas,
        size,
        frame.toScreen(view, Offset.zero),
        view.scale,
        <RouteInk>[RouteInk(g.points)],
        c,
        RouteWeight(w, w * 0.45, chevrons: false),
      );
      final Offset start = frame.toScreen(view, g.points.first);
      final double r = w * 1.25 + 0.6;
      canvas.drawCircle(start, r + w * 0.5, Paint()..color = c.mapRouteCasing);
      canvas.drawCircle(start, r, Paint()..color = c.mapRouteDone);
    }
    final ui.Picture picture = recorder.endRecording();
    // The finished recording keeps what it needs of the ground layer.
    ground?.dispose();
    return picture;
  }
}
