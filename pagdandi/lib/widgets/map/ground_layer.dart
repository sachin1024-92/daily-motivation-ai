import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/map/map_data.dart';
import 'package:pagdandi/widgets/map/map_style.dart';

/// A linear vertical scale for labelling contours: the altitude in metres of
/// normalised height h is [base] + [span] * h.
@immutable
class HeightScale {
  const HeightScale(this.base, this.span);

  final double base;
  final double span;

  double metresAt(double h) => base + span * h;

  double heightOf(double metres) => (metres - base) / span;

  /// Whether the scale can turn heights into altitudes at all.
  bool get usable => base.isFinite && span.isFinite && span.abs() > 1e-6;

  @override
  bool operator ==(Object other) =>
      other is HeightScale && other.base == base && other.span == span;

  @override
  int get hashCode => Object.hash(base, span);
}

/// Resolution and furnishing of a static layer.
@immutable
class GroundLook {
  const GroundLook({
    required this.cellPx,
    required this.contourPx,
    required this.contourWidth,
    required this.indexWidth,
    required this.shoreWidth,
    required this.trailWidth,
    this.labels = false,
    this.minLevels = 5,
  });

  /// Side of a ground mesh cell, in pixels at the layer's scale.
  final double cellPx;

  /// Typical gap between neighbouring contours, in pixels. The contour
  /// interval is chosen from it and the terrain's usual steepness.
  final double contourPx;

  final double contourWidth;
  final double indexWidth;
  final double shoreWidth;

  /// Scales the width of trail lines.
  final double trailWidth;

  /// Whether index contours carry altitude figures.
  final bool labels;

  /// Fewest contour levels across the layer's height range.
  final int minLevels;

  /// Large maps: fine ground, contours about every nine pixels.
  static const GroundLook full = GroundLook(
    cellPx: 5,
    contourPx: 9,
    contourWidth: 0.6,
    indexWidth: 1.1,
    shoreWidth: 1.3,
    trailWidth: 1,
  );

  /// Card maps: coarser ground and fewer contours.
  static const GroundLook card = GroundLook(
    cellPx: 7,
    contourPx: 13,
    contourWidth: 0.55,
    indexWidth: 1,
    shoreWidth: 1.15,
    trailWidth: 0.85,
    minLevels: 4,
  );

  /// Thumbnails a few dozen pixels across.
  static const GroundLook thumb = GroundLook(
    cellPx: 4,
    contourPx: 8,
    contourWidth: 0.5,
    indexWidth: 0.8,
    shoreWidth: 0.9,
    trailWidth: 0.7,
    minLevels: 3,
  );

  GroundLook withLabels(bool value) => value == labels
      ? this
      : GroundLook(
          cellPx: cellPx,
          contourPx: contourPx,
          contourWidth: contourWidth,
          indexWidth: indexWidth,
          shoreWidth: shoreWidth,
          trailWidth: trailWidth,
          labels: value,
          minLevels: minLevels,
        );

  @override
  bool operator ==(Object other) =>
      other is GroundLook &&
      other.cellPx == cellPx &&
      other.contourPx == contourPx &&
      other.contourWidth == contourWidth &&
      other.indexWidth == indexWidth &&
      other.shoreWidth == shoreWidth &&
      other.trailWidth == trailWidth &&
      other.labels == labels &&
      other.minLevels == minLevels;

  @override
  int get hashCode => Object.hash(
    cellPx,
    contourPx,
    contourWidth,
    indexWidth,
    shoreWidth,
    trailWidth,
    labels,
    minLevels,
  );
}

/// Everything that decides what a static layer looks like. Two equal specs
/// draw the same picture, which is what lets layers be shared and cached.
@immutable
class GroundSpec {
  const GroundSpec({
    required this.terrain,
    required this.style,
    required this.region,
    required this.scale,
    this.look = GroundLook.full,
    this.heights,
    this.units = UnitSystem.metric,
    this.trails = const <MapTrail>[],
    this.avoid = const <List<Offset>>[],
    this.marks = const <Offset>[],
    this.textScale = 1,
    this.hidden = const <Rect>[],
  });

  final Terrain terrain;
  final MapStyle style;

  /// The part of the map the layer covers, in map units.
  final Rect region;

  /// Pixels per map unit the layer is drawn for.
  final double scale;

  final GroundLook look;

  /// Turns heights into altitudes, for contours at round values and their
  /// labels. Without it contours fall at round normalised heights.
  final HeightScale? heights;

  final UnitSystem units;
  final List<MapTrail> trails;

  /// Lines, in map units, that contour labels keep clear of (the routes).
  final List<List<Offset>> avoid;

  /// Points, in map units, that carry a pin and its label: contour labels
  /// keep out of the band beside each one where the pin's label may go.
  final List<Offset> marks;

  final double textScale;

  /// Parts of the map, in map units, that were under app bars and sheets
  /// when the layer was drawn. Contour labels stay out of them: a label
  /// under a bar is wasted, and one cut by its edge looks careless.
  final List<Rect> hidden;

  @override
  bool operator ==(Object other) =>
      other is GroundSpec &&
      identical(other.terrain, terrain) &&
      identical(other.style, style) &&
      other.region == region &&
      other.scale == scale &&
      other.look == look &&
      other.heights == heights &&
      other.units == units &&
      other.textScale == textScale &&
      listEquals(other.hidden, hidden) &&
      listEquals(other.trails, trails) &&
      listEquals(other.marks, marks) &&
      _sameLines(other.avoid, avoid);

