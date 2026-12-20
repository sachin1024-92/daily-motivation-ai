import 'dart:math' as math;
import 'dart:typed_data';

/// Seeded lattice noise and the small scalar helpers the terrain is built
/// from.
///
/// Everything here is a pure function of its arguments. There is no
/// `dart:math` Random and no state, so the same inputs give bit-identical
/// results on every call. All integer arithmetic stays below 2^53, which keeps
/// the web build (where ints are doubles) in step with the VM.

const int _mask32 = 0xFFFFFFFF;

/// 32-bit multiply that never leaves the exactly representable integer range.
int _mul32(int a, int b) =>
    ((a * (b & 0xFFFF)) + (((a * (b >>> 16)) & 0xFFFF) << 16)) & _mask32;

/// Avalanches 32 bits (the murmur3 finaliser).
int mix32(int h) {
  h &= _mask32;
  h ^= h >>> 16;
  h = _mul32(h, 0x85EBCA6B);
  h ^= h >>> 13;
  h = _mul32(h, 0xC2B2AE35);
  h ^= h >>> 16;
  return h;
}

/// Hash of a lattice point: 32 well mixed bits.
int hashLattice(int x, int y, int seed) =>
    mix32(seed + x * 73939 + y * 104729);

/// A stream of unrelated seeds derived from one seed.
int subSeed(int seed, int index) => mix32(mix32(seed) + index * 0x9E37);

/// Uniform value in 0..1 derived from a seed, for one-off choices.
double unitFromSeed(int seed, int index) =>
    (subSeed(seed, index) & 0xFFFFFF) / 0x1000000;

const int _directions = 64;

final Float64List _dirX = Float64List.fromList(<double>[
  for (int i = 0; i < _directions; i++)
    math.cos((i + 0.5) * 2 * math.pi / _directions),
]);

final Float64List _dirY = Float64List.fromList(<double>[
  for (int i = 0; i < _directions; i++)
    math.sin((i + 0.5) * 2 * math.pi / _directions),
]);

/// Smooth 2D noise, roughly in -1..1, with features about one unit across.
///
/// Classic gradient noise is zero on every lattice point, which makes its
/// ridges and zero lines snap to the grid. Each corner here also carries a
/// random offset, so nothing is pinned and the lattice does not show.
double latticeNoise(double x, double y, int seed) {
  final double xf = x.floorToDouble();
  final double yf = y.floorToDouble();
  final int ix = xf.toInt();
  final int iy = yf.toInt();
  final double fx = x - xf;
  final double fy = y - yf;
  final double u = fx * fx * fx * (fx * (fx * 6 - 15) + 10);
  final double v = fy * fy * fy * (fy * (fy * 6 - 15) + 10);

  final int h00 = hashLattice(ix, iy, seed);
  final int h10 = hashLattice(ix + 1, iy, seed);
  final int h01 = hashLattice(ix, iy + 1, seed);
  final int h11 = hashLattice(ix + 1, iy + 1, seed);

  final double n00 = _corner(h00, fx, fy);
  final double n10 = _corner(h10, fx - 1, fy);
  final double n01 = _corner(h01, fx, fy - 1);
  final double n11 = _corner(h11, fx - 1, fy - 1);

  final double top = n00 + (n10 - n00) * u;
  final double bottom = n01 + (n11 - n01) * u;
  return (top + (bottom - top) * v) * _latticeScale;
}

/// Brings the 99.9th percentile of [latticeNoise] to about one.
const double _latticeScale = 1.52;

double _corner(int h, double dx, double dy) {
  final int d = h & (_directions - 1);
  final double offset = ((h >>> 8) & 0xFFFF) / 65535.0 - 0.5;
  return offset * 0.7 + _dirX[d] * dx + _dirY[d] * dy;
}

/// Hermite step from 0 at [a] to 1 at [b].
double smoothstep(double a, double b, double x) {
  if (a == b) return x < a ? 0 : 1;
  double t = (x - a) / (b - a);
  if (t <= 0) return 0;
  if (t >= 1) return 1;
  t = t * t * (3 - 2 * t);
  return t;
}

/// Absolute value with the crease at zero rounded off over about [k].
double softAbs(double x, double k) => math.sqrt(x * x + k * k) - k;

/// The smaller of [a] and [b] with the corner where they cross rounded off
/// over about [k]: the slope never jumps, and the result is never more than
/// k / 4 below the true minimum.
double softMin(double a, double b, double k) {
  final double m = a < b ? a : b;
  final double h = k - (a - b).abs();
  return h > 0 ? m - h * h / (4 * k) : m;
}

/// [t] held within 0..1, with both corners rounded off over [k] on either
/// side (k at most 0.5), so that the slope never jumps.
double softUnit(double t, double k) {
  if (t <= -k) return 0;
  if (t < k) return (t + k) * (t + k) / (4 * k);
  if (t <= 1 - k) return t;
  if (t < 1 + k) return 1 - (1 + k - t) * (1 + k - t) / (4 * k);
  return 1;
}
