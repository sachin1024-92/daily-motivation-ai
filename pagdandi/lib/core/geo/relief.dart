import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pagdandi/core/geo/noise.dart';

/// The base relief of a terrain: seeded procedural ground, before landforms
/// are added on top.
///
/// Plain layered noise gives hills that look like blobs, with valleys that
/// lead nowhere. Real ground is carved by water, so this builds the two
/// together:
///
///  1. A warped, low-frequency noise field (a few octaves, plus a ridged
///     octave on rugged ground) is the envelope: where the country is high
///     and where it is low.
///  2. A jittered lattice of nodes is laid over it. Every node sends a stream
///     to its steepest lower neighbour, which gives a branching network of
///     valley lines that always runs downhill and ends in a basin or leaves
///     the map.
///  3. The ground rises away from those lines. Where the slopes of two
///     valleys meet there is a ridge, with spurs between side streams and a
///     saddle wherever two valley heads face each other.
///  4. A second, finer network cuts gullies into the slopes, and a little
///     plain noise roughens what is left.
///
/// Everything is a pure function of the seed. The lattice is only cached,
/// block by block, never stored as state that could change the answer.
class Relief {
  /// [landforms] are (x, y, 1 / (2 * radius^2), height) quadruples in map
  /// units. They are not added here; they only steer the streams, so that
  /// water runs off a hill that was placed by hand and into a basin.
  Relief(int seed, double roughness, Float64List landforms)
      : this._(
          seed,
          roughness.isNaN ? 0.5 : roughness.clamp(0.0, 1.0),
          landforms,
        );

  Relief._(int seed, double r, this._forms)
      : _sWarp = subSeed(seed, 1),
        _sMacro = subSeed(seed, 2),
        _sNode = subSeed(seed, 3),
        _sFine = subSeed(seed, 4),
        _sSlope = subSeed(seed, 5),
        _sDetail = subSeed(seed, 6),
        _ox = 16 + unitFromSeed(seed, 20) * 32,
        _oy = 16 + unitFromSeed(seed, 21) * 32,
        _cells = 6.2 + 1.4 * r,
        _macro = 1.7 / (6.2 + 1.4 * r),
        _ridged = 0.55 * r,
        _slopeBase = 0.36 * (0.8 + 0.35 * r),
        _slopeGain = 0.38 * (0.8 + 0.35 * r),
        _concave = 0.25 + 0.3 * r,
        _floorSoft = 0.26 * (1 - r) + 0.04,
        _crestSoft = 0.13 * math.pow(1 - r, 1.5) + 0.05,
        _gully = 0.05 + 0.5 * math.pow(r, 1.2),
        _detail = 0.004 + 0.012 * r;

  final Float64List _forms;
  final int _sWarp;
  final int _sMacro;
  final int _sNode;
  final int _sFine;
  final int _sSlope;
  final int _sDetail;
  final double _ox;
  final double _oy;

  /// Stream lattice cells per map unit.
  final double _cells;

  /// Frequency of the envelope, in cycles per lattice cell.
  final double _macro;
  final double _ridged;
  final double _slopeBase;
  final double _slopeGain;
  final double _concave;
  final double _floorSoft;
  final double _crestSoft;
  final double _gully;
  final double _detail;

  static const double _floorLow = 0.06;
  static const double _floorSpan = 0.5;

  /// Distance from a stream, in lattice cells, over which gullies ease in.
  static const double _gullyEase = 0.05;

  // ------------------------------------------------------------- the surface

  /// Base height at a map point, about 0..1.
  double heightAt(double x, double y) {
    final double px = x * _cells + _ox;
    final double py = y * _cells + _oy;
    final double qx = px + _warpX(px, py);
    final double qy = py + _warpY(px, py);

    final double slopes = 1 +
        0.28 * latticeNoise(qx * 0.37 + 11.3, qy * 0.37 - 5.9, _sSlope);
    final double h1 = _main(qx, qy, slopes);
    final double reach = _lastReach;

    // Gullies deepen with the distance from the stream they run down to.
    // That distance folds sharply at the stream itself, and where a gully
    // runs along the stream the fold would come through as a crest down the
    // middle of the valley floor, the stream sitting on top of it. Easing the
    // depth in over the last twentieth of a cell keeps the floor round.
    final double depth = _gully *
        (_slopeBase + 0.5 * _slopeGain) *
        slopes *
        reach *
        smoothstep(0, _gullyEase, reach) *
        (1 - 0.45 * smoothstep(0.3, 0.75, reach));
    // The gully network is consulted wherever the cut could be non-zero. A
    // cut-off on small depths, however tempting as a shortcut, leaves a step
    // in the ground along every valley floor.
    double cut = 0;
    if (depth > 0) {
      final double n = 1 - softAbs(_fineDistance(qx, qy), 0.02) / 0.19;
      if (n > 0) cut = depth * n * n;
    }

    final double d = latticeNoise(
          2.3 * qx + 1.1 * qy,
          -1.1 * qx + 2.3 * qy,
          _sDetail,
        ) +
        0.5 *
            latticeNoise(
              4.9 * qx - 2.6 * qy + 3.7,
              2.6 * qx + 4.9 * qy - 9.1,
              _sDetail ^ 0x3C6EF372,
            );
    return h1 - cut + _detail * d;
  }

