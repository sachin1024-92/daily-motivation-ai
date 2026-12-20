import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color, Rect;

import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// The colours a drawn map is made of, derived once per theme from the map
/// tokens in [PgColors], so every map in the app shares one look.
class MapStyle {
  MapStyle._(this.colors)
    : shadow = colors.isDark
          ? Color.lerp(colors.mapHalo, colors.mapWater, 0.18)!
          : Color.lerp(colors.mapLabel, colors.mapWaterLine, 0.32)!,
      highlight = colors.isDark
          ? Color.lerp(colors.mapLabel, colors.mapSnow, 0.4)!
          : Color.lerp(colors.mapSnow, colors.mapHalo, 0.35)!,
      snowShadow = colors.isDark
          ? Color.lerp(colors.mapWaterLine, colors.mapHalo, 0.55)!
          : Color.lerp(colors.mapWaterLine, colors.mapLabel, 0.38)!,
      contourInk = colors.mapContour,
      glacierInk = Color.lerp(colors.mapContour, colors.mapWaterLine, 0.7)!,
      contourLabel = Color.lerp(
        colors.mapContour,
        colors.mapLabel,
        colors.isDark ? 0.25 : 0.45,
      )!,
      trailInk = colors.mapLabel;

  /// The style for [colors]. Equal palettes share one style object.
  factory MapStyle.of(PgColors colors) =>
      _styles[colors] ??= MapStyle._(colors);

  static final Expando<MapStyle> _styles = Expando<MapStyle>('map style');

  final PgColors colors;

  bool get dark => colors.isDark;

  /// Tone that slopes facing away from the light are mixed towards.
  final Color shadow;

  /// Tone that slopes facing the light are mixed towards.
  final Color highlight;

  /// Shadow tone on snow, a little bluer than on bare ground.
  final Color snowShadow;

  /// Contour lines on open ground.
  final Color contourInk;

  /// Contour lines above the snowline.
  final Color glacierInk;

  /// Altitude figures along index contours.
  final Color contourLabel;

  /// Lines of the trail network.
  final Color trailInk;

  /// Opacity of ordinary contour lines.
  double get contourAlpha => dark ? 0.34 : 0.36;

  /// Opacity of index contour lines.
  double get indexAlpha => dark ? 0.56 : 0.6;

  /// Most a slope is mixed towards [shadow]. On the dark map this is how
  /// much of its own colour a shaded slope loses instead.
  double get maxShadow => dark ? 0.4 : 0.36;

  /// Most a slope is mixed towards [highlight]. On the dark map this is how
  /// much brighter a lit slope gets, in its own hue.
  double get maxHighlight => dark ? 0.46 : 0.55;
}

/// Facts about a terrain that every map of it needs: its usual height range
/// and how steep it usually is. Measured once per terrain.
class TerrainStats {
  TerrainStats._(this.low, this.high, this.typicalSlope);

  /// Stats of [terrain], measured on first use and then remembered.
  factory TerrainStats.of(Terrain terrain) =>
      _stats[terrain] ??= _measure(terrain);

  static final Expando<TerrainStats> _stats = Expando<TerrainStats>('stats');

  /// Heights below which and above which only a few percent of the ground
  /// lies. The colour ramp runs between them.
  final double low;
  final double high;

  /// Median slope, in normalised height per map unit, sampled coarsely.
  final double typicalSlope;

  static TerrainStats _measure(Terrain terrain) {
    const int n = 48;
    const Rect area = Rect.fromLTWH(-0.25, -0.25, 1.5, 1.5);
    final TerrainGrid grid = terrain.grid(n: n, region: area);
    final Float32List h = grid.heights;
    final List<double> heights = <double>[for (final double v in h) v]..sort();
    final double low = heights[(heights.length * 0.03).floor()];
    final double high = heights[(heights.length * 0.97).floor()];
    final int side = n + 1;
    final double step = area.width / n;
    final List<double> slopes = <double>[];
    for (int row = 1; row < n; row++) {
      for (int column = 1; column < n; column++) {
        final int i = row * side + column;
        final double gx = (h[i + 1] - h[i - 1]) / (2 * step);
        final double gy = (h[i + side] - h[i - side]) / (2 * step);
        slopes.add(math.sqrt(gx * gx + gy * gy));
      }
    }
    slopes.sort();
    final double typical = slopes.isEmpty ? 1 : slopes[slopes.length ~/ 2];
    return TerrainStats._(
      low,
      high > low + 0.05 ? high : low + 0.05,
      typical.isFinite && typical > 0.2 ? typical : 0.2,
    );
  }
}

