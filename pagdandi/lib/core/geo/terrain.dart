import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:pagdandi/core/geo/noise.dart';
import 'package:pagdandi/core/geo/relief.dart';
import 'package:pagdandi/core/geo/specs.dart';

/// A procedural patch of ground: height, shade, water, snow and forest for any
/// point, plus the sample grids and contour lines the map is drawn from.
///
/// The surface is a pure function of the [TerrainSpec]. Nothing is random at
/// call time, so two terrains made from equal specs agree to the last bit.
class Terrain {
  /// Returns the terrain of [spec]. The same spec instance always gives the
  /// same object, so its cached grids and contours are shared by every map.
  factory Terrain(TerrainSpec spec) =>
      _memo[spec] ??= Terrain._(spec, _pack(spec.landforms));

  Terrain._(this.spec, this._forms)
      : _relief = Relief(spec.seed, spec.roughness, _forms),
        _forestSeed = subSeed(spec.seed, 40),
        _forestX = unitFromSeed(spec.seed, 41) * 64,
        _forestY = unitFromSeed(spec.seed, 42) * 64;

  static final Expando<Terrain> _memo = Expando<Terrain>('terrain');

  /// The whole map: the unit square.
  static const Rect unit = Rect.fromLTWH(0, 0, 1, 1);

  final TerrainSpec spec;

  final Relief _relief;

  /// The usable landforms as (x, y, 1 / (2 * radius^2), height) quadruples.
  final Float64List _forms;

  final int _forestSeed;
  final double _forestX;
  final double _forestY;

  static Float64List _pack(List<Landform> landforms) {
    final List<double> packed = <double>[];
    for (final Landform f in landforms) {
      final bool usable = f.x.isFinite &&
          f.y.isFinite &&
          f.radius.isFinite &&
          f.height.isFinite &&
          f.radius > 0 &&
          f.height != 0;
      if (!usable) continue;
      packed
        ..add(f.x)
        ..add(f.y)
        ..add(1 / (2 * f.radius * f.radius))
        ..add(f.height);
    }
    return Float64List.fromList(packed);
  }

  // ---------------------------------------------------------------- surface

  /// Normalised height at a map point. The base terrain spans about 0..1,
  /// landforms add to it. Defined for any point, also outside the unit square.
  double heightAt(double x, double y) {
    // Far outside the map the lattice arithmetic would lose precision, so the
    // ground is simply held at its value on the edge of a very large square.
    if (!(x > -_reach && x < _reach)) x = x.isNaN ? 0 : (x < 0 ? -_reach : _reach);
    if (!(y > -_reach && y < _reach)) y = y.isNaN ? 0 : (y < 0 ? -_reach : _reach);
    double h = _relief.heightAt(x, y);
    final Float64List forms = _forms;
    for (int i = 0; i < forms.length; i += 4) {
      final double dx = x - forms[i];
      final double dy = y - forms[i + 1];
      h += forms[i + 3] * math.exp(-(dx * dx + dy * dy) * forms[i + 2]);
    }
    return h;
  }

  static const double _reach = 4096;

  static double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  /// Height of what you would stand on: the water level over water, the
  /// ground everywhere else.
  double surfaceAt(double x, double y) {
    final double h = heightAt(x, y);
    final double water = spec.waterLevel;
    return water > 0 && h < water ? water : h;
  }

  static const double _gradientStep = 2.5e-4;

  /// Slope of the ground as (dh/dx, dh/dy), in normalised height per map unit.
  Offset gradientAt(double x, double y) {
    const double e = _gradientStep;
    return Offset(
      (heightAt(x + e, y) - heightAt(x - e, y)) / (2 * e),
      (heightAt(x, y + e) - heightAt(x, y - e)) / (2 * e),
    );
  }

  /// Hillshade in 0..1 with the light in the north-west: exactly 0.5 on flat
  /// ground, brighter on slopes facing the light, darker on slopes facing away.
  double shadeAt(double x, double y) {
    const double e = _gradientStep;
    return _shade(
      (heightAt(x + e, y) - heightAt(x - e, y)) / (2 * e),
      (heightAt(x, y + e) - heightAt(x, y - e)) / (2 * e),
    );
  }