  static bool _sameLines(List<List<Offset>> a, List<List<Offset>> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i]) && !listEquals(a[i], b[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    terrain,
    style,
    region,
    scale,
    look,
    heights,
    units,
    textScale,
    Object.hashAll(hidden),
    Object.hashAll(trails),
    avoid.length,
    marks.length,
  );
}

/// A static map layer: ground, water, contours and trails over a region,
/// recorded once at one scale and then drawn at any nearby scale by
/// transforming the picture. Rebuilding is what costs; drawing is cheap.
///
/// A layer's picture is native memory, so it is released as soon as nothing
/// needs it: maps [retain] the layers they draw and [release] them when they
/// move on, and the shared cache counts as one more holder until it evicts
/// the layer.
class GroundLayer {
  GroundLayer._(this.spec, this._picture) {
    debugLive++;
  }

  /// The layer for [spec], from a small shared cache when an equal spec was
  /// drawn recently (a card scrolled back into view, the same route on two
  /// screens).
  factory GroundLayer(GroundSpec spec) {
    final GroundLayer? hit = _cache.remove(spec);
    if (hit != null) {
      _cache[spec] = hit;
      return hit;
    }
    final GroundLayer layer = _build(spec).._cached = true;
    _cache[spec] = layer;
    _cachedCells += layer._cells;
    // Bounded by count for many small card layers and by weight for a few
    // full-screen ones; the layer just drawn always stays.
    while (_cache.length > 1 &&
        (_cache.length > _cacheSize || _cachedCells > _cacheCells)) {
      final GroundLayer evicted = _cache.remove(_cache.keys.first)!;
      _cachedCells -= evicted._cells;
      evicted._cached = false;
      evicted._disposeIfUnused();
    }
    return layer;
  }

  /// A layer drawn for [spec] without touching the shared cache, for callers
  /// that keep their own (thumbnails would otherwise push out map layers).
  /// The caller owns it and must [dispose] it.
  static GroundLayer uncached(GroundSpec spec) => _build(spec);

  static final LinkedHashMap<GroundSpec, GroundLayer> _cache =
      LinkedHashMap<GroundSpec, GroundLayer>();
  static const int _cacheSize = 28;

  /// Mesh cells the cache may keep, a rough measure of picture memory:
  /// about a dozen full-screen layers.
  static const double _cacheCells = 200000;
  static double _cachedCells = 0;

  /// How many layers have been drawn from scratch, for tests.
  static int debugBuilds = 0;

  /// How many layers still hold their picture, for tests that check memory
  /// is given back.
  static int debugLive = 0;

  final GroundSpec spec;
  final ui.Picture _picture;

  int _holders = 0;
  bool _cached = false;
  bool _disposed = false;

  /// The recorded layer. Only valid while the layer is held or cached.
  ui.Picture get picture {
    assert(!_disposed, 'GroundLayer used after it was released');
    return _picture;
  }

  /// Whether the picture has been given back.
  bool get disposed => _disposed;

  /// Marks the layer as in use, so that the cache cannot free it.
  void retain() {
    assert(!_disposed, 'GroundLayer retained after it was released');
    _holders++;
  }

  /// Gives up one [retain]. The picture is freed once no map holds the
  /// layer and the cache has let it go.
  void release() {
    assert(_holders > 0, 'GroundLayer released more often than retained');
    _holders--;
    _disposeIfUnused();
  }

  /// Frees an [uncached] layer.
  void dispose() {
    assert(!_cached && _holders == 0, 'Only an unheld, uncached layer can be disposed');
    _disposeIfUnused();
  }

  void _disposeIfUnused() {
    if (_disposed || _cached || _holders > 0) return;
    _disposed = true;
    debugLive--;
    _picture.dispose();
  }

  Rect get region => spec.region;
  double get scale => spec.scale;

  /// How many mesh cells the picture holds, near enough.
  double get _cells {
    final double cell = spec.look.cellPx;
    return region.width * scale * region.height * scale / (cell * cell);
  }

  /// Whether the layer covers all of [view] (map units).
  bool covers(Rect view) {
    final double slack = 0.5 / spec.scale;
    return view.left >= region.left - slack &&
        view.top >= region.top - slack &&
        view.right <= region.right + slack &&
        view.bottom <= region.bottom + slack;
  }

