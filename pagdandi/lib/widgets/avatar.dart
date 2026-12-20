import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/core/theme/tokens.dart';

/// The three colours of a generated avatar.
@immutable
class _AvatarTones {
  const _AvatarTones(this.disc, this.hill, this.text);
  final Color disc;
  final Color hill;
  final Color text;

  /// Derives the tones from a hue (0 to 359, as on the usual colour wheel).
  ///
  /// The colours are built in OKLCH, where equal lightness looks equally
  /// light whatever the hue. That is what keeps a yellow avatar from glaring
  /// and a blue one from going muddy, and the initials equally legible on
  /// all of them.
  ///
  /// The wheel hue becomes an OKLCH hue by a plain offset, not by way of an
  /// sRGB colour: through sRGB everything from 90 to 165 lands on nearly the
  /// same green, while the offset keeps people 30 degrees apart on the wheel
  /// 30 degrees apart on the disc, and still puts red, green, blue and
  /// magenta close to where the wheel has them.
  factory _AvatarTones.of(int hue, {required bool dark}) {
    final h = (hue % 360 + _redOnOk) * math.pi / 180;
    return dark
        ? _AvatarTones(
            _oklch(0.43, 0.065, h),
            _oklch(0.36, 0.07, h),
            _oklch(0.93, 0.04, h),
          )
        : _AvatarTones(
            _oklch(0.88, 0.055, h),
            _oklch(0.81, 0.075, h),
            _oklch(0.36, 0.085, h),
          );
  }

  /// The OKLCH hue of pure red, in degrees: where wheel hue 0 lands.
  static const double _redOnOk = 29;

  static double _toGamma(double c) {
    final v = c <= 0.0031308 ? 12.92 * c : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
    return v.clamp(0.0, 1.0);
  }