/// Turns terrain samples into ground colours for one terrain in one style:
/// a height tint chosen by the terrain's [TerrainLook], forest, rock and
/// snow, and a gentle relief shade lit from the north-west.
class GroundRamp {
  GroundRamp._(this.style, this.spec, TerrainStats stats)
    : _water = spec.waterLevel > 0 ? spec.waterLevel : double.negativeInfinity,
      _snow = spec.snowline,
      _low = math.max(stats.low, spec.waterLevel > 0 ? spec.waterLevel : -9),
      _relief = 0.24 / math.sqrt(math.max(1.0, stats.typicalSlope)),
      _forestK = style.dark ? 0.66 : 0.85 {
    final double top = math.max(stats.high, _low + 0.05);
    _span = top - _low;
    final PgColors c = style.colors;
    final (Color, Color) base = switch (spec.look) {
      TerrainLook.dry => (c.mapDry, c.mapDryHigh),
      _ => (c.mapLand, c.mapLandHigh),
    };
    _lowC = _rgb(base.$1);
    _highC = _rgb(base.$2);
    _forestC = _rgb(c.mapForest);
    _rockC = _rgb(c.mapRock);
    // Full-strength snow would glare out of a dark map. It is dimmed towards
    // the halo, a neutral grey: dimmed towards blue it reads as a lake.
    _snowC = _rgb(style.dark ? Color.lerp(c.mapSnow, c.mapHalo, 0.3)! : c.mapSnow);
    _sandC = _rgb(c.mapSand);
    _shadowC = _rgb(style.shadow);
    _snowShadowC = _rgb(style.snowShadow);
    _lightC = _rgb(style.highlight);
  }

  /// The ramp of [spec]'s terrain in [style].
  factory GroundRamp.of(MapStyle style, Terrain terrain) {
    final Map<MapStyle, GroundRamp> byStyle = _ramps[terrain] ??=
        <MapStyle, GroundRamp>{};
    return byStyle[style] ??= GroundRamp._(
      style,
      terrain.spec,
      TerrainStats.of(terrain),
    );
  }

  static final Expando<Map<MapStyle, GroundRamp>> _ramps =
      Expando<Map<MapStyle, GroundRamp>>('ramps');

  final MapStyle style;
  final TerrainSpec spec;

  final double _water;
  final double? _snow;
  final double _low;
  late final double _span;

  /// How much taller than wide the relief is treated when shading it, scaled
  /// to the terrain so gentle hills still show and rugged ones stay calm.
  final double _relief;
  final double _forestK;

  late final Float64List _lowC;
  late final Float64List _highC;
  late final Float64List _forestC;
  late final Float64List _rockC;
  late final Float64List _snowC;
  late final Float64List _sandC;
  late final Float64List _shadowC;
  late final Float64List _snowShadowC;
  late final Float64List _lightC;

  static Float64List _rgb(Color c) =>
      Float64List.fromList(<double>[c.r * 255, c.g * 255, c.b * 255]);

  static double _step(double a, double b, double x) {
    if (x <= a) return 0;
    if (x >= b) return 1;
    final double t = (x - a) / (b - a);
    return t * t * (3 - 2 * t);
  }

