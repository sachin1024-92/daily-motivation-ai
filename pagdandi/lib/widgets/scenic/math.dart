part of '../scenic.dart';

const double _tau = math.pi * 2;

/// 32-bit multiply that stays exact where ints are doubles (the web build).
int _mul32(int a, int b) {
  final lo = (a & 0xFFFF) * b;
  final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
  return (lo + hi) & 0xFFFFFFFF;
}

/// Integer hash with good avalanche; the root of all randomness in a scene.
int _hash32(int x) {
  x &= 0xFFFFFFFF;
  x ^= x >>> 16;
  x = _mul32(x, 0x7feb352d);
  x ^= x >>> 15;
  x = _mul32(x, 0x846ca68b);
  x ^= x >>> 16;
  return x;
}

/// Uniform value in [0, 1) addressed by a hashed seed, a stream and an index.
///
/// Addressing instead of drawing from a sequence keeps every part of a
/// picture independent: switching a feature on never reshuffles the ridges.
double _rnd(int seedHash, int stream, [int i = 0]) {
  final s = _hash32(seedHash ^ (stream & 0xFFFFFFFF));
  return _hash32(s ^ (i & 0xFFFFFFFF)) / 4294967296.0;
}

double _smooth(double t) => t * t * (3 - 2 * t);

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// 0 below [a], 1 above [b], smooth in between.
double _step(double a, double b, double x) {
  if (a == b) return x < a ? 0 : 1;
  return _smooth(_clamp01((x - a) / (b - a)));
}

/// Value noise in [0, 1]. Smooth by default; [angular] joins the lattice
/// values with straight lines, which reads as rock facets.
double _noise(int seedHash, int stream, double x, {bool angular = false}) {
  final i = x.floor();
  final f = x - i;
  final a = _rnd(seedHash, stream, i);
  final b = _rnd(seedHash, stream, i + 1);
  return a + (b - a) * (angular ? f : _smooth(f));
}

/// Fractal sum of [_noise] octaves, normalised to [0, 1].
double _fbm(
  int seedHash,
  int stream,
  double x, {
  int octaves = 4,
  double gain = 0.5,
  double lacunarity = 2.03,
  bool angular = false,
}) {
  var amp = 1.0;
  var sum = 0.0;
  var norm = 0.0;
  var f = 1.0;
  for (var o = 0; o < octaves; o++) {
    sum += amp * _noise(seedHash, stream + o * 131, x * f, angular: angular);
    norm += amp;
    amp *= gain;
    f *= lacunarity;
  }
  return sum / norm;
}

// ---------------------------------------------------------------------------
// Colour. Mixing happens in Oklab so that a green hill fading into a peach
// haze passes through soft blue-greys instead of mud.
// ---------------------------------------------------------------------------

double _toLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _toSrgb(double c) {
  final v = c <= 0.0031308
      ? c * 12.92
      : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
  return _clamp01(v);
}

double _cbrt(double v) =>
    v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

class _Lab {
  const _Lab(this.l, this.a, this.b, this.alpha);

  factory _Lab.of(Color c) {
    final r = _toLinear(c.r);
    final g = _toLinear(c.g);
    final b = _toLinear(c.b);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return _Lab(
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
      c.a,
    );
  }

  final double l;
  final double a;
  final double b;
  final double alpha;

  Color toColor() {
    final l_ = l + 0.3963377774 * a + 0.2158037573 * b;
    final m_ = l - 0.1055613458 * a - 0.0638541728 * b;
    final s_ = l - 0.0894841775 * a - 1.2914855480 * b;
    final lc = l_ * l_ * l_;
    final mc = m_ * m_ * m_;
    final sc = s_ * s_ * s_;
    return Color.from(
      alpha: _clamp01(alpha),
      red: _toSrgb(4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc),
      green: _toSrgb(-1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc),
      blue: _toSrgb(-0.0041960863 * lc - 0.7034186147 * mc + 1.7076147010 * sc),
    );
  }
}

/// Perceptual mix of two colours; [t] = 0 gives [x], 1 gives [y].
Color _mix(Color x, Color y, double t) {
  if (t <= 0) return x;
  if (t >= 1) return y;
  final p = _Lab.of(x);
  final q = _Lab.of(y);
  return _Lab(
    _lerp(p.l, q.l, t),
    _lerp(p.a, q.a, t),
    _lerp(p.b, q.b, t),
    _lerp(p.alpha, q.alpha, t),
  ).toColor();
}

/// Shifts perceptual lightness by [dl] (about -0.3 .. 0.3) and scales chroma.
Color _tone(Color c, {double dl = 0, double chroma = 1}) {
  final p = _Lab.of(c);
  return _Lab(
    _clamp01(p.l + dl),
    p.a * chroma,
    p.b * chroma,
    p.alpha,
  ).toColor();
}

Color _alpha(Color c, double a) => c.withValues(alpha: a);

/// Samples an evenly spaced colour ramp at [t] in 0..1.
Color _ramp(List<Color> stops, double t) {
  final x = _clamp01(t) * (stops.length - 1);
  final i = math.min(x.floor(), stops.length - 2);
  return _mix(stops[i], stops[i + 1], x - i);
}

/// WCAG relative luminance.
double _luminance(Color c) =>
    0.2126 * _toLinear(c.r) + 0.7152 * _toLinear(c.g) + 0.0722 * _toLinear(c.b);