  static Color _oklch(double lightness, double chroma, double hue) {
    final a = chroma * math.cos(hue);
    final b = chroma * math.sin(hue);
    double cube(double v) => v * v * v;
    final l = cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
    final m = cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
    final s = cube(lightness - 0.0894841775 * a - 1.2914855480 * b);
    return Color.from(
      alpha: 1,
      red: _toGamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
      green: _toGamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
      blue: _toGamma(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
    );
  }
}

/// A generated avatar: the person's initials on a soft two-tone disc tinted
/// by their hue. It is a picture, so it does not grow with the text size.
///
/// With [ring] the disc draws in a little and an accent ring goes round it:
/// use that for "you" and for a selected person. The widget is always [size]
/// across, ring or no ring.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(
    this.person, {
    super.key,
    this.size = 40,
    this.ring = false,
    this.ringColor,
  }) : _monogram = false;

  /// One initial instead of two, for [AvatarStack], where the next avatar
  /// covers the right-hand side of this one.
  const PersonAvatar._monogram(this.person, {required this.size})
    : ring = false,
      ringColor = null,
      _monogram = true;

  final Person person;
  final double size;
  final bool ring;

  /// Colour of the ring. Defaults to geru.
  final Color? ringColor;

  final bool _monogram;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tones = _AvatarTones.of(person.hue, dark: pg.isDark);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final initials = _monogram && person.initials.isNotEmpty
        ? person.initials.characters.first
        : person.initials;

    return Semantics(
      label: person.name,
      image: true,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: ring ? 1 : 0),
          duration: reduceMotion ? Duration.zero : Mo.fast,
          curve: Mo.ease,
          builder: (BuildContext context, double t, Widget? child) {
            final band = _AvatarPainter.ringWidth(size) * 2 * t;
            final disc = size - 2 * band;
            return CustomPaint(
              size: Size.square(size),
              painter: _AvatarPainter(
                tones: tones,
                hue: person.hue,
                ring: t,
                ringColor: ringColor ?? pg.geru,
              ),
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: Transform.translate(
                    // Capitals sit a little high in their line box.
                    offset: Offset(0, disc * 0.02),
                    child: Text(
                      initials,
                      maxLines: 1,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontFamily: PgFonts.ui,
                        fontWeight: FontWeight.w700,
                        fontSize: disc * 0.38,
                        height: 1,
                        letterSpacing: disc * 0.012,
                        color: tones.text,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  const _AvatarPainter({
    required this.tones,
    required this.hue,
    required this.ring,
    required this.ringColor,
  });

  final _AvatarTones tones;
  final int hue;

  /// 0 without a ring, 1 with the ring fully drawn.
  final double ring;
  final Color ringColor;

  /// Thickness of the ring, and of the gap between ring and disc.
  static double ringWidth(double size) => math.max(1.5, size * 0.05);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final w = ringWidth(size.shortestSide);
    final radius = outer - 2 * w * ring;

    final disc = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(disc, Paint()..color = tones.disc);

    // The second tone is a low hill across the bottom of the disc. Its crest
    // leans left or right with the hue, so neighbours do not look stamped.
    final lean = ((hue * 7) % 100 - 50) / 100;
    canvas.save();
    canvas.clipPath(disc);
    canvas.drawCircle(
      center + Offset(lean * radius * 1.3, radius * 1.52),
      radius * 1.3,
      Paint()..color = tones.hill,
    );
    canvas.restore();

    if (ring > 0) {
      canvas.drawCircle(
        center,
        outer - w / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = ringColor.withValues(alpha: ringColor.a * ring),
      );
    }
  }

  @override
  bool shouldRepaint(_AvatarPainter oldDelegate) =>
      oldDelegate.tones.disc != tones.disc ||
      oldDelegate.tones.hill != tones.hill ||
      oldDelegate.hue != hue ||
      oldDelegate.ring != ring ||
      oldDelegate.ringColor != ringColor;
}

/// A few overlapping avatars, with a "+N" bubble when there are more people
/// than it shows.
class AvatarStack extends StatelessWidget {
  const AvatarStack(
    this.people, {
    super.key,
    this.size = 28,
    this.max = 3,
    this.total,
    this.borderColor,
  }) : assert(max >= 1);

  final List<Person> people;

  /// Diameter of each avatar.
  final double size;

  /// How many avatars are drawn before the rest become "+N".
  final int max;

  /// The size of the whole group when [people] is only a sample of it, e.g.
  /// three friends out of 42 kudos.
  final int? total;

  /// Colour of the gap between overlapping avatars: the colour of whatever
  /// the stack sits on. Defaults to the card surface.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final shown = people.take(max).toList(growable: false);
    final all = math.max(total ?? people.length, people.length);
    final extra = all - shown.length;
    final gapColor = borderColor ?? pg.surface;
    final border = math.max(1.5, size * 0.07);
    final outer = size + 2 * border;
    final step = size * 0.74;
    final count = shown.length + (extra > 0 ? 1 : 0);
    if (count == 0) return const SizedBox.shrink();

    Widget cell(Widget child) => Container(
      width: outer,
      height: outer,
      padding: EdgeInsets.all(border),
      decoration: BoxDecoration(color: gapColor, shape: BoxShape.circle),
      child: child,
    );

    final names = shown.map((Person p) => p.name).join(', ');
    final label = extra > 0
        ? '$names and $extra ${extra == 1 ? 'other' : 'others'}'
        : names;

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          width: outer + step * (count - 1),
          height: outer,
          child: Stack(
            children: <Widget>[
              for (var i = 0; i < shown.length; i++)
                PositionedDirectional(
                  start: step * i,
                  child: cell(PersonAvatar._monogram(shown[i], size: size)),
                ),
              if (extra > 0)
                PositionedDirectional(
                  start: step * shown.length,
                  child: cell(
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: pg.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(size * 0.08),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '+$extra',
                              maxLines: 1,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontFamily: PgFonts.ui,
                                fontWeight: FontWeight.w700,
                                fontSize: size * 0.36,
                                height: 1,
                                color: pg.inkSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