  /// How much taller than wide the relief is treated when shading it.
  static const double _exaggeration = 0.3;

  /// Horizontal weight of a light 30 degrees above the horizon, split evenly
  /// between west and north. Its vertical weight is exactly one half, which
  /// is what makes flat ground come out at exactly 0.5.
  static const double _lightAcross = 0.6123724356957945;

  /// Hillshade of ground with the slope [gradient] (dh/dx, dh/dy), exactly as
  /// [shadeAt] and the grids compute it: 0.5 for flat ground.
  static double shadeOf(Offset gradient) => _shade(gradient.dx, gradient.dy);

  static double _shade(double gx, double gy) {
    if (!gx.isFinite || !gy.isFinite) return 0.5;
    final double sx = gx * _exaggeration;
    final double sy = gy * _exaggeration;
    final double lit =
        (0.5 + _lightAcross * (sx + sy)) / math.sqrt(1 + sx * sx + sy * sy);
    return lit < 0 ? 0 : (lit > 1 ? 1 : lit);
  }

  /// Whether the point is under water.
  bool isWater(double x, double y) =>
      spec.waterLevel > 0 && heightAt(x, y) < spec.waterLevel;

  /// Whether the point is above the snowline.
  bool isSnow(double x, double y) {
    final double? line = spec.snowline;
    return line != null && heightAt(x, y) > line;
  }

  /// Forest density in 0..1. Always 0 on water and on snow.
  double forestAt(double x, double y) {
    if (!(spec.forest > 0)) return 0;
    const double e = _gradientStep;
    return _forest(
      x,
      y,
      heightAt(x, y),
      (heightAt(x + e, y) - heightAt(x - e, y)) / (2 * e),
      (heightAt(x, y + e) - heightAt(x, y - e)) / (2 * e),
    );
  }

  double _forest(double x, double y, double h, double gx, double gy) {
    final double amount = spec.forest;
    if (!(amount > 0)) return 0;
    final double water = spec.waterLevel;
    if (water > 0 && h < water) return 0;
    final double? snow = spec.snowline;
    if (snow != null && h > snow) return 0;

    final double fx = x * 3.4 + _forestX;
    final double fy = y * 3.4 + _forestY;
    double patch = 0.5 +
        0.5 *
            (0.62 * latticeNoise(fx, fy, _forestSeed) +
                0.38 *
                    latticeNoise(
                      2.3 * fx + 1.4 * fy,
                      -1.4 * fx + 2.3 * fy,
                      _forestSeed ^ 0x2545F491,
                    ));
    // Woods hold on to shaded, north-facing slopes and thin out on cliffs.
    final double slope = math.sqrt(gx * gx + gy * gy);
    if (slope > 0) {
      patch += 0.16 * (gy / slope) * smoothstep(0.3, 1.6, slope);
      patch -= 0.35 * smoothstep(4.0, 8.0, slope);
    }
    final double threshold = 1.1 - 1.2 * (amount > 1 ? 1 : amount);
    double density = smoothstep(threshold - 0.1, threshold + 0.1, patch);
    if (water > 0) density *= smoothstep(water, water + 0.02, h);
    if (snow != null) density *= 1 - smoothstep(snow - 0.24, snow - 0.07, h);
    return density;
  }

  // ------------------------------------------------------------------ grids

  final _Lru<(int, Rect), TerrainGrid> _grids =
      _Lru<(int, Rect), TerrainGrid>(6);
  final _Lru<(double, int, Rect), List<ContourLine>> _contours =
      _Lru<(double, int, Rect), List<ContourLine>>(6);
  final _Lru<(double, int, Rect), List<ContourLine>> _isolines =
      _Lru<(double, int, Rect), List<ContourLine>>(8);

  /// Terrains whose caches are filled, least recently used first. Only this
  /// many keep their grids and contours, so a long session of browsing maps
  /// does not hold on to every one of them.
  static final LinkedHashSet<Terrain> _warm = LinkedHashSet<Terrain>.identity();
  static const int _warmLimit = 40;

