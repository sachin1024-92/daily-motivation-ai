part of '../scenic.dart';

/// Sky, light and silhouette colours for one time of day.
class _TimeLook {
  const _TimeLook({
    required this.sky,
    required this.stops,
    required this.disc,
    required this.glow,
    required this.glowAlpha,
    required this.cloud,
    required this.ramp,
    required this.weight,
    double? nearWeight,
    this.warmA = 0,
    this.warmB = 0,
    this.chroma = 1,
    this.litGain = 1,
    required this.snow,
    required this.snowShade,
    required this.light,
    required this.haze,
  }) : nearWeight = nearWeight ?? weight;

  /// Sky gradient from the top edge down to the horizon.
  final List<Color> sky;
  final List<double> stops;

  /// Sun or moon.
  final Color disc;
  final Color glow;
  final double glowAlpha;

  final Color cloud;

  /// Five land tones, farthest ridge to nearest, that the biome's own
  /// colours are pulled towards by [weight] for the farthest ridge and
  /// [nearWeight] for the nearest (0 = untouched daylight). Low light
  /// swallows distant country but leaves near ground its own colour.
  final List<Color> ramp;
  final double weight;
  final double nearWeight;

  /// Colour cast applied to local colour before it is pulled towards the
  /// ramp: a shift along Oklab's red-green and yellow-blue axes and a chroma
  /// scale. This is what keeps a green hill green in warm evening light.
  final double warmA;
  final double warmB;
  final double chroma;

  /// How bright sunlit accents may get; low at night.
  final double litGain;

  final Color snow;
  final Color snowShade;

  /// The colour that sunlit accents (cliffs, sand, walls) pick up.
  final Color light;

  /// What the feet of distant ridges dissolve into.
  final Color haze;
}

const Map<ScenicTime, _TimeLook> _timeLooks = <ScenicTime, _TimeLook>{
  ScenicTime.dawn: _TimeLook(
    // Cooler than the golden hour: lilac overhead, rose, then a pale band
    // of first light along the horizon.
    sky: <Color>[
      Color(0xFFB9A3C8),
      Color(0xFFE2AFBA),
      Color(0xFFF6CDB8),
      Color(0xFFFBEACB),
    ],
    stops: <double>[0, 0.42, 0.78, 1],
    disc: Color(0xFFFFF7DE),
    glow: Color(0xFFFFEBBE),
    glowAlpha: 0.8,
    cloud: Color(0xFFFFE9D6),
    // Cool blue-green rather than lavender, so that green country mixes
    // towards sage instead of grey.
    ramp: <Color>[
      Color(0xFFC6AFC6),
      Color(0xFFA2A8C4),
      Color(0xFF79A09F),
      Color(0xFF3F6762),
      Color(0xFF213A48),
    ],
    // Light enough a pull that greens stay fresh sage, not grey.
    weight: 0.42,
    nearWeight: 0.22,
    warmA: 0.01,
    warmB: -0.012,
    chroma: 1.0,
    snow: Color(0xFFFFE6D8),
    snowShade: Color(0xFFB7AFCB),
    light: Color(0xFFF6C9B5),
    haze: Color(0xFFF3CDB6),
  ),
  ScenicTime.day: _TimeLook(
    sky: <Color>[
      Color(0xFF6FAACB),
      Color(0xFF9CC5DA),
      Color(0xFFD6E2D9),
      Color(0xFFF1EBD6),
    ],
    stops: <double>[0, 0.45, 0.82, 1],
    disc: Color(0xFFFFFBEA),
    glow: Color(0xFFFFF5D6),
    glowAlpha: 0.6,
    cloud: Color(0xFFFFFFFF),
    ramp: <Color>[
      Color(0xFFA9BBC9),
      Color(0xFF86A0AE),
      Color(0xFF5C7F86),
      Color(0xFF39605F),
      Color(0xFF1F423E),
    ],
    weight: 0,
    snow: Color(0xFFFDFBF5),
    snowShade: Color(0xFFBFCFE2),
    light: Color(0xFFFFF4DA),
    haze: Color(0xFFE2E9E0),
  ),
  ScenicTime.golden: _TimeLook(
    sky: <Color>[
      Color(0xFFEB9F7B),
      Color(0xFFF3B36A),
      Color(0xFFF8CB78),
      Color(0xFFFCE3A6),
    ],
    stops: <double>[0, 0.45, 0.8, 1],
    disc: Color(0xFFFFF3CC),
    glow: Color(0xFFFFE7A6),
    glowAlpha: 0.85,
    cloud: Color(0xFFFFE9BD),
    // The sun is low and in front of the viewer: distant ridges dissolve
    // into apricot haze while near ground keeps most of its own colour, so
    // greens stay green instead of turning to mustard.
    // The middle tones lean dusty rose rather than tan and the near ones
    // green-grey rather than olive: green pulled towards tan is mustard.
    ramp: <Color>[
      Color(0xFFF3C49C),
      Color(0xFFDEA287),
      Color(0xFFA98676),
      Color(0xFF4A5C4C),
      Color(0xFF26302A),
    ],
    weight: 0.55,
    nearWeight: 0.2,
    chroma: 1.04,
    snow: Color(0xFFFFE6C8),
    snowShade: Color(0xFFCB9A92),
    light: Color(0xFFF6AE78),
    haze: Color(0xFFF4C79E),
  ),
  ScenicTime.dusk: _TimeLook(
    sky: <Color>[
      Color(0xFF3F3768),
      Color(0xFF694978),
      Color(0xFFA5596F),
      Color(0xFFCD6947),
      Color(0xFFE18D4D),
    ],
    stops: <double>[0, 0.4, 0.68, 0.88, 1],
    disc: Color(0xFFFFC27C),
    glow: Color(0xFFF4955A),
    glowAlpha: 0.75,
    cloud: Color(0xFFF2A47E),
    ramp: <Color>[
      Color(0xFF93597A),
      Color(0xFF6F4470),
      Color(0xFF4E3260),
      Color(0xFF35244B),
      Color(0xFF221834),
    ],
    weight: 0.8,
    litGain: 0.7,
    snow: Color(0xFFEBABA6),
    snowShade: Color(0xFF7E648F),
    light: Color(0xFFD27A6C),
    haze: Color(0xFFB9667A),
  ),
  ScenicTime.night: _TimeLook(
    sky: <Color>[
      Color(0xFF0F1638),
      Color(0xFF18214C),
      Color(0xFF283567),
      Color(0xFF3D4A7C),
    ],
    stops: <double>[0, 0.45, 0.82, 1],
    disc: Color(0xFFF6F0D8),
    glow: Color(0xFFBFC9F2),
    glowAlpha: 0.45,
    cloud: Color(0xFF6B78A8),
    ramp: <Color>[
      Color(0xFF33416F),
      Color(0xFF26335C),
      Color(0xFF1A2548),
      Color(0xFF111935),
      Color(0xFF0A1024),
    ],
    weight: 0.86,
    litGain: 0.45,
    snow: Color(0xFFC8D2EE),
    snowShade: Color(0xFF6B78A8),
    light: Color(0xFF7F8CBC),
    haze: Color(0xFF46548A),
  ),
};