  /// Drops the cached lattice. The next call simply rebuilds what it needs.
  void release() {
    _mainBlocks.clear();
    _fineBlocks.clear();
    for (int i = 0; i < 4; i++) {
      _mainSlotKey[i] = -1;
      _mainSlot[i] = null;
      _fineSlotKey[i] = -1;
      _fineSlot[i] = null;
    }
  }

  // ------------------------------------------------------------------- warp

  double _warpX(double px, double py) =>
      1.0 * latticeNoise(px * 0.13 + 31.7, py * 0.13 - 8.3, _sWarp) +
      0.14 * latticeNoise(px * 0.6 - 3.1, py * 0.6 + 12.9, _sWarp ^ 0x1B873593) +
      0.035 * latticeNoise(px * 1.4 + 9.2, py * 1.4 - 21.5, _sWarp ^ 0x7FEB352D);

  double _warpY(double px, double py) =>
      1.0 * latticeNoise(px * 0.13 - 17.1, py * 0.13 + 42.9, _sWarp ^ 0x5BD1E995) +
      0.14 * latticeNoise(px * 0.6 + 27.4, py * 0.6 - 6.6, _sWarp ^ 0x2545F491) +
      0.035 * latticeNoise(px * 1.4 - 14.8, py * 1.4 + 5.3, _sWarp ^ 0x846CA68B);

  /// Sum of the landforms at a point given in warped lattice coordinates.
  double _landformsAt(double qx, double qy) {
    final Float64List forms = _forms;
    if (forms.isEmpty) return 0;
    // Undo the warp: it is a gentle one, so a few rounds of fixed-point
    // iteration land on the map point that warps to (qx, qy).
    double px = qx;
    double py = qy;
    for (int i = 0; i < 4; i++) {
      final double nx = qx - _warpX(px, py);
      final double ny = qy - _warpY(px, py);
      px = nx;
      py = ny;
    }
    final double x = (px - _ox) / _cells;
    final double y = (py - _oy) / _cells;
    double sum = 0;
    for (int i = 0; i < forms.length; i += 4) {
      final double dx = x - forms[i];
      final double dy = y - forms[i + 1];
      sum += forms[i + 3] * math.exp(-(dx * dx + dy * dy) * forms[i + 2]);
    }
    return sum;
  }

  // --------------------------------------------------------------- envelope

  /// Where the country is high (1) and low (0), in warped lattice coordinates.
  double _envelope(double qx, double qy) {
    final double u = qx * _macro;
    final double v = qy * _macro;
    double m = 0.72 * latticeNoise(u, v, _sMacro) +
        0.33 *
            latticeNoise(
              1.69 * u - 1.2 * v + 7.3,
              1.2 * u + 1.69 * v - 3.9,
              _sMacro ^ 0x68E31DA4,
            );
    if (_ridged > 0) {
      final double crest = 1 -
          latticeNoise(
            0.83 * u + 0.93 * v - 13.3,
            -0.93 * u + 0.83 * v + 23.7,
            _sMacro ^ 0x3243F6A8,
          ).abs();
      m += _ridged * 1.4 * (crest * crest - 0.42);
    }
    m *= 1.8;
    return 0.5 + 0.5 * m / math.sqrt(1 + m * m);
  }

  // ------------------------------------------------------- the main streams

  static const int _side = 16;
  static const int _mainStride = 7;
  static const double _jitter = 0.6;
  static const double _reachSoft = 0.15;
  static const double _wallFrom = 2.6;
  static const double _wallTo = 3.2;

