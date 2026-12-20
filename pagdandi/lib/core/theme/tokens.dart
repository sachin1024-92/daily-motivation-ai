import 'dart:ui' show FontFeature, lerpDouble;

import 'package:flutter/material.dart';

import '../kinds.dart';

/// Design tokens: the colours, type, spacing, radii and motion every screen
/// is built from. Feature code never writes a literal colour; it reads these.

/// Font families bundled in `assets/fonts` (declared in pubspec.yaml).
abstract final class PgFonts {
  /// Figtree: all interface text.
  static const String ui = 'Figtree';

  /// Fraunces: headlines and big numbers.
  static const String display = 'Fraunces';

  /// Baloo 2 (Devanagari subset): only for the wordmark.
  static const String deva = 'PgDeva';
}

/// Spacing on a 4-point grid.
abstract final class Sp {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;

  /// Horizontal padding between the screen edge and content.
  static const double screen = 20;
}

/// Corner radii.
abstract final class Rd {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Motion durations and curves.
abstract final class Mo {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 450);
  static const Curve ease = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
}

/// Semantic colour roles for one brightness. Read with `context.pg`.
@immutable
class PgColors extends ThemeExtension<PgColors> {
  const PgColors({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.geru,
    required this.onGeru,
    required this.geruSoft,
    required this.onGeruSoft,
    required this.pine,
    required this.onPine,
    required this.pineSoft,
    required this.onPineSoft,
    required this.marigold,
    required this.onMarigold,
    required this.good,
    required this.warn,
    required this.bad,
    required this.water,
    required this.hike,
    required this.run,
    required this.ride,
    required this.mtb,
    required this.mapLand,
    required this.mapLandHigh,
    required this.mapDry,
    required this.mapDryHigh,
    required this.mapForest,
    required this.mapRock,
    required this.mapSnow,
    required this.mapSand,
    required this.mapWater,
    required this.mapWaterLine,
    required this.mapContour,
    required this.mapRoute,
    required this.mapRouteCasing,
    required this.mapRouteDone,
    required this.mapLabel,
    required this.mapHalo,
    required this.scrim,
    required this.shadow,
  });

  final Brightness brightness;

  // Surfaces.

  /// The page behind everything ("paper").
  final Color bg;

  /// Cards, sheets, bars.
  final Color surface;

  /// Inset wells, unselected chips, input fields.
  final Color surfaceAlt;

  /// Hairline borders and dividers.
  final Color line;

  // Text.

  /// Primary text and icons.
  final Color ink;

  /// Secondary text.
  final Color inkSoft;

  /// Tertiary text, captions, disabled.
  final Color inkFaint;

  // Brand.

  /// Geru, red ochre: primary actions, the route line, the brand.
  final Color geru;
  final Color onGeru;

  /// Tinted geru container (selected chips, banners).
  final Color geruSoft;
  final Color onGeruSoft;

  /// Pine, deodar green: secondary emphasis.
  final Color pine;
  final Color onPine;
  final Color pineSoft;
  final Color onPineSoft;

  /// Marigold: small accents (ratings, badges, streaks).
  final Color marigold;
  final Color onMarigold;

  // Status.
  final Color good;
  final Color warn;
  final Color bad;
  final Color water;

  // One colour per sport, for icons, chips and chart series.
  final Color hike;
  final Color run;
  final Color ride;
  final Color mtb;

  // Map palette.

  /// Lush lowland and upland tints.
  final Color mapLand;
  final Color mapLandHigh;

  /// Dry-country lowland and upland tints.
  final Color mapDry;
  final Color mapDryHigh;
  final Color mapForest;
  final Color mapRock;
  final Color mapSnow;
  final Color mapSand;
  final Color mapWater;
  final Color mapWaterLine;
  final Color mapContour;

  /// The route line, its outline, and the part already travelled.
  final Color mapRoute;
  final Color mapRouteCasing;
  final Color mapRouteDone;
  final Color mapLabel;

  /// Halo drawn behind map labels so they stay legible.
  final Color mapHalo;

  /// Dimming layer behind sheets and over artwork.
  final Color scrim;

  /// Base colour for soft shadows under floating elements.
  final Color shadow;

  bool get isDark => brightness == Brightness.dark;

  Color sport(Sport sport) {
    switch (sport) {
      case Sport.hike:
        return hike;
      case Sport.run:
        return run;
      case Sport.ride:
        return ride;
      case Sport.mtb:
        return mtb;
    }
  }

  Color difficulty(Difficulty difficulty) {
    switch (difficulty) {
      case Difficulty.easy:
        return good;
      case Difficulty.moderate:
        return warn;
      case Difficulty.hard:
        return bad;
    }
  }