/// Daylight colours of one kind of country.
class _BiomeLook {
  const _BiomeLook({
    required this.ramp,
    required this.ground,
    this.daySky,
    this.dayStops,
  });

  /// Five ridge tones in daylight, farthest to nearest.
  final List<Color> ramp;

  /// Daylight colour of the strip along the bottom edge.
  final Color ground;

  /// Replaces the daytime sky where the biome needs its own.
  final List<Color>? daySky;
  final List<double>? dayStops;
}

const Map<ScenicBiome, _BiomeLook> _biomeLooks = <ScenicBiome, _BiomeLook>{
  ScenicBiome.himalaya: _BiomeLook(
    ramp: <Color>[
      Color(0xFFA9BCCD),
      Color(0xFF7C99AE),
      Color(0xFF4C7878),
      Color(0xFF2A574D),
      Color(0xFF173832),
    ],
    ground: Color(0xFF173832),
  ),
  ScenicBiome.sahyadri: _BiomeLook(
    ramp: <Color>[
      Color(0xFFA9CBBB),
      Color(0xFF78B383),
      Color(0xFF579B46),
      Color(0xFF3A7A34),
      Color(0xFF1F4F28),
    ],
    ground: Color(0xFF1F4F28),
  ),
  ScenicBiome.satpura: _BiomeLook(
    ramp: <Color>[
      Color(0xFFB7C7B2),
      Color(0xFF8FA984),
      Color(0xFF6C8B55),
      Color(0xFF4A6C3A),
      Color(0xFF2E4C2A),
    ],
    ground: Color(0xFF2E4C2A),
  ),
  ScenicBiome.ghats: _BiomeLook(
    ramp: <Color>[
      Color(0xFFA9C3D6),
      Color(0xFF7FA9B5),
      Color(0xFF6DA25B),
      Color(0xFF4D8946),
      Color(0xFF2C663B),
    ],
    ground: Color(0xFF2C663B),
  ),
  ScenicBiome.coast: _BiomeLook(
    ramp: <Color>[
      Color(0xFFA5C0BC),
      Color(0xFF7BA595),
      Color(0xFF55876A),
      Color(0xFF3A6B4C),
      Color(0xFF234A39),
    ],
    ground: Color(0xFFE9CE9B),
  ),
  ScenicBiome.desert: _BiomeLook(
    ramp: <Color>[
      Color(0xFFB7A9C4),
      Color(0xFF8D6C90),
      Color(0xFFBD8D60),
      Color(0xFF9C6F48),
      Color(0xFF6A4734),
    ],
    ground: Color(0xFF6A4734),
    daySky: <Color>[
      Color(0xFF3A73A7),
      Color(0xFF5088B8),
      Color(0xFF8DB7D1),
      Color(0xFFCFDFDB),
    ],
    dayStops: <double>[0, 0.6, 0.86, 1],
  ),
  ScenicBiome.lakeside: _BiomeLook(
    ramp: <Color>[
      Color(0xFFA9C2CE),
      Color(0xFF7FA5A8),
      Color(0xFF5A8A72),
      Color(0xFF3A6B55),
      Color(0xFF234A3F),
    ],
    ground: Color(0xFF234A3F),
  ),
  ScenicBiome.city: _BiomeLook(
    ramp: <Color>[
      Color(0xFFC6BEC6),
      Color(0xFFB09C9C),
      Color(0xFF5F8C57),
      Color(0xFF3F6E46),
      Color(0xFF27513A),
    ],
    ground: Color(0xFF27513A),
  ),
};