  void _touch() {
    _warm
      ..remove(this)
      ..add(this);
    if (_warm.length > _warmLimit) {
      final Terrain coldest = _warm.first;
      _warm.remove(coldest);
      coldest
        .._relief.release()
        .._grids.clear()
        .._contours.clear()
        .._isolines.clear();
      _fieldCache.removeWhere(((Terrain, int, Rect) key, _Field field) {
        if (!identical(key.$1, coldest)) return false;
        _fieldSamples -= field.samples;
        return true;
      });
    }
  }

  /// The height fields behind grids and contours, of every terrain, least
  /// recently used first, held to [_fieldBudget] samples in all.
  ///
  /// The map shades all its patches first and traces their contours after,
  /// so it comes back to each patch's field once the others have been made.
  /// A cache that held fewer fields than a screen has patches would sample
  /// every patch twice; a budget in samples keeps a whole screen of them
  /// while bounding the memory however many terrains are open.
  static final LinkedHashMap<(Terrain, int, Rect), _Field> _fieldCache =
      LinkedHashMap<(Terrain, int, Rect), _Field>();
  static int _fieldSamples = 0;
  static const int _fieldBudget = 1 << 20;

  static int _cells(int n) => n < 1 ? 1 : (n > 512 ? 512 : n);

  static Rect _area(Rect region) {
    final bool usable = region.left.isFinite &&
        region.top.isFinite &&
        region.width.isFinite &&
        region.height.isFinite &&
        region.width > 0 &&
        region.height > 0;
    return usable ? region : unit;
  }

  _Field _field(int n, Rect region) {
    final (Terrain, int, Rect) key = (this, n, region);
    final _Field? cached = _fieldCache.remove(key);
    if (cached != null) {
      _fieldCache[key] = cached;
      _touch();
      return cached;
    }
    final int stride = n + 3;
    final Float64List data = Float64List(stride * stride);
    final double dx = region.width / n;
    final double dy = region.height / n;
    int i = 0;
    for (int row = -1; row <= n + 1; row++) {
      final double y = region.top + row * dy;
      for (int column = -1; column <= n + 1; column++) {
        data[i++] = heightAt(region.left + column * dx, y);
      }
    }
    final _Field field = _Field(n, region, data);
    _fieldCache[key] = field;
    _fieldSamples += field.samples;
    // The newest field always stays, even one bigger than the whole budget.
    while (_fieldSamples > _fieldBudget && _fieldCache.length > 1) {
      final (Terrain, int, Rect) oldest = _fieldCache.keys.first;
      _fieldSamples -= _fieldCache.remove(oldest)!.samples;
    }
    _touch();
    return field;
  }

  /// A grid of samples over [region] for drawing the ground as a mesh:
  /// [n] cells per side, so (n + 1) * (n + 1) samples. Computed once per
  /// combination of arguments.
  TerrainGrid grid({int n = 64, Rect region = Terrain.unit}) {
    n = _cells(n);
    region = _area(region);
    final (int, Rect) key = (n, region);
    final TerrainGrid? cached = _grids.get(key);
    if (cached != null) {
      _touch();
      return cached;
    }

    final _Field field = _field(n, region);
    final int side = n + 1;
    final Float32List heights = Float32List(side * side);
    final Float32List shades = Float32List(side * side);
    final Float32List forest = Float32List(side * side);
    final double dx = region.width / n;
    final double dy = region.height / n;
    final bool wooded = spec.forest > 0;
    int i = 0;
    for (int row = 0; row <= n; row++) {
      final double y = region.top + row * dy;
      for (int column = 0; column <= n; column++) {
        final double h = field.at(column, row);
        // Slopes are measured across the neighbouring samples, so the shading
        // carries exactly the detail the mesh can show and no more.
        final double gx =
            (field.at(column + 1, row) - field.at(column - 1, row)) / (2 * dx);
        final double gy =
            (field.at(column, row + 1) - field.at(column, row - 1)) / (2 * dy);
        heights[i] = h;
        shades[i] = _shade(gx, gy);
        forest[i] =
            wooded ? _forest(region.left + column * dx, y, h, gx, gy) : 0;
        i++;
      }
    }
    final TerrainGrid grid = TerrainGrid._(n, region, heights, shades, forest);
    _grids.put(key, grid);
    _touch();
    return grid;
  }