  /// Draws the layer with the north-west corner of its region at [origin]
  /// (local pixels) and [scale] pixels per map unit.
  void paint(Canvas canvas, Offset origin, double scale) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final double k = scale / spec.scale;
    if (k != 1) canvas.scale(k);
    canvas.drawPicture(picture);
    canvas.restore();
  }

  // ------------------------------------------------------------- building

  static const int _maxCells = 128;

  static GroundLayer _build(GroundSpec s) {
    debugBuilds++;
    final Terrain terrain = s.terrain;
    final Rect region = s.region;
    final double scale = s.scale;
    final Size size = Size(
      math.max(region.width * scale, 1),
      math.max(region.height * scale, 1),
    );
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder, Offset.zero & size);
    canvas.clipRect(Offset.zero & size, doAntiAlias: false);

    final List<_Patch> patches = _split(region, scale, s.look.cellPx);
    double low = double.infinity;
    double high = double.negativeInfinity;
    for (final _Patch p in patches) {
      p.sample(terrain);
      if (p.low < low) low = p.low;
      if (p.high > high) high = p.high;
    }
    final List<_Level> levels = _levels(s, low, high);
    final GroundRamp ramp = GroundRamp.of(s.style, terrain);
    final List<_LabelLine> labelLines = <_LabelLine>[];
    for (final _Patch p in patches) {
      _drawPatch(canvas, s, p, ramp, levels, labelLines);
    }
    final List<List<Offset>> clear = <List<Offset>>[
      for (final List<Offset> line in s.avoid) _toPixels(line, region, scale),
    ];
    if (s.trails.isNotEmpty) {
      final List<List<Offset>> trailPixels = <List<Offset>>[
        for (final MapTrail t in s.trails) _toPixels(t.points, region, scale),
      ];
      _drawTrails(canvas, s, trailPixels);
      clear.addAll(trailPixels);
    }
    if (labelLines.isNotEmpty) {
      _drawLabels(
        canvas,
        s,
        size,
        labelLines,
        clear,
        _toPixels(s.marks, region, scale),
      );
    }
    return GroundLayer._(s, recorder.endRecording());
  }

  /// Whether a label of half-length [r] centred at [centre] would fall in
  /// the band beside a pin, about as wide and tall as a pin label set to
  /// either side of it or above or below it.
  static bool _besideMark(Offset centre, double r, List<Offset> marks) {
    for (final Offset m in marks) {
      final double dx = (centre.dx - m.dx).abs() / (r + 118);
      final double dy = (centre.dy - m.dy).abs() / (r * 0.4 + 34);
      if (dx * dx + dy * dy < 1) return true;
    }
    return false;
  }

  static List<Offset> _toPixels(List<Offset> points, Rect region, double scale) =>
      <Offset>[for (final Offset p in points) (p - region.topLeft) * scale];

  /// Splits [region] into near-square patches of at most [_maxCells] cells a
  /// side, each sampled on its own grid.
  static List<_Patch> _split(Rect region, double scale, double cellPx) {
    final double w = math.max(region.width * scale, 1);
    final double h = math.max(region.height * scale, 1);
    final double short = math.min(w, h);
    final double long = math.max(w, h);
    final int across = math.max(1, (short / (_maxCells * cellPx)).ceil());
    final int along = math.max(1, (long / (short / across)).round());
    final int cols = w >= h ? along : across;
    final int rows = w >= h ? across : along;
    final int n = (math.max(w / cols, h / rows) / cellPx).round().clamp(
      4,
      _maxCells,
    );
    return <_Patch>[
      for (int j = 0; j < rows; j++)
        for (int i = 0; i < cols; i++)
          _Patch(
            Rect.fromLTRB(
              region.left + region.width * i / cols,
              region.top + region.height * j / rows,
              region.left + region.width * (i + 1) / cols,
              region.top + region.height * (j + 1) / rows,
            ),
            n,
            region,
            scale,
          ),
    ];
  }

  /// Contour levels for the layer: at round altitudes in the user's units
  /// when there is a vertical scale, else at round normalised heights, and
  /// spaced so that contours sit about [GroundLook.contourPx] apart.
  static List<_Level> _levels(GroundSpec s, double low, double high) {
    if (!(high > low)) return const <_Level>[];
    final TerrainStats stats = TerrainStats.of(s.terrain);
    final double range = high - low;
    double interval = s.look.contourPx * stats.typicalSlope / s.scale;
    interval = math.min(interval, range / s.look.minLevels);
    interval = math.max(interval, range / 70);
    final HeightScale? hs = s.heights;
    final List<_Level> levels = <_Level>[];
    if (hs != null && hs.usable) {
      final double unit = s.units == UnitSystem.imperial ? 0.3048 : 1.0;
      final double step = _nice(interval * hs.span.abs() / unit, floor: 1);
      final double a = hs.metresAt(low) / unit;
      final double b = hs.metresAt(high) / unit;
      final int first = (math.min(a, b) / step).ceil();
      final int last = (math.max(a, b) / step).floor();
      for (int m = first; m <= last && levels.length < 200; m++) {
        final double value = m * step;
        levels.add(
          _Level(hs.heightOf(value * unit), m % 5 == 0, Fmt.count(value)),
        );
      }
      levels.sort((_Level x, _Level y) => x.h.compareTo(y.h));
    } else {
      final double step = _nice(interval);
      final int first = (low / step).ceil();
      final int last = (high / step).floor();
      for (int k = first; k <= last && levels.length < 200; k++) {
        levels.add(_Level(k * step, k % 5 == 0, null));
      }
    }
    return levels;
  }

  /// The nearest of 1, 2 and 5 times a power of ten.
  static double _nice(double x, {double floor = 0}) {
    if (!(x > 0) || !x.isFinite) return floor > 0 ? floor : 0.04;
    final double p = math.pow(10, (math.log(x) / math.ln10).floor()).toDouble();
    final double m = x / p;
    final double pick = m < 1.4 ? 1 : (m < 3.2 ? 2 : (m < 7 ? 5 : 10));
    return math.max(pick * p, floor);
  }

  static void _drawPatch(
    Canvas canvas,
    GroundSpec s,
    _Patch p,
    GroundRamp ramp,
    List<_Level> levels,
    List<_LabelLine> labelLines,
  ) {
    final Terrain terrain = s.terrain;
    final MapStyle style = s.style;
    final PgColors c = style.colors;
    p.drawGround(canvas, ramp);
    final double? snow = terrain.spec.snowline;
    if (snow != null && p.high >= snow) p.drawSnow(canvas, ramp, snow);
    final double water = terrain.spec.waterLevel;
    final bool wet = water > 0 && p.low < water;
    if (wet) p.drawWater(canvas, water, c.mapWater);

    final Path thin = Path();
    final Path heavy = Path();
    final Path iceThin = Path();
    final Path iceHeavy = Path();
    for (final _Level level in levels) {
      if (level.h < p.low || level.h > p.high) continue;
      if (water > 0 && level.h <= water) continue;
      final bool ice = snow != null && level.h > snow;
      final Path into = level.index
          ? (ice ? iceHeavy : heavy)
          : (ice ? iceThin : thin);
      for (final ContourLine line in terrain.isoline(
        level.h,
        n: p.n + 2,
        region: p.sampled,
      )) {
        final List<Offset> px = p.pixels(line.points);
        _smooth(into, px, line.closed);
        if (level.index && level.label != null && s.look.labels) {
          labelLines.add(_LabelLine(px, level.label!, p.pixelRect));
        }
      }
    }

    canvas.save();
    canvas.clipRect(p.pixelRect, doAntiAlias: false);
    final double w = s.look.contourWidth;
    final double wi = s.look.indexWidth;
    _stroke(canvas, thin, style.contourInk, style.contourAlpha, w);
    _stroke(canvas, heavy, style.contourInk, style.indexAlpha, wi);
    _stroke(canvas, iceThin, style.glacierInk, style.contourAlpha * 0.9, w);
    _stroke(canvas, iceHeavy, style.glacierInk, style.indexAlpha * 0.9, wi);
    if (snow != null && snow > p.low && snow < p.high) {
      final Path edge = Path();
      for (final ContourLine line in terrain.isoline(
        snow,
        n: p.n + 2,
        region: p.sampled,
      )) {
        _smooth(edge, p.pixels(line.points), line.closed);
      }
      _stroke(canvas, edge, style.glacierInk, style.dark ? 0.45 : 0.5, w * 1.4);
    }
    if (wet && p.high > water) {
      final Path shore = Path();
      for (final ContourLine line in terrain.isoline(
        water,
        n: p.n + 2,
        region: p.sampled,
      )) {
        _smooth(shore, p.pixels(line.points), line.closed);
      }
      _stroke(canvas, shore, c.mapWaterLine, 1, s.look.shoreWidth);
    }
    canvas.restore();
  }

  static void _stroke(
    Canvas canvas,
    Path path,
    Color color,
    double alpha,
    double width,
  ) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: color.a * alpha),
    );
  }

  /// Adds [points] to [path] as a smooth curve through the midpoints of its
  /// segments, which takes the corners off the marching-squares polyline
  /// without moving it more than a fraction of a cell.
  static void _smooth(Path path, List<Offset> points, bool closed) {
    final List<Offset> p = <Offset>[];
    for (final Offset q in points) {
      if (p.isEmpty || (q - p.last).distanceSquared > 0.36) p.add(q);
    }
    if (closed && p.length > 2 && (p.first - p.last).distanceSquared < 1) {
      p.removeLast();
    }
    final int n = p.length;
    if (n < 2) return;
    if (closed && n >= 3) {
      final Offset start = (p[n - 1] + p[0]) / 2;
      path.moveTo(start.dx, start.dy);
      for (int i = 0; i < n; i++) {
        final Offset a = p[i];
        final Offset b = p[(i + 1) % n];
        path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      }
      path.close();
      return;
    }
    path.moveTo(p[0].dx, p[0].dy);
    for (int i = 1; i < n - 1; i++) {
      final Offset a = p[i];
      final Offset b = p[i + 1];
      path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    }
    path.lineTo(p[n - 1].dx, p[n - 1].dy);
  }

  // --------------------------------------------------------------- trails

  static void _drawTrails(
    Canvas canvas,
    GroundSpec s,
    List<List<Offset>> lines,
  ) {
    final MapStyle style = s.style;
    final double k = s.look.trailWidth;
    final Map<WayType, Path> casings = <WayType, Path>{};
    final Map<WayType, Path> inks = <WayType, Path>{};
    for (int i = 0; i < lines.length; i++) {
      final List<Offset> px = lines[i];
      if (px.length < 2) continue;
      final WayType type = s.trails[i].wayType;
      final _Way way = _Way.of(type);
      final Path casing = casings[type] ??= Path();
      casing.addPolygon(px, false);
      final Path ink = inks[type] ??= Path();
      if (way.dashes == null) {
        ink.addPolygon(px, false);
      } else {
        _dash(ink, px, <double>[for (final double d in way.dashes!) d * k]);
      }
    }
    // Widest first, so that paths cross over roads rather than under them.
    final List<WayType> order = WayType.values.toList()
      ..sort((WayType a, WayType b) => _Way.of(b).width.compareTo(_Way.of(a).width));
    final Color halo = style.colors.mapHalo;
    for (final WayType type in order) {
      final Path? casing = casings[type];
      if (casing == null) continue;
      final _Way way = _Way.of(type);
      canvas.drawPath(
        casing,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (way.width + way.casing) * k
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = halo.withValues(alpha: style.dark ? 0.7 : 0.78),
      );
    }
    // A road is an outline with a pale core, the way printed maps draw
    // them; drawn as one solid line it is hard to tell from a cycleway.
    final Color core = Color.lerp(halo, style.colors.mapSand, 0.45)!;
    for (final WayType type in order) {
      final Path? ink = inks[type];
      if (ink == null) continue;
      final _Way way = _Way.of(type);
      canvas.drawPath(
        ink,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = way.width * k
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = way.dashes == null || way.dots
              ? StrokeCap.round
              : StrokeCap.butt
          ..color = style.trailInk.withValues(alpha: way.alpha),
      );
      if (way.core > 0) {
        canvas.drawPath(
          ink,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = way.core * k
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round
            ..color = core,
        );
      }
    }
  }

  /// Adds the dashed version of a polyline to [out]: [pattern] alternates
  /// lengths on and off, in pixels.
  static void _dash(Path out, List<Offset> points, List<double> pattern) {
    if (points.length < 2 || pattern.length < 2) return;
    int k = 0;
    double left = pattern[0];
    bool on = true;
    out.moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      Offset a = points[i - 1];
      final Offset b = points[i];
      double seg = (b - a).distance;
      if (seg <= 0) continue;
      final Offset dir = (b - a) / seg;
      while (seg > left) {
        a += dir * left;
        seg -= left;
        if (on) {
          out.lineTo(a.dx, a.dy);
        } else {
          out.moveTo(a.dx, a.dy);
        }
        on = !on;
        k = (k + 1) % pattern.length;
        left = pattern[k];
      }
      left -= seg;
      if (on) {
        out.lineTo(b.dx, b.dy);
      } else {
        out.moveTo(b.dx, b.dy);
      }
    }
  }

  // --------------------------------------------------------------- labels

  static void _drawLabels(
    Canvas canvas,
    GroundSpec s,
    Size size,
    List<_LabelLine> lines,
    List<List<Offset>> clear,
    List<Offset> marks,
  ) {
    final _PointHash keepClear = _PointHash(20);
    for (final List<Offset> line in clear) {
      keepClear.addLine(line);
    }
    for (final _LabelLine line in lines) {
      line.measure();
    }
    lines.sort((_LabelLine a, _LabelLine b) => b.length.compareTo(a.length));
    final int most = (size.width * size.height / 50000).round().clamp(2, 14);
    final Map<String, (TextPainter, TextPainter)> painters =
        <String, (TextPainter, TextPainter)>{};
    final List<(Offset, double)> placed = <(Offset, double)>[];
    final Rect safe = (Offset.zero & size).deflate(10);
    final List<Rect> hidden = <Rect>[
      for (final Rect h in s.hidden)
        Rect.fromPoints(
          (h.topLeft - s.region.topLeft) * s.scale,
          (h.bottomRight - s.region.topLeft) * s.scale,
        ),
    ];
    final double textScale = s.textScale.clamp(1.0, 1.3);

    (TextPainter, TextPainter) paintersFor(String text) =>
        painters[text] ??= (
          TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: PgFonts.ui,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2.8
                  ..strokeJoin = StrokeJoin.round
                  ..color = s.style.colors.mapHalo.withValues(alpha: 0.88),
              ),
            ),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.linear(textScale),
          )..layout(),
          TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: PgFonts.ui,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: s.style.contourLabel,
              ),
            ),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.linear(textScale),
          )..layout(),
        );

    for (final _LabelLine line in lines) {
      if (placed.length >= most) break;
      final (TextPainter halo, TextPainter fill) = paintersFor(line.text);
      final double need = fill.width + 12;
      final double room = math.max(need + 24, 60);
      if (line.length < room) continue;
      int onLine = 0;
      final int perLine = 1 + (line.length / 480).floor();
      for (final double at in const <double>[0.5, 0.3, 0.7, 0.15, 0.85]) {
        if (onLine >= perLine || placed.length >= most) break;
        final double mid = line.length * at;
        final double a = mid - need / 2;
        final double b = mid + need / 2;
        if (a < 4 || b > line.length - 4) continue;
        final Offset? fit = line.straightAt(a, b);
        if (fit == null) continue;
        final Offset centre = line.pointAt(mid);
        final double r = need / 2;
        if (!line.inside.contains(centre)) continue;
        if (!safe.deflate(r).contains(centre)) continue;
        if (hidden.any((Rect h) => h.inflate(r + 4).contains(centre))) continue;
        if (keepClear.near(centre, r + 8)) continue;
        if (_besideMark(centre, r, marks)) continue;
        bool crowded = false;
        for (final (Offset q, double qr) in placed) {
          if ((q - centre).distance < r + qr + 70) {
            crowded = true;
            break;
          }
        }
        if (crowded) continue;
        double angle = fit.direction;
        if (angle > math.pi / 2) angle -= math.pi;
        if (angle <= -math.pi / 2) angle += math.pi;
        canvas.save();
        canvas.translate(centre.dx, centre.dy);
        canvas.rotate(angle);
        final Offset o = Offset(-fill.width / 2, -fill.height / 2);
        halo.paint(canvas, o);
        fill.paint(canvas, o);
        canvas.restore();
        placed.add((centre, r));
        onLine++;
      }
    }
    for (final (TextPainter, TextPainter) p in painters.values) {
      p.$1.dispose();
      p.$2.dispose();
    }
  }
}