  final Map<int, Float64List> _mainBlocks = <int, Float64List>{};
  final List<Float64List?> _mainSlot = List<Float64List?>.filled(4, null);
  final List<int> _mainSlotKey = <int>[-1, -1, -1, -1];

  double _lastReach = 0;

  /// Scratch for the valley-side heights of the 7 x 7 nodes around a point.
  final Float64List _sides = Float64List(49);

  static int _blockKey(int bi, int bj) =>
      (bi + 0x100000) * 0x200000 + (bj + 0x100000);

  Float64List _mainBlock(int bi, int bj) {
    final int key = _blockKey(bi, bj);
    final int slot = (bi & 1) | ((bj & 1) << 1);
    if (_mainSlotKey[slot] == key) return _mainSlot[slot]!;
    Float64List? block = _mainBlocks[key];
    if (block == null) {
      block = _buildMainBlock(bi, bj);
      if (_mainBlocks.length >= 24) _mainBlocks.clear();
      _mainBlocks[key] = block;
    }
    _mainSlotKey[slot] = key;
    _mainSlot[slot] = block;
    return block;
  }

  Float64List _buildMainBlock(int bi, int bj) {
    const int pad = _side + 2;
    final Float64List xs = Float64List(pad * pad);
    final Float64List ys = Float64List(pad * pad);
    final Float64List es = Float64List(pad * pad);
    final Float64List order = Float64List(pad * pad);
    final int i0 = bi * _side - 1;
    final int j0 = bj * _side - 1;
    for (int j = 0; j < pad; j++) {
      for (int i = 0; i < pad; i++) {
        final int h = hashLattice(i0 + i, j0 + j, _sNode);
        final double x =
            i0 + i + 0.5 + _jitter * ((h & 0xFFFF) / 65535.0 - 0.5);
        final double y =
            j0 + j + 0.5 + _jitter * (((h >>> 16) & 0xFFFF) / 65535.0 - 0.5);
        final double e = _envelope(x, y);
        final int k = j * pad + i;
        xs[k] = x;
        ys[k] = y;
        es[k] = e;
        // Streams follow the ground as it will finally be, landforms
        // included, with a hair of noise so that no two nodes ever tie.
        order[k] = _floorLow +
            _floorSpan * e +
            _landformsAt(x, y) +
            1e-7 * (hashLattice(i0 + i, j0 + j, _sNode ^ 0x7F4A7C15) & 0xFF);
      }
    }
    final Float64List block = Float64List(_side * _side * _mainStride);
    for (int j = 0; j < _side; j++) {
      for (int i = 0; i < _side; i++) {
        final int k = (j + 1) * pad + i + 1;
        int target = k;
        double steepest = 0;
        for (int dj = -1; dj <= 1; dj++) {
          for (int di = -1; di <= 1; di++) {
            if (di == 0 && dj == 0) continue;
            final int n = k + dj * pad + di;
            final double dx = xs[n] - xs[k];
            final double dy = ys[n] - ys[k];
            final double fall =
                (order[k] - order[n]) / math.sqrt(dx * dx + dy * dy);
            if (fall > steepest) {
              steepest = fall;
              target = n;
            }
          }
        }
        final double ex = xs[target] - xs[k];
        final double ey = ys[target] - ys[k];
        final double len2 = ex * ex + ey * ey;
        final int o = (j * _side + i) * _mainStride;
        block[o] = xs[k];
        block[o + 1] = ys[k];
        block[o + 2] = ex;
        block[o + 3] = ey;
        block[o + 4] = len2 > 0 ? 1 / len2 : 0;
        block[o + 5] = es[k];
        block[o + 6] = es[target] - es[k];
      }
    }
    return block;
  }

