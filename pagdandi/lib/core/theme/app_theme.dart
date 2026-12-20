import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Builds the Material themes from the tokens, so stock widgets (buttons,
/// sheets, switches, text fields) match the custom ones.
abstract final class PgTheme {
  static ThemeData light() => _build(PgColors.light);
  static ThemeData dark() => _build(PgColors.dark);

  /// System bar styling for a page whose background is [c.bg].
  static SystemUiOverlayStyle overlay(PgColors c) {
    final iconBrightness = c.isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: c.brightness,
      systemNavigationBarColor: c.surface,
      systemNavigationBarIconBrightness: iconBrightness,
    );
  }

  static TextTheme _text(PgColors c) {
    TextStyle display(double size, FontWeight weight, double height) {
      return TextStyle(
        fontFamily: PgFonts.display,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: size >= 30 ? -0.6 : -0.2,
        color: c.ink,
      );
    }

    TextStyle ui(
      double size,
      FontWeight weight,
      double height, {
      Color? color,
      double letterSpacing = 0,
    }) {
      return TextStyle(
        fontFamily: PgFonts.ui,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? c.ink,
      );
    }

    return TextTheme(
      displayLarge: display(64, FontWeight.w900, 1.0),
      displayMedium: display(48, FontWeight.w900, 1.05),
      displaySmall: display(38, FontWeight.w700, 1.1),
      headlineLarge: display(32, FontWeight.w700, 1.15),
      headlineMedium: display(26, FontWeight.w700, 1.2),
      headlineSmall: display(22, FontWeight.w600, 1.25),
      titleLarge: ui(20, FontWeight.w700, 1.3),
      titleMedium: ui(16.5, FontWeight.w700, 1.3),
      titleSmall: ui(14.5, FontWeight.w600, 1.3),
      bodyLarge: ui(16, FontWeight.w400, 1.5),
      bodyMedium: ui(14.5, FontWeight.w400, 1.45),
      bodySmall: ui(12.5, FontWeight.w400, 1.4, color: c.inkSoft),
      labelLarge: ui(14.5, FontWeight.w600, 1.2),
      labelMedium: ui(12.5, FontWeight.w600, 1.25),
      labelSmall: ui(11, FontWeight.w700, 1.3, letterSpacing: 0.6),
    );
  }

  static ThemeData _build(PgColors c) {
    final text = _text(c);
    final scheme = ColorScheme(
      brightness: c.brightness,
      primary: c.geru,
      onPrimary: c.onGeru,
      primaryContainer: c.geruSoft,
      onPrimaryContainer: c.onGeruSoft,
      secondary: c.pine,
      onSecondary: c.onPine,
      secondaryContainer: c.pineSoft,
      onSecondaryContainer: c.onPineSoft,
      tertiary: c.marigold,
      onTertiary: c.onMarigold,
      tertiaryContainer: c.marigold,
      onTertiaryContainer: c.onMarigold,
      error: c.bad,
      onError: c.isDark ? const Color(0xFF3B0A06) : Colors.white,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSoft,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surfaceAlt,
      surfaceContainerHigh: c.surfaceAlt,
      surfaceContainerHighest: c.surfaceAlt,
      outline: c.inkFaint,
      outlineVariant: c.line,
      shadow: c.shadow,
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.bg,
      inversePrimary: c.isDark ? PgColors.light.geru : PgColors.dark.geru,
      surfaceTint: Colors.transparent,
    );

    final pill = const StadiumBorder();
    final buttonPadding = const EdgeInsets.symmetric(horizontal: 22);
    const buttonSize = Size(48, 50);

    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[c],
      fontFamily: PgFonts.ui,
      textTheme: text,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.line,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      iconTheme: IconThemeData(color: c.ink, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: Sp.screen,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: overlay(c),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.geru,
          foregroundColor: c.onGeru,
          disabledBackgroundColor: c.surfaceAlt,
          disabledForegroundColor: c.inkFaint,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          side: BorderSide(color: c.line, width: 1.5),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.geru,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: pill,
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(48, 48),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.lg),
          side: BorderSide(color: c.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        modalBarrierColor: c.scrim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: c.line,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Rd.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.inkSoft),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.bg),
        actionTextColor: c.isDark ? PgColors.light.geru : PgColors.dark.geru,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.md),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surfaceAlt,
        hintStyle: text.bodyLarge?.copyWith(color: c.inkFaint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Sp.x4,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.md),
          borderSide: BorderSide(color: c.geru, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceAlt,
        selectedColor: c.geruSoft,
        disabledColor: c.surfaceAlt,
        side: BorderSide.none,
        shape: pill,
        showCheckmark: false,
        labelStyle: text.labelLarge,
        secondaryLabelStyle: text.labelLarge?.copyWith(color: c.onGeruSoft),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.inkSoft,
        textColor: c.ink,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: Sp.screen),
        minVerticalPadding: 12,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onGeru : c.inkFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.geru : c.surfaceAlt,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : c.line,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.geru,
        inactiveTrackColor: c.line,
        thumbColor: c.geru,
        overlayColor: c.geru.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.geru,
        linearTrackColor: c.line,
        circularTrackColor: c.line,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.ink,
        unselectedLabelColor: c.inkFaint,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
        indicatorColor: c.geru,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: c.line,
        overlayColor: WidgetStatePropertyAll<Color>(
          c.geru.withValues(alpha: 0.06),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(Rd.xs),
        ),
        textStyle: text.labelMedium?.copyWith(color: c.bg),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        elevation: 4,
        shadowColor: c.shadow,
        surfaceTintColor: Colors.transparent,
        textStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.md),
          side: BorderSide(color: c.line),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.geru,
        selectionColor: c.geru.withValues(alpha: 0.25),
        selectionHandleColor: c.geru,
      ),
    );
  }
}