/// One square-ish piece of a layer, sampled on its own grid with one extra
/// ring of cells around it so slopes at its edge match its neighbours'.
class _Patch {
  _Patch(this.region, this.n, this.layer, this.scale)
    : sampled = Rect.fromLTRB(
        region.left - region.width / n,
        region.top - region.height / n,
        region.right + region.width / n,
        region.bottom + region.height / n,
      );

  /// The part of the map the patch covers.
  final Rect region;

  /// Cells per side.
  final int n;

  /// The whole layer's region and scale, to place the patch in pixels.
  final Rect layer;
  final double scale;

  /// [region] grown by one cell on every side: what is sampled.
  final Rect sampled;

  late TerrainGrid grid;
  double low = double.infinity;
  double high = double.negativeInfinity;

  int get _side => n + 3;

  void sample(Terrain terrain) {
    grid = terrain.grid(n: n + 2, region: sampled);
    final Float32List h = grid.heights;
    for (int row = 1; row <= n + 1; row++) {
      final int base = row * _side;
      for (int column = 1; column <= n + 1; column++) {
        final double v = h[base + column];
        if (v < low) low = v;
        if (v > high) high = v;
      }
    }
  }

  /// Pixel x of sample column [c], exact on the patch edges so that
  /// neighbouring patches meet without a seam.
  double x(int c) =>
      ((c == n ? region.right : region.left + region.width * c / n) -
          layer.left) *
      scale;