  /// The ground shaped by the main streams alone. Also leaves the distance to
  /// the nearest stream in [_lastReach].
  double _main(double qx, double qy, double slopes) {
    final int ci = qx.floor();
    final int cj = qy.floor();
    final double soft = _floorSoft;
    final double concave = _concave;
    double v1 = double.infinity;
    double v2 = double.infinity;
    double v3 = double.infinity;
    double n1 = double.infinity;
    double n2 = double.infinity;
    double n3 = double.infinity;
    int count = 0;
    for (int j = cj - 3; j <= cj + 3; j++) {
      final int lj = j % _side;
      final int bj = (j - lj) ~/ _side;
      for (int i = ci - 3; i <= ci + 3; i++) {
        final int li = i % _side;
        final Float64List block = _mainBlock((i - li) ~/ _side, bj);
        final int o = (lj * _side + li) * _mainStride;
        final double rx = qx - block[o];
        final double ry = qy - block[o + 1];
        final double ex = block[o + 2];
        final double ey = block[o + 3];
        final double along = (rx * ex + ry * ey) * block[o + 4];
        final double t = along < 0 ? 0 : (along > 1 ? 1 : along);
        final double dx = rx - t * ex;
        final double dy = ry - t * ey;
        final double d = math.sqrt(dx * dx + dy * dy);
        if (d < n1) {
          n3 = n2;
          n2 = n1;
          n1 = d;
        } else if (d < n2) {
          n3 = n2;
          n2 = d;
        } else if (d < n3) {
          n3 = d;
        }
        // The floor follows the envelope along the stream. Held with a plain
        // clamp past the ends of the segment it would crease the ground
        // along the lines through every node, so the ends are rounded off.
        final double e = block[o + 5] + softUnit(along, 0.25) * block[o + 6];
        // Big rivers in the low country get a flat floor to run on.
        final double wide = smoothstep(0.45, 0.15, e);
        double away = d - 0.3 * wide * wide;
        if (away < 0) away = 0;
        away = math.sqrt(away * away + soft * soft) - soft;
        double v = _floorLow +
            _floorSpan * e +
            (_slopeBase + _slopeGain * e) *
                slopes *
                away *
                (1 + concave * away);
        // Every node outside the window is more than 3.2 cells away. Walling
        // each node off between 2.6 and 3.2 cells means such a node could
        // never have shaped the ground here, so the window edge never shows.
        final double r2 = rx * rx + ry * ry;
        if (r2 > _wallFrom * _wallFrom) {
          v += smoothstep(_wallFrom, _wallTo, math.sqrt(r2));
        }
        _sides[count++] = v;
        if (v < v1) {
          v3 = v2;
          v2 = v1;
          v1 = v;
        } else if (v < v2) {
          v3 = v2;
          v2 = v;
        } else if (v < v3) {
          v3 = v;
        }
      }
    }
    // The distance to the nearest stream, without the crease a plain minimum
    // has where the nearest stream changes (it sets the depth of gullies).
    _lastReach = math.max(0, softMin(softMin(n1, n2, _reachSoft), n3, _reachSoft));
    // Round the crest where two valley sides meet; where a third comes
    // within reach, every side in reach is rounded in alike.
    final double k = _crestSoft;
    double h = v1;
    final double gap = k - (v2 - h);
    if (gap > 0) h -= gap * gap / (4 * k);
    if (v3 - h >= k) return h;
    return _crest(h, v1, count, k);
  }

  /// Rounds a crest where three or more valley sides come within [k].
  ///
  /// The two-sided rounding in [_main] is the root h of
  /// `sum w(sqrt((v - h) / k)) = 1` over the sides, with
  /// `w(s) = 1 - 3s^2 + 2s^3` up to s = 1 and nothing beyond. Solving that same
  /// equation over every side in reach treats the sides alike and lets each
  /// one fade in smoothly. Rounding in a third side after the first two, as a
  /// nested blend does, folds the ground into straight creases wherever the
  /// second- and third-lowest sides, or the third and fourth, trade places,
  /// and those creases show on the map when it is zoomed in.
  double _crest(double from, double v1, int count, double k) {
    int m = 0;
    for (int i = 0; i < count; i++) {
      final double v = _sides[i];
      if (v < v1 + k) _sides[m++] = v;
    }
    // The sum grows with h and is convex in it, and [from], the two-sided
    // answer, lies above the root, so Newton's method walks straight down.
    double h = from;
    for (int i = 0; i < 40; i++) {
      double sum = -1;
      double rate = 0;
      for (int c = 0; c < m; c++) {
        final double x = (_sides[c] - h) / k;
        if (x >= 1) continue;
        final double s = math.sqrt(x);
        sum += 1 - x * (3 - 2 * s);
        rate += 3 * (1 - s);
      }
      final double step = sum * k / rate;
      h -= step;
      if (step < 1e-13) break;
    }
    return h;
  }

  // ------------------------------------------------------------ the gullies

  static const int _fineStride = 5;
  static const int _finePerCell = 3;

  final Map<int, Float32List> _fineBlocks = <int, Float32List>{};
  final List<Float32List?> _fineSlot = List<Float32List?>.filled(4, null);
  final List<int> _fineSlotKey = <int>[-1, -1, -1, -1];