  static const PgColors light = PgColors(
    brightness: Brightness.light,
    bg: Color(0xFFFAF6EE),
    surface: Color(0xFFFFFDF9),
    surfaceAlt: Color(0xFFF3ECDF),
    line: Color(0xFFE3DACA),
    ink: Color(0xFF1C1A17),
    inkSoft: Color(0xFF5F584E),
    inkFaint: Color(0xFF6F685D),
    geru: Color(0xFFB5452A),
    onGeru: Color(0xFFFFFFFF),
    geruSoft: Color(0xFFF9E2D7),
    onGeruSoft: Color(0xFF6B2412),
    pine: Color(0xFF1E4A42),
    onPine: Color(0xFFFFFFFF),
    pineSoft: Color(0xFFD9E9E1),
    onPineSoft: Color(0xFF12332D),
    marigold: Color(0xFFF0A428),
    onMarigold: Color(0xFF2B1B00),
    good: Color(0xFF2F7D50),
    warn: Color(0xFFA86400),
    bad: Color(0xFFB3261E),
    water: Color(0xFF2A6CB0),
    hike: Color(0xFF2F7D50),
    run: Color(0xFF9A3C78),
    ride: Color(0xFF2563A8),
    mtb: Color(0xFF8A4A14),
    mapLand: Color(0xFFEEF0DD),
    mapLandHigh: Color(0xFFE3DCC2),
    mapDry: Color(0xFFF1E7D0),
    mapDryHigh: Color(0xFFE2CFAE),
    mapForest: Color(0xFFBFD7A6),
    mapRock: Color(0xFFD6CEC0),
    mapSnow: Color(0xFFFFFFFF),
    mapSand: Color(0xFFF3E3B8),
    mapWater: Color(0xFFA8CDE6),
    mapWaterLine: Color(0xFF6FA6CC),
    mapContour: Color(0xFF9C8460),
    mapRoute: Color(0xFFD4472B),
    mapRouteCasing: Color(0xFFFFFFFF),
    mapRouteDone: Color(0xFF1E4A42),
    mapLabel: Color(0xFF3F3A32),
    mapHalo: Color(0xFFF7F4E8),
    scrim: Color(0x8C000000),
    shadow: Color(0x1F1C1A17),
  );

  static const PgColors dark = PgColors(
    brightness: Brightness.dark,
    bg: Color(0xFF151410),
    surface: Color(0xFF1E1C17),
    surfaceAlt: Color(0xFF29261F),
    line: Color(0xFF3A362C),
    ink: Color(0xFFF3EEE4),
    inkSoft: Color(0xFFC0B8A9),
    inkFaint: Color(0xFF958E80),
    geru: Color(0xFFF08B62),
    onGeru: Color(0xFF3A1204),
    geruSoft: Color(0xFF54230F),
    onGeruSoft: Color(0xFFFFD9CA),
    pine: Color(0xFF8FD1BF),
    onPine: Color(0xFF06302A),
    pineSoft: Color(0xFF1D3F38),
    onPineSoft: Color(0xFFCDEBE2),
    marigold: Color(0xFFF5B94C),
    onMarigold: Color(0xFF2B1B00),
    good: Color(0xFF6CC08B),
    warn: Color(0xFFF0B45A),
    bad: Color(0xFFF2867D),
    water: Color(0xFF7FB4E8),
    hike: Color(0xFF6CC08B),
    run: Color(0xFFE08BC0),
    ride: Color(0xFF7FB4E8),
    mtb: Color(0xFFE0A66A),
    mapLand: Color(0xFF1F261F),
    mapLandHigh: Color(0xFF2C2B22),
    mapDry: Color(0xFF2A261D),
    mapDryHigh: Color(0xFF3A3325),
    mapForest: Color(0xFF263B2B),
    mapRock: Color(0xFF3A362E),
    mapSnow: Color(0xFFC9D2D6),
    mapSand: Color(0xFF4A412C),
    mapWater: Color(0xFF1B3A52),
    mapWaterLine: Color(0xFF3E6E94),
    mapContour: Color(0xFF85765A),
    mapRoute: Color(0xFFFF9A70),
    mapRouteCasing: Color(0xFF12110D),
    mapRouteDone: Color(0xFF8FD1BF),
    mapLabel: Color(0xFFDDD5C5),
    mapHalo: Color(0xFF171A15),
    scrim: Color(0xA6000000),
    shadow: Color(0x73000000),
  );

  @override
  PgColors copyWith({Brightness? brightness}) {
    // The two palettes are fixed; only the brightness tag can be swapped.
    if (brightness == null || brightness == this.brightness) return this;
    return brightness == Brightness.dark ? dark : light;
  }