  // --------------------------------------------------------------- contours

  /// Contour lines over [region] at every multiple of [interval], traced on a
  /// grid of [n] cells per side. Every fifth level is an index line. Computed
  /// once per combination of arguments.
  List<ContourLine> contours({
    double interval = 0.04,
    int n = 96,
    Rect region = Terrain.unit,
  }) {
    if (!(interval > 0) || !interval.isFinite) return const <ContourLine>[];
    n = _cells(n);
    region = _area(region);
    final (double, int, Rect) key = (interval, n, region);
    final List<ContourLine>? cached = _contours.get(key);
    if (cached != null) {
      _touch();
      return cached;
    }

    final _Field field = _field(n, region);
    double low = double.infinity;
    double high = double.negativeInfinity;
    for (int row = 0; row <= n; row++) {
      for (int column = 0; column <= n; column++) {
        final double h = field.at(column, row);
        if (h < low) low = h;
        if (h > high) high = h;
      }
    }
    final int first = (low / interval).ceil();
    final int last = (high / interval).floor();
    final List<double> levels = <double>[
      for (int k = first; k <= last; k++) k * interval,
    ];
    final List<bool> index = <bool>[
      for (int k = first; k <= last; k++) k % 5 == 0,
    ];
    final List<ContourLine> lines = List<ContourLine>.unmodifiable(
      _trace(field, levels, index),
    );
    _contours.put(key, lines);
    _touch();
    return lines;
  }

  /// The contour at one [level] only, for example the shoreline at
  /// `spec.waterLevel` or the edge of the snow at `spec.snowline`.
  List<ContourLine> isoline(
    double level, {
    int n = 96,
    Rect region = Terrain.unit,
  }) {
    if (!level.isFinite) return const <ContourLine>[];
    n = _cells(n);
    region = _area(region);
    final (double, int, Rect) key = (level, n, region);
    final List<ContourLine>? cached = _isolines.get(key);
    if (cached != null) {
      _touch();
      return cached;
    }
    final _Field field = _field(n, region);
    // A cell holds a piece of the line only if the level lies above its lowest
    // corner and no higher than its highest, so outside the field's range
    // there is nothing to trace. The map asks every patch for every level.
    final List<ContourLine> lines = level > field.low && level <= field.high
        ? List<ContourLine>.unmodifiable(
            _trace(field, <double>[level], const <bool>[false]),
          )
        : const <ContourLine>[];
    _isolines.put(key, lines);
    _touch();
    return lines;
  }