/// The resolved colours of one biome at one time of day.
class _Palette {
  _Palette._(this.biome, this.time)
    : _look = _timeLooks[time]!,
      _land = _biomeLooks[biome]! {
    final day = time == ScenicTime.day;
    sky = day && _land.daySky != null ? _land.daySky! : _look.sky;
    skyStops = day && _land.dayStops != null ? _land.dayStops! : _look.stops;
    ground = accent(_land.ground, 1);
    // Text over the sky is light when even the paler middle of the upper sky
    // gives white the better contrast.
    darkSky = _luminance(skyAt(0.35)) < 0.24;
    ink = _tone(_mix(ridge(1), const Color(0xFF0B1412), 0.55), chroma: 0.8);
  }

  static final Map<int, _Palette> _cache = <int, _Palette>{};

  static _Palette of(ScenicSpec spec) => _cache.putIfAbsent(
    spec.biome.index * 16 + spec.time.index,
    () => _Palette._(spec.biome, spec.time),
  );

  final ScenicBiome biome;
  final ScenicTime time;
  final _TimeLook _look;
  final _BiomeLook _land;

  late final List<Color> sky;
  late final List<double> skyStops;
  late final Color ground;
  late final bool darkSky;

  /// Near-black for figures and the darkest silhouettes.
  late final Color ink;

  Color get skyTop => sky.first;
  Color get horizon => sky.last;
  Color get disc => _look.disc;
  Color get glow => _look.glow;
  double get glowAlpha => _look.glowAlpha;
  Color get cloud => _look.cloud;
  Color get snow => _look.snow;
  Color get snowShade => _look.snowShade;
  Color get haze => _look.haze;
  Color get light => _look.light;
  bool get isNight => time == ScenicTime.night;
  bool get isDay => time == ScenicTime.day;

  /// How strongly the hour overrides local colour at depth [d]: 0 by day,
  /// near 1 at night.
  double castAt(double d) => _lerp(_look.weight, _look.nearWeight, _clamp01(d));

  /// Sky colour at [t]: 0 at the top edge, 1 at the horizon.
  Color skyAt(double t) {
    final x = _clamp01(t);
    for (var i = 1; i < sky.length; i++) {
      if (x <= skyStops[i]) {
        final span = skyStops[i] - skyStops[i - 1];
        return _mix(sky[i - 1], sky[i], span <= 0 ? 0 : (x - skyStops[i - 1]) / span);
      }
    }
    return sky.last;
  }

  /// Applies the hour's colour cast to a daylight colour.
  Color _cast(Color c) {
    if (_look.warmA == 0 && _look.warmB == 0 && _look.chroma == 1) return c;
    final p = _Lab.of(c);
    return _Lab(
      p.l,
      p.a * _look.chroma + _look.warmA,
      p.b * _look.chroma + _look.warmB,
      p.alpha,
    ).toColor();
  }

  /// Ridge colour at depth [d]: 0 is the farthest ridge, 1 the nearest.
  Color ridge(double d) {
    final local = _ramp(_land.ramp, d);
    if (_look.weight <= 0) return local;
    return _mix(_cast(local), _ramp(_look.ramp, d), castAt(d));
  }

  /// Grades a daylight accent colour (rock, sand, walls, water) for this hour
  /// at depth [d]. [lit] in 0..1 says how much direct light the surface
  /// catches, which keeps it from sinking into the silhouette.
  Color accent(Color day, double d, {double lit = 0}) {
    final depth = _clamp01(d);
    final far = math.pow(1 - depth, 1.6).toDouble() * 0.55;
    var c = _mix(day, _land.ramp.first, far);
    if (_look.weight > 0) {
      final glow = lit * _look.litGain;
      final shade = _ramp(_look.ramp, depth);
      final target = _mix(shade, _look.light, glow);
      c = _mix(_cast(c), target, castAt(depth) * (1 - 0.4 * glow));
    }
    return c;
  }
}