  double y(int r) =>
      ((r == n ? region.bottom : region.top + region.height * r / n) -
          layer.top) *
      scale;

  Rect get pixelRect => Rect.fromLTRB(x(0), y(0), x(n), y(n));

  List<Offset> pixels(List<Offset> points) => <Offset>[
    for (final Offset p in points) (p - layer.topLeft) * scale,
  ];

  /// Height of inner sample ([c], [r]).
  double h(int c, int r) => grid.heights[(r + 1) * _side + c + 1];

  void drawGround(Canvas canvas, GroundRamp ramp) {
    final Float32List h = grid.heights;
    final Float32List forest = grid.forest;
    final int side = _side;
    final int vs = n + 1;
    final Float32List positions = Float32List(vs * vs * 2);
    final Int32List colors = Int32List(vs * vs);
    final double inv2dx = n / (2 * region.width);
    final double inv2dy = n / (2 * region.height);
    final Float64List xs = Float64List(vs);
    for (int c = 0; c <= n; c++) {
      xs[c] = x(c);
    }
    int k = 0;
    for (int r = 0; r <= n; r++) {
      final double py = y(r);
      final int base = (r + 1) * side + 1;
      for (int c = 0; c <= n; c++) {
        final int i = base + c;
        positions[2 * k] = xs[c];
        positions[2 * k + 1] = py;
        colors[k] = ramp.colorAt(
          h[i],
          (h[i + 1] - h[i - 1]) * inv2dx,
          (h[i + side] - h[i - side]) * inv2dy,
          forest[i],
        );
        k++;
      }
    }
    final Uint16List indices = Uint16List(n * n * 6);
    int j = 0;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final int a = r * vs + c;
        final int b = a + 1;
        final int d = a + vs;
        final int e = d + 1;
        // Split each cell along the diagonal whose ends are closest in
        // height, so ridges and valleys are not cut into zigzags.
        final double ae = (this.h(c, r) - this.h(c + 1, r + 1)).abs();
        final double bd = (this.h(c + 1, r) - this.h(c, r + 1)).abs();
        if (ae <= bd) {
          indices[j++] = a;
          indices[j++] = b;
          indices[j++] = e;
          indices[j++] = a;
          indices[j++] = e;
          indices[j++] = d;
        } else {
          indices[j++] = a;
          indices[j++] = b;
          indices[j++] = d;
          indices[j++] = b;
          indices[j++] = e;
          indices[j++] = d;
        }
      }
    }
    canvas.drawVertices(
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        positions,
        colors: colors,
        indices: indices,
      ),
      BlendMode.dst,
      Paint(),
    );
  }

  /// Fills the part of each cell below [level] with flat water, cut along
  /// the same crossings and saddle rule the engine's isolines use, so the
  /// shoreline drawn over it fits exactly.
  void drawWater(Canvas canvas, double level, Color color) {
    final (Float32List positions, Int32List? _) = _cut(level, below: true);
    if (positions.isEmpty) return;
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, positions),
      BlendMode.dst,
      Paint()..color = color,
    );
  }

  /// Lays snow over the part of each cell above [line]. Cutting the cells
  /// along the snowline, as for water, gives the snowfield a clean edge;
  /// blending vertex colours across it instead leaves a soft staircase.
  void drawSnow(Canvas canvas, GroundRamp ramp, double line) {
    final Float32List h = grid.heights;
    final int side = _side;
    final int vs = n + 1;
    final double inv2dx = n / (2 * region.width);
    final double inv2dy = n / (2 * region.height);
    final Int32List tint = Int32List(vs * vs);
    for (int r = 0; r <= n; r++) {
      final int base = (r + 1) * side + 1;
      for (int c = 0; c <= n; c++) {
        final int i = base + c;
        tint[r * vs + c] = ramp.colorAt(
          h[i],
          (h[i + 1] - h[i - 1]) * inv2dx,
          (h[i + side] - h[i - side]) * inv2dy,
          0,
          snow: true,
        );
      }
    }
    final (Float32List positions, Int32List? colors) = _cut(
      line,
      below: false,
      corners: tint,
    );
    if (positions.isEmpty) return;
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors),
      BlendMode.dst,
      Paint(),
    );
  }

  /// Triangles covering the part of the patch below [level] (or above it,
  /// when not [below]), with each cell cut where the level crosses its
  /// edges. With [corners], one ARGB colour per sample, the triangles carry
  /// colours too, blended along the cut edges; without, runs of whole cells
  /// are merged since a flat fill needs no inner vertices.
  (Float32List, Int32List?) _cut(
    double level, {
    required bool below,
    Int32List? corners,
  }) {
    final List<double> out = <double>[];
    final List<int>? tints = corners == null ? null : <int>[];
    final int vs = n + 1;
    void tri(_Vertex a, _Vertex b, _Vertex c) {
      out
        ..add(a.x)
        ..add(a.y)
        ..add(b.x)
        ..add(b.y)
        ..add(c.x)
        ..add(c.y);
      tints
        ?..add(a.c)
        ..add(b.c)
        ..add(c.c);
    }

    bool inside(double v) => below ? v < level : v >= level;
    for (int r = 0; r < n; r++) {
      final double y0 = y(r);
      final double y1 = y(r + 1);
      int run = -1;
      for (int c = 0; c <= n; c++) {
        double tl = 0;
        double tr = 0;
        double br = 0;
        double bl = 0;
        bool full = false;
        if (c < n) {
          tl = h(c, r);
          tr = h(c + 1, r);
          br = h(c + 1, r + 1);
          bl = h(c, r + 1);
          full = inside(tl) && inside(tr) && inside(br) && inside(bl);
          if (full && corners == null) {
            if (run < 0) run = c;
            continue;
          }
        }
        if (run >= 0) {
          final double x0 = x(run);
          final double x1 = x(c);
          final _Vertex a = (x: x0, y: y0, c: 0);
          final _Vertex b = (x: x1, y: y0, c: 0);
          final _Vertex d = (x: x1, y: y1, c: 0);
          final _Vertex e = (x: x0, y: y1, c: 0);
          tri(a, b, d);
          tri(a, d, e);
          run = -1;
        }
        if (c == n) break;
        final double x0 = x(c);
        final double x1 = x(c + 1);
        final int ctl = corners == null ? 0 : corners[r * vs + c];
        final int ctr = corners == null ? 0 : corners[r * vs + c + 1];
        final int cbr = corners == null ? 0 : corners[(r + 1) * vs + c + 1];
        final int cbl = corners == null ? 0 : corners[(r + 1) * vs + c];
        final _Vertex vtl = (x: x0, y: y0, c: ctl);
        final _Vertex vtr = (x: x1, y: y0, c: ctr);
        final _Vertex vbr = (x: x1, y: y1, c: cbr);
        final _Vertex vbl = (x: x0, y: y1, c: cbl);
        if (full) {
          // Split as the ground mesh splits, so shading inside a snowfield
          // matches the relief around it.
          if ((tl - br).abs() <= (tr - bl).abs()) {
            tri(vtl, vtr, vbr);
            tri(vtl, vbr, vbl);
          } else {
            tri(vtl, vtr, vbl);
            tri(vtr, vbr, vbl);
          }
          continue;
        }
        final bool a = inside(tl);
        final bool b = inside(tr);
        final bool d = inside(br);
        final bool e = inside(bl);
        if (!a && !b && !d && !e) continue;
        _Vertex top() {
          final double t = _t(level, tl, tr);
          return (x: x0 + (x1 - x0) * t, y: y0, c: _mix(ctl, ctr, t));
        }

        _Vertex right() {
          final double t = _t(level, tr, br);
          return (x: x1, y: y0 + (y1 - y0) * t, c: _mix(ctr, cbr, t));
        }

        _Vertex bottom() {
          final double t = _t(level, bl, br);
          return (x: x0 + (x1 - x0) * t, y: y1, c: _mix(cbl, cbr, t));
        }

        _Vertex left() {
          final double t = _t(level, tl, bl);
          return (x: x0, y: y0 + (y1 - y0) * t, c: _mix(ctl, cbl, t));
        }

        final bool saddle = (a == d) && (b == e) && (a != b);
        // The engine joins the high corners of a saddle cell through its
        // middle when the cell's mean is above the level, and the low ones
        // otherwise; the corners that are not joined are cut off alone.
        final bool highJoined = (tl + tr + bl + br) / 4 >= level;
        if (saddle && highJoined == below) {
          if (a) {
            tri(vtl, top(), left());
            tri(vbr, bottom(), right());
          } else {
            tri(vtr, right(), top());
            tri(vbl, left(), bottom());
          }
          continue;
        }
        final List<_Vertex> poly = <_Vertex>[
          if (a) vtl,
          if (a != b) top(),
          if (b) vtr,
          if (b != d) right(),
          if (d) vbr,
          if (d != e) bottom(),
          if (e) vbl,
          if (e != a) left(),
        ];
        for (int i = 1; i + 1 < poly.length; i++) {
          tri(poly[0], poly[i], poly[i + 1]);
        }
      }
    }
    return (
      Float32List.fromList(out),
      tints == null ? null : Int32List.fromList(tints),
    );
  }

  /// ARGB colour [t] of the way from [a] to [b].
  static int _mix(int a, int b, double t) {
    if (a == b) return a;
    int channel(int shift) {
      final int p = (a >> shift) & 0xFF;
      final int q = (b >> shift) & 0xFF;
      return (p + (q - p) * t).round() & 0xFF;
    }

    return (channel(24) << 24) |
        (channel(16) << 16) |
        (channel(8) << 8) |
        channel(0);
  }

  static double _t(double level, double h0, double h1) {
    final double d = h1 - h0;
    if (d == 0) return 0.5;
    final double t = (level - h0) / d;
    return t < 0 ? 0 : (t > 1 ? 1 : t);
  }
}