  /// Marching squares over [field] for ascending [levels], with the segments
  /// of each level stitched into polylines.
  static List<ContourLine> _trace(
    _Field field,
    List<double> levels,
    List<bool> index,
  ) {
    final List<ContourLine> lines = <ContourLine>[];
    if (levels.isEmpty) return lines;
    final int n = field.n;
    final int side = n + 1;
    final List<List<int>> segments = <List<int>>[
      for (int i = 0; i < levels.length; i++) <int>[],
    ];
    final bool uniform = levels.length > 1;
    final double firstLevel = levels.first;
    final double step = uniform ? levels[1] - levels[0] : 1;

    final double? only = levels.length == 1 ? levels.first : null;
    for (int row = 0; row < n; row++) {
      // A single level skips the rows of cells it cannot cross. Rows are
      // still visited in order, so the lines come out exactly the same.
      if (only != null &&
          !(only > field.rowLow(row) && only <= field.rowHigh(row))) {
        continue;
      }
      for (int column = 0; column < n; column++) {
        final double tl = field.at(column, row);
        final double tr = field.at(column + 1, row);
        final double bl = field.at(column, row + 1);
        final double br = field.at(column + 1, row + 1);
        double lo = tl;
        double hi = tl;
        if (tr < lo) lo = tr;
        if (tr > hi) hi = tr;
        if (bl < lo) lo = bl;
        if (bl > hi) hi = bl;
        if (br < lo) lo = br;
        if (br > hi) hi = br;

        int from;
        int to;
        if (uniform) {
          from = ((lo - firstLevel) / step).floor();
          to = ((hi - firstLevel) / step).ceil();
          if (from < 0) from = 0;
          if (to > levels.length - 1) to = levels.length - 1;
        } else {
          from = 0;
          to = 0;
        }
        for (int k = from; k <= to; k++) {
          final double level = levels[k];
          if (!(level > lo) || level > hi) continue;
          final int code = (tl >= level ? 1 : 0) |
              (tr >= level ? 2 : 0) |
              (br >= level ? 4 : 0) |
              (bl >= level ? 8 : 0);
          if (code == 0 || code == 15) continue;
          final int s = row * side + column;
          final int top = 2 * s;
          final int left = 2 * s + 1;
          final int right = 2 * (s + 1) + 1;
          final int bottom = 2 * (s + side);
          final List<int> out = segments[k];
          switch (code) {
            case 1 || 14:
              out..add(top)..add(left);
            case 2 || 13:
              out..add(top)..add(right);
            case 4 || 11:
              out..add(right)..add(bottom);
            case 8 || 7:
              out..add(left)..add(bottom);
            case 3 || 12:
              out..add(left)..add(right);
            case 6 || 9:
              out..add(top)..add(bottom);
            default:
              // A saddle: two opposite corners are above the level. The
              // height in the middle of the cell decides, always the same
              // way, whether the high corners join up or the low ones do.
              final bool highJoin = (tl + tr + bl + br) / 4 >= level;
              if ((code == 5) == highJoin) {
                out..add(top)..add(right)..add(left)..add(bottom);
              } else {
                out..add(top)..add(left)..add(right)..add(bottom);
              }
          }
        }
      }
    }

    if (segments.every((List<int> pairs) => pairs.isEmpty)) return lines;
    final Int32List linkA = Int32List(2 * side * side)..fillRange(0, 2 * side * side, -1);
    final Int32List linkB = Int32List(2 * side * side)..fillRange(0, 2 * side * side, -1);
    final Uint8List seen = Uint8List(2 * side * side);
    final double dx = field.region.width / n;
    final double dy = field.region.height / n;
    final double left = field.region.left;
    final double top = field.region.top;

    for (int k = 0; k < levels.length; k++) {
      final List<int> pairs = segments[k];
      if (pairs.isEmpty) continue;
      final double level = levels[k];
      for (int i = 0; i < pairs.length; i += 2) {
        final int a = pairs[i];
        final int b = pairs[i + 1];
        if (linkA[a] < 0) {
          linkA[a] = b;
        } else {
          linkB[a] = b;
        }
        if (linkA[b] < 0) {
          linkA[b] = a;
        } else {
          linkB[b] = a;
        }
      }

      Offset pointOn(int edge) {
        final int s = edge >> 1;
        final int row = s ~/ side;
        final int column = s - row * side;
        final double h0 = field.at(column, row);
        if (edge.isEven) {
          final double h1 = field.at(column + 1, row);
          final double t = _clamp01((level - h0) / (h1 - h0));
          return Offset(left + (column + t) * dx, top + row * dy);
        }
        final double h1 = field.at(column, row + 1);
        final double t = _clamp01((level - h0) / (h1 - h0));
        return Offset(left + column * dx, top + (row + t) * dy);
      }

      void walk(int start) {
        final List<Offset> points = <Offset>[];
        bool closed = false;
        int previous = -1;
        int current = start;
        while (true) {
          seen[current] = 1;
          final Offset p = pointOn(current);
          if (points.isEmpty || (p - points.last).distanceSquared > 1e-18) {
            points.add(p);
          }
          final int next =
              linkA[current] != previous ? linkA[current] : linkB[current];
          if (next < 0) break;
          if (next == start) {
            closed = true;
            break;
          }
          previous = current;
          current = next;
        }
        if (closed) {
          if (points.length > 1 &&
              (points.last - points.first).distanceSquared <= 1e-18) {
            points.removeLast();
          }
          if (points.length < 3) return;
          points.add(points.first);
        } else if (points.length < 3) {
          return;
        }
        lines.add(
          ContourLine._(level, index[k], closed, List<Offset>.unmodifiable(points)),
        );
      }

      // Lines that run off the edge of the region first, from one of their
      // ends, then whatever is left, which can only be closed rings.
      for (int i = 0; i < pairs.length; i++) {
        final int edge = pairs[i];
        if (seen[edge] == 0 && linkB[edge] < 0) walk(edge);
      }
      for (int i = 0; i < pairs.length; i++) {
        final int edge = pairs[i];
        if (seen[edge] == 0) walk(edge);
      }
      for (int i = 0; i < pairs.length; i++) {
        final int edge = pairs[i];
        linkA[edge] = -1;
        linkB[edge] = -1;
        seen[edge] = 0;
      }
    }
    return lines;
  }
}

