import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/theme/tokens.dart';
import 'data/demo.dart';

/// Entry point of the web preview (`flutter build web -t lib/main_preview.dart`).
///
/// Pagdandi is a phone app. In a browser window wider than a phone it would
/// stretch into something nobody designed, so the preview shows it inside a
/// phone-sized frame instead. On a phone-sized window it fills the window as
/// usual.
void main() {
  bootstrap();
  runApp(PreviewFrame(child: PagdandiApp(state: Demo.seedState())));
}

/// Shows [child] full-size on narrow windows and inside a centred phone
/// outline on wide ones.
class PreviewFrame extends StatelessWidget {
  const PreviewFrame({super.key, required this.child});

  final Widget child;

  /// Windows up to this width are treated as a phone.
  static const double phoneBreakpoint = 520;

  /// The size of the phone drawn on wide windows, in logical pixels.
  static const Size phone = Size(412, 892);

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.of(context);
    if (window.size.width <= phoneBreakpoint) return child;

    final colors = window.platformBrightness == Brightness.dark
        ? PgColors.dark
        : PgColors.light;
    const margin = 20.0;
    const bezel = 8.0;
    final height = math.max(
      360.0,
      math.min(phone.height, window.size.height - 2 * (margin + bezel)),
    );
    final screen = Size(phone.width, height);
    final showCaption = window.size.width >= phone.width + 2 * 260;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: colors.surfaceAlt,
        child: Stack(
          children: <Widget>[
            if (showCaption)
              Positioned(
                left: 32,
                bottom: 32,
                width: (window.size.width - phone.width) / 2 - 64,
                child: _Caption(colors: colors),
              ),
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.ink,
                  borderRadius: BorderRadius.circular(44),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: colors.shadow,
                      blurRadius: 48,
                      offset: const Offset(0, 24),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(bezel),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(36),
                    child: SizedBox.fromSize(
                      size: screen,
                      // The app must lay itself out for the phone, not for
                      // the browser window around it.
                      child: MediaQuery(
                        data: window.copyWith(
                          size: screen,
                          padding: EdgeInsets.zero,
                          viewPadding: EdgeInsets.zero,
                          viewInsets: EdgeInsets.zero,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.colors});

  final PgColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Pagdandi',
          style: TextStyle(
            fontFamily: PgFonts.display,
            fontWeight: FontWeight.w700,
            fontSize: 28,
            height: 1.1,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Web preview of the Android app. Everything in it is hardcoded '
          'demo data, and the maps are illustrative sketches.',
          style: TextStyle(
            fontFamily: PgFonts.ui,
            fontWeight: FontWeight.w500,
            fontSize: 14,
            height: 1.45,
            color: colors.inkSoft,
          ),
        ),
      ],
    );
  }
}