/// A corner of a cut cell, in layer pixels, with its ARGB colour.
typedef _Vertex = ({double x, double y, int c});

/// One contour level of a layer.
class _Level {
  const _Level(this.h, this.index, this.label);

  /// Normalised height.
  final double h;

  /// Every fifth level is drawn heavier and may carry a label.
  final bool index;

  /// The altitude figure, or null without a vertical scale.
  final String? label;
}

/// An index contour, in layer pixels, that might carry an altitude label.
class _LabelLine {
  _LabelLine(this.points, this.text, this.inside);

  final List<Offset> points;
  final String text;

  /// Where on the line a label may sit: inside the patch that traced it.
  final Rect inside;

  late final Float64List _along;
  double length = 0;

  void measure() {
    _along = Float64List(points.length);
    double total = 0;
    for (int i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance;
      _along[i] = total;
    }
    length = total;
  }

  int _segmentAt(double s) {
    int lo = 0;
    int hi = points.length - 1;
    while (hi - lo > 1) {
      final int mid = (lo + hi) >> 1;
      if (_along[mid] <= s) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  Offset pointAt(double s) {
    final int i = _segmentAt(s);
    if (i >= points.length - 1) return points.last;
    final double span = _along[i + 1] - _along[i];
    final double t = span > 0 ? (s - _along[i]) / span : 0;
    return Offset.lerp(points[i], points[i + 1], t)!;
  }

  /// The chord from [a] to [b] along the line when the line is nearly
  /// straight between them, else null.
  Offset? straightAt(double a, double b) {
    final Offset p = pointAt(a);
    final Offset q = pointAt(b);
    final Offset chord = q - p;
    final double len = chord.distance;
    if (len < (b - a) * 0.95 || len == 0) return null;
    final Offset unit = chord / len;
    for (int i = _segmentAt(a) + 1; i <= _segmentAt(b); i++) {
      final Offset d = points[i] - p;
      if ((d.dx * unit.dy - d.dy * unit.dx).abs() > 2.2) return null;
    }
    return chord;
  }
}

/// Points of lines bucketed on a coarse grid, to ask quickly whether a spot
/// is near any of them.
class _PointHash {
  _PointHash(this.cell);

  final double cell;
  final Map<int, List<Offset>> _buckets = <int, List<Offset>>{};

  int _key(int i, int j) => (i + 50000) * 100003 + (j + 50000);

  void add(Offset p) {
    final int i = (p.dx / cell).floor();
    final int j = (p.dy / cell).floor();
    (_buckets[_key(i, j)] ??= <Offset>[]).add(p);
  }

  void addLine(List<Offset> line) {
    for (int k = 0; k < line.length; k++) {
      final Offset p = line[k];
      add(p);
      if (k + 1 < line.length) {
        final Offset q = line[k + 1];
        final double d = (q - p).distance;
        final int steps = (d / (cell / 3)).floor();
        for (int s = 1; s <= steps; s++) {
          add(Offset.lerp(p, q, s / (steps + 1))!);
        }
      }
    }
  }

  bool near(Offset p, double radius) {
    final int i0 = ((p.dx - radius) / cell).floor();
    final int i1 = ((p.dx + radius) / cell).floor();
    final int j0 = ((p.dy - radius) / cell).floor();
    final int j1 = ((p.dy + radius) / cell).floor();
    final double r2 = radius * radius;
    for (int i = i0; i <= i1; i++) {
      for (int j = j0; j <= j1; j++) {
        final List<Offset>? bucket = _buckets[_key(i, j)];
        if (bucket == null) continue;
        for (final Offset q in bucket) {
          if ((q - p).distanceSquared < r2) return true;
        }
      }
    }
    return false;
  }
}

/// How one kind of way is drawn on the trail network.
class _Way {
  const _Way(
    this.width,
    this.casing,
    this.alpha, [
    this.dashes,
    this.dots = false,
    this.core = 0,
  ]);

  final double width;
  final double casing;
  final double alpha;
  final List<double>? dashes;
  final bool dots;

  /// Width of a pale line down the middle, for ways drawn as an outline.
  final double core;

  static _Way of(WayType type) => switch (type) {
    WayType.road => const _Way(3.4, 1.8, 0.62, null, false, 1.8),
    WayType.cycleway => const _Way(1.9, 2.2, 0.62),
    WayType.forestTrack => const _Way(1.7, 2.2, 0.7, <double>[9, 4]),
    WayType.singletrack => const _Way(1.4, 2.2, 0.72, <double>[5, 3]),
    WayType.footpath => const _Way(1.35, 2.2, 0.74, <double>[3.2, 2.6]),
    WayType.mountainPath =>
      const _Way(1.35, 2.2, 0.74, <double>[4.5, 2.2, 1.2, 2.2]),
    WayType.stairs => const _Way(2.1, 2, 0.78, <double>[0.01, 3.4], true),
  };
}