  @override
  PgColors lerp(covariant ThemeExtension<PgColors>? other, double t) {
    if (other is! PgColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return PgColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      line: c(line, other.line),
      ink: c(ink, other.ink),
      inkSoft: c(inkSoft, other.inkSoft),
      inkFaint: c(inkFaint, other.inkFaint),
      geru: c(geru, other.geru),
      onGeru: c(onGeru, other.onGeru),
      geruSoft: c(geruSoft, other.geruSoft),
      onGeruSoft: c(onGeruSoft, other.onGeruSoft),
      pine: c(pine, other.pine),
      onPine: c(onPine, other.onPine),
      pineSoft: c(pineSoft, other.pineSoft),
      onPineSoft: c(onPineSoft, other.onPineSoft),
      marigold: c(marigold, other.marigold),
      onMarigold: c(onMarigold, other.onMarigold),
      good: c(good, other.good),
      warn: c(warn, other.warn),
      bad: c(bad, other.bad),
      water: c(water, other.water),
      hike: c(hike, other.hike),
      run: c(run, other.run),
      ride: c(ride, other.ride),
      mtb: c(mtb, other.mtb),
      mapLand: c(mapLand, other.mapLand),
      mapLandHigh: c(mapLandHigh, other.mapLandHigh),
      mapDry: c(mapDry, other.mapDry),
      mapDryHigh: c(mapDryHigh, other.mapDryHigh),
      mapForest: c(mapForest, other.mapForest),
      mapRock: c(mapRock, other.mapRock),
      mapSnow: c(mapSnow, other.mapSnow),
      mapSand: c(mapSand, other.mapSand),
      mapWater: c(mapWater, other.mapWater),
      mapWaterLine: c(mapWaterLine, other.mapWaterLine),
      mapContour: c(mapContour, other.mapContour),
      mapRoute: c(mapRoute, other.mapRoute),
      mapRouteCasing: c(mapRouteCasing, other.mapRouteCasing),
      mapRouteDone: c(mapRouteDone, other.mapRouteDone),
      mapLabel: c(mapLabel, other.mapLabel),
      mapHalo: c(mapHalo, other.mapHalo),
      scrim: c(scrim, other.scrim),
      shadow: c(shadow, other.shadow),
    );
  }
}

/// Text styles that do not fit Material's fifteen `TextTheme` slots.
abstract final class PgType {
  /// A statistic's value: heavy, tight, with tabular figures so numbers do
  /// not jiggle while they count.
  static TextStyle stat(BuildContext context, {double size = 22, Color? color}) {
    return TextStyle(
      fontFamily: PgFonts.ui,
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1.1,
      letterSpacing: -0.2,
      color: color ?? context.pg.ink,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  /// A very large serif number or word, for hero moments.
  static TextStyle display(
    BuildContext context, {
    double size = 56,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: PgFonts.display,
      fontWeight: FontWeight.w900,
      fontSize: size,
      height: 1.0,
      // Gentle at large sizes: Fraunces Black's 2 and 4 touch under -1.
      letterSpacing: lerpDouble(-0.2, -0.9, ((size - 32) / 64).clamp(0, 1)),
      color: color ?? context.pg.ink,
    );
  }

  /// A serif italic aside, used sparingly next to headlines.
  static TextStyle aside(BuildContext context, {double size = 22, Color? color}) {
    return TextStyle(
      fontFamily: PgFonts.display,
      fontWeight: FontWeight.w600,
      fontStyle: FontStyle.italic,
      fontSize: size,
      height: 1.2,
      color: color ?? context.pg.ink,
    );
  }

  /// Small capitals-style label above a section or a value. Pass the text in
  /// upper case.
  static TextStyle overline(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: PgFonts.ui,
      fontWeight: FontWeight.w700,
      fontSize: 11,
      height: 1.3,
      letterSpacing: 0.9,
      color: color ?? context.pg.inkFaint,
    );
  }

  /// The Devanagari wordmark.
  static TextStyle deva({required double size, required Color color}) {
    return TextStyle(
      fontFamily: PgFonts.deva,
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.25,
      color: color,
    );
  }
}

/// Soft shadows. Most surfaces use a hairline border instead; these are for
/// things that float above the page.
abstract final class PgShadows {
  static List<BoxShadow> soft(PgColors c) => <BoxShadow>[
    BoxShadow(color: c.shadow, blurRadius: 16, offset: const Offset(0, 6)),
  ];

  static List<BoxShadow> float(PgColors c) => <BoxShadow>[
    BoxShadow(color: c.shadow, blurRadius: 28, offset: const Offset(0, 12)),
    BoxShadow(
      color: c.shadow.withValues(alpha: c.shadow.a * 0.5),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];
}

/// Shorthand accessors: `context.pg` for colours, `context.tt` for text.
extension PgThemeContext on BuildContext {
  PgColors get pg => Theme.of(this).extension<PgColors>()!;
  TextTheme get tt => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