  /// ARGB colour of ground at normalised height [h] with slope [gx], [gy]
  /// (normalised height per map unit) and forest density [forest]. Points
  /// under water get the colour of the shore; the water is drawn over them.
  /// With [snow] the colour is that of snow lying there: snowfields are
  /// drawn as a separate mesh cut along the snowline, so the edge is crisp.
  int colorAt(double h, double gx, double gy, double forest, {bool snow = false}) {
    if (h < _water) h = _water;
    double t = (h - _low) / _span;
    t = t < 0 ? 0 : (t > 1 ? 1 : t);
    double r = _lowC[0] + (_highC[0] - _lowC[0]) * t;
    double g = _lowC[1] + (_highC[1] - _lowC[1]) * t;
    double b = _lowC[2] + (_highC[2] - _lowC[2]) * t;

    final double e = _relief;
    final double sx = gx * e;
    final double sy = gy * e;
    final double steep2 = sx * sx + sy * sy;
    final double steep = math.sqrt(steep2);

    switch (spec.look) {
      case TerrainLook.alpine:
        final double line = _snow ?? (_low + _span * 1.08);
        final double below = line - _low;
        final double rocky = math.max(
          _step(_low + 0.45 * below, _low + 0.92 * below, h),
          _step(0.75, 1.45, steep) * 0.85,
        );
        r += (_rockC[0] - r) * rocky;
        g += (_rockC[1] - g) * rocky;
        b += (_rockC[2] - b) * rocky;
      case TerrainLook.dry:
        final double cliff = _step(0.8, 1.6, steep) * 0.45;
        r += (_rockC[0] - r) * cliff;
        g += (_rockC[1] - g) * cliff;
        b += (_rockC[2] - b) * cliff;
      case TerrainLook.lush:
      case TerrainLook.coastal:
        break;
    }

    if (_water > double.negativeInfinity) {
      final double beach = spec.look == TerrainLook.coastal ? 1.0 : 0.45;
      final double sand = (1 - _step(_water + 0.004, _water + 0.045, h)) * beach;
      r += (_sandC[0] - r) * sand;
      g += (_sandC[1] - g) * sand;
      b += (_sandC[2] - b) * sand;
    }

    if (forest > 0 && !snow) {
      final double f = forest * _forestK;
      r += (_forestC[0] - r) * f;
      g += (_forestC[1] - g) * f;
      b += (_forestC[2] - b) * f;
    }

    if (snow) {
      r = _snowC[0];
      g = _snowC[1];
      b = _snowC[2];
    }

    // Lambert shade with the light 45 degrees up in the north-west, minus a
    // little for steepness alone so that shaded and lit sides both read.
    double lit = (0.70710678 + 0.5 * (sx + sy)) / math.sqrt(1 + steep2);
    if (lit < 0) lit = 0;
    final double tone =
        (lit - 0.70710678) * 0.95 - (1 - 1 / math.sqrt(1 + steep2)) * 0.3;
    // The dark ground is already close to black, so mixing it towards a
    // shadow tone hardly shows while mixing towards a light one lays a grey
    // fog over every sunny slope. There both are done in the ground's own
    // hue instead: shade takes colour away, light adds it. Snow, the one
    // pale ground on a dark map, is shaded like the light map.
    final bool tinted = style.dark && !snow;
    if (tone < 0) {
      final double k = style.maxShadow *
          (1 - math.exp(-(-tone) * 1.15 / style.maxShadow));
      if (tinted) {
        r *= 1 - k;
        g *= 1 - k;
        b *= 1 - k;
      } else {
        final Float64List to = snow ? _snowShadowC : _shadowC;
        r += (to[0] - r) * k;
        g += (to[1] - g) * k;
        b += (to[2] - b) * k;
      }
    } else if (tone > 0) {
      final double k = style.maxHighlight *
          (1 - math.exp(-tone * 1.3 / style.maxHighlight));
      if (tinted) {
        r *= 1 + k;
        g *= 1 + k;
        b *= 1 + k;
      } else {
        final double most = snow && style.dark ? 0.35 : 1;
        r += (_lightC[0] - r) * k * most;
        g += (_lightC[1] - g) * k * most;
        b += (_lightC[2] - b) * k * most;
      }
    }

    return 0xFF000000 |
        (_channel(r) << 16) |
        (_channel(g) << 8) |
        _channel(b);
  }

  static int _channel(double v) {
    final int i = v.round();
    return i < 0 ? 0 : (i > 255 ? 255 : i);
  }
}