/// A square grid of terrain samples, ready to be drawn as a shaded mesh.
class TerrainGrid {
  TerrainGrid._(this.n, this.region, this.heights, this.shades, this.forest);

  /// Cells per side. There are (n + 1) * (n + 1) samples, stored row by row
  /// from the top (north) edge down, west to east within a row.
  final int n;

  /// The part of the map the grid covers, in map units.
  final Rect region;

  /// Normalised height of each sample.
  final Float32List heights;

  /// Hillshade of each sample, 0..1, 0.5 on flat ground.
  final Float32List shades;

  /// Forest density of each sample, 0..1.
  final Float32List forest;

  /// Samples per side.
  int get side => n + 1;

  /// Index of a sample in [heights], [shades] and [forest].
  int indexOf(int column, int row) => row * (n + 1) + column;

  /// Map-unit position of a sample.
  Offset positionOf(int column, int row) => Offset(
        region.left + region.width * column / n,
        region.top + region.height * row / n,
      );
}

/// One contour line: a polyline of constant height.
class ContourLine {
  const ContourLine._(this.level, this.isIndex, this.closed, this.points);

  /// Normalised height of the line.
  final double level;

  /// True for every fifth level, which maps draw heavier.
  final bool isIndex;

  /// Whether the line is a ring. A ring repeats its first point at the end;
  /// an open line starts and ends on the edge of the region.
  final bool closed;

  /// The line in map units.
  final List<Offset> points;
}

/// Height samples over a region with one extra ring of samples around it, so
/// slopes on the edge can be measured the same way as inside.
class _Field {
  _Field(this.n, this.region, this._data) : _stride = n + 3;

  final int n;
  final Rect region;
  final Float64List _data;
  final int _stride;

  int get samples => _data.length;

  double at(int column, int row) => _data[(row + 1) * _stride + column + 1];

  /// The lowest and highest sample of each row of cells, rows r and r + 1 of
  /// the grid, gathered the first time they are asked for.
  late final Float64List _rowLow = _rows(low: true);
  late final Float64List _rowHigh = _rows(low: false);

  double rowLow(int row) => _rowLow[row];
  double rowHigh(int row) => _rowHigh[row];

  /// The lowest and highest sample of the grid, the outer ring left out.
  late final double low = _rowLow.fold(double.infinity, math.min);
  late final double high = _rowHigh.fold(double.negativeInfinity, math.max);

  Float64List _rows({required bool low}) {
    final Float64List lines = Float64List(n + 1);
    for (int row = 0; row <= n; row++) {
      double m = at(0, row);
      for (int column = 1; column <= n; column++) {
        final double h = at(column, row);
        if (low ? h < m : h > m) m = h;
      }
      lines[row] = m;
    }
    final Float64List rows = Float64List(n);
    for (int row = 0; row < n; row++) {
      final double a = lines[row];
      final double b = lines[row + 1];
      rows[row] = low ? (a < b ? a : b) : (a > b ? a : b);
    }
    return rows;
  }
}

/// A small least-recently-used cache.
class _Lru<K, V> {
  _Lru(this.capacity);

  final int capacity;
  final LinkedHashMap<K, V> _map = LinkedHashMap<K, V>();

  V? get(K key) {
    final V? value = _map.remove(key);
    if (value != null) _map[key] = value;
    return value;
  }

  void put(K key, V value) {
    _map[key] = value;
    if (_map.length > capacity) _map.remove(_map.keys.first);
  }

  void clear() => _map.clear();
}