  Float32List _fineBlock(int bi, int bj) {
    final int key = _blockKey(bi, bj);
    final int slot = (bi & 1) | ((bj & 1) << 1);
    if (_fineSlotKey[slot] == key) return _fineSlot[slot]!;
    Float32List? block = _fineBlocks[key];
    if (block == null) {
      block = _buildFineBlock(bi, bj);
      if (_fineBlocks.length >= 64) _fineBlocks.clear();
      _fineBlocks[key] = block;
    }
    _fineSlotKey[slot] = key;
    _fineSlot[slot] = block;
    return block;
  }

  Float32List _buildFineBlock(int bi, int bj) {
    const int pad = _side + 2;
    final Float64List xs = Float64List(pad * pad);
    final Float64List ys = Float64List(pad * pad);
    final Float64List hs = Float64List(pad * pad);
    final int i0 = bi * _side - 1;
    final int j0 = bj * _side - 1;
    for (int j = 0; j < pad; j++) {
      for (int i = 0; i < pad; i++) {
        final int h = hashLattice(i0 + i, j0 + j, _sFine);
        final double x =
            (i0 + i + 0.5 + _jitter * ((h & 0xFFFF) / 65535.0 - 0.5)) /
                _finePerCell;
        final double y = (j0 +
                j +
                0.5 +
                _jitter * (((h >>> 16) & 0xFFFF) / 65535.0 - 0.5)) /
            _finePerCell;
        final int k = j * pad + i;
        xs[k] = x;
        ys[k] = y;
        hs[k] = _main(x, y, 1) + _landformsAt(x, y);
      }
    }
    final Float32List block = Float32List(_side * _side * _fineStride);
    for (int j = 0; j < _side; j++) {
      for (int i = 0; i < _side; i++) {
        final int k = (j + 1) * pad + i + 1;
        int target = k;
        double steepest = 0;
        for (int dj = -1; dj <= 1; dj++) {
          for (int di = -1; di <= 1; di++) {
            if (di == 0 && dj == 0) continue;
            final int n = k + dj * pad + di;
            final double dx = xs[n] - xs[k];
            final double dy = ys[n] - ys[k];
            final double fall = (hs[k] - hs[n]) / math.sqrt(dx * dx + dy * dy);
            if (fall > steepest) {
              steepest = fall;
              target = n;
            }
          }
        }
        final double ex = xs[target] - xs[k];
        final double ey = ys[target] - ys[k];
        final double len2 = ex * ex + ey * ey;
        final int o = (j * _side + i) * _fineStride;
        block[o] = xs[k];
        block[o + 1] = ys[k];
        block[o + 2] = ex;
        block[o + 3] = ey;
        block[o + 4] = len2 > 0 ? 1 / len2 : 0;
      }
    }
    return block;
  }

  /// Distance to the nearest gully line, in lattice cells, with the crease
  /// where the nearest line changes rounded off: a plain minimum folds the
  /// slopes between gullies like crumpled paper.
  double _fineDistance(double qx, double qy) {
    final int ci = (qx * _finePerCell).floor();
    final int cj = (qy * _finePerCell).floor();
    double s1 = double.infinity;
    double s2 = double.infinity;
    double s3 = double.infinity;
    for (int j = cj - 2; j <= cj + 2; j++) {
      final int lj = j % _side;
      final int bj = (j - lj) ~/ _side;
      for (int i = ci - 2; i <= ci + 2; i++) {
        final int li = i % _side;
        final Float32List block = _fineBlock((i - li) ~/ _side, bj);
        final int o = (lj * _side + li) * _fineStride;
        final double rx = qx - block[o];
        final double ry = qy - block[o + 1];
        final double ex = block[o + 2];
        final double ey = block[o + 3];
        double t = (rx * ex + ry * ey) * block[o + 4];
        if (t < 0) {
          t = 0;
        } else if (t > 1) {
          t = 1;
        }
        final double dx = rx - t * ex;
        final double dy = ry - t * ey;
        final double d2 = dx * dx + dy * dy;
        if (d2 < s1) {
          s3 = s2;
          s2 = s1;
          s1 = d2;
        } else if (d2 < s2) {
          s3 = s2;
          s2 = d2;
        } else if (d2 < s3) {
          s3 = d2;
        }
      }
    }
    final double d = softMin(
      softMin(math.sqrt(s1), math.sqrt(s2), _gullySoft),
      math.sqrt(s3),
      _gullySoft,
    );
    return d > 0 ? d : 0;
  }

  static const double _gullySoft = 0.06;
}
