import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/layout.dart';

/// Looks of a [CircleIconButton].
enum CircleIconVariant {
  /// Page-coloured disc with a hairline border. For plain pages and, with
  /// `floating: true`, for controls on top of a map.
  surface,

  /// Soft tinted disc without a border. For secondary actions inside cards
  /// and sheets.
  tonal,

  /// Translucent dark disc with a light icon. For use over pictures.
  overlay,
}

/// A round icon button. The disc is [size] across; the area that takes taps
/// is never smaller than 48 x 48, and a tooltip is mandatory because the
/// button has no text.
///
/// Give it [selected] to make it a toggle (like, save, follow): the icon then
/// switches to [selectedIcon] in the accent colour (on artwork the whole disc
/// turns geru) and screen readers announce the state.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.variant = CircleIconVariant.surface,
    this.size = 40,
    this.selected,
    this.selectedIcon,
    this.badgeCount,
    this.floating = false,
  }) : assert(size >= 32 && size <= 64, 'size is the disc diameter, 32 to 64');

  final IconData icon;

  /// Says what the button does. Also its screen reader label.
  final String tooltip;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final CircleIconVariant variant;

  /// Diameter of the visible disc.
  final double size;

  /// Null for a plain button; true or false for a toggle.
  final bool? selected;

  /// Icon shown while [selected] is true, usually the filled version.
  final IconData? selectedIcon;

  /// A small count on the top right corner. Null or zero hides it.
  final int? badgeCount;

  /// Adds a soft shadow, for buttons that float over a map or a picture.
  final bool floating;

  /// Icon size for a disc of [size]: stepped rather than proportional, so
  /// icons land on the sizes they are drawn for.
  static double iconSizeFor(double size) {
    if (size < 36) return 18;
    if (size < 44) return 22;
    if (size < 52) return 24;
    return 26;
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final bool on = selected ?? false;

    final Color background;
    final Color foreground;
    BorderSide side = BorderSide.none;
    switch (variant) {
      case CircleIconVariant.surface:
        background = pg.surface;
        foreground = on ? pg.geru : pg.ink;
        side = BorderSide(color: pg.line);
      case CircleIconVariant.tonal:
        background = on ? pg.geruSoft : pg.surfaceAlt;
        foreground = on ? pg.onGeruSoft : pg.ink;
      case CircleIconVariant.overlay:
        // A tinted icon would sink into the picture; the whole disc turns.
        background = on ? pg.geru : pg.overlay;
        foreground = on ? pg.onGeru : pg.onScrim;
    }
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Widget button = IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      isSelected: selected,
      iconSize: iconSizeFor(size),
      style: ButtonStyle(
        fixedSize: WidgetStatePropertyAll<Size>(Size.square(size)),
        minimumSize: const WidgetStatePropertyAll<Size>(Size.zero),
        padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
          EdgeInsets.zero,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shape: const WidgetStatePropertyAll<OutlinedBorder>(CircleBorder()),
        side: WidgetStatePropertyAll<BorderSide>(side),
        backgroundColor: WidgetStatePropertyAll<Color>(background),
        foregroundColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return foreground.withValues(alpha: 0.38);
          }
          return foreground;
        }),
        overlayColor: pgStateLayer(foreground),
      ),
      icon: AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : Mo.base,
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
        child: Icon(
          on ? (selectedIcon ?? icon) : icon,
          key: ValueKey<bool>(on),
        ),
      ),
    );

    final int badge = badgeCount ?? 0;
    final double box = math.max(size, kMinInteractiveDimension);
    // A one-digit badge is centred on the rim of the disc at half past one.
    // Longer counts grow away from the icon, never across it.
    final double rim = size / 2 * math.sqrt1_2;
    // On a plain disc the badge is cut out of it by a ring in the colour of
    // the surface around the button; over a picture there is nothing to
    // match, so it goes without.
    final Color? ambient = Material.maybeOf(context)?.color;
    final Color? ring = variant == CircleIconVariant.overlay
        ? null
        : (ambient != null && ambient.a == 1 ? ambient : pg.bg);
    final double half = _CountBadge.height(ring != null) / 2;

    return MergeSemantics(
      child: Semantics(
        value: badge > 0 ? '$badge' : null,
        child: SizedBox(
          width: box,
          height: box,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: <Widget>[
              if (floating)
                IgnorePointer(
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: PgShadows.soft(pg),
                    ),
                  ),
                ),
              FocusRing(
                inset: EdgeInsets.all((box - size) / 2),
                gap: (box - size) / 2 >= 4 ? 2 : 1,
                child: button,
              ),
              if (badge > 0)
                PositionedDirectional(
                  top: box / 2 - rim - half,
                  start: box / 2 + rim - half,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: _CountBadge(badge, ring: ring),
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

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count, {this.ring});
  final int count;

  /// Colour of the cut-out ring, or null for none.
  final Color? ring;

  static const double _pill = 16;
  static const double _ring = 2;

  static double height(bool ringed) => _pill + (ringed ? 2 * _ring : 0);

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final Widget pill = Container(
      height: _pill,
      constraints: const BoxConstraints(minWidth: _pill),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pg.geru,
        borderRadius: BorderRadius.circular(Rd.pill),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        maxLines: 1,
        softWrap: false,
        // A fixed-size badge: the count is also in the semantics value.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: PgFonts.ui,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          height: 1,
          color: pg.onGeru,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
    final Color? cut = ring;
    if (cut == null) return pill;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cut,
        borderRadius: BorderRadius.circular(Rd.pill),
      ),
      child: Padding(padding: const EdgeInsets.all(_ring), child: pill),
    );
  }
}

/// Fill of a [PgFab].
enum PgFabTone {
  /// The primary action: Record, Start.
  geru,

  /// A calmer primary, e.g. Resume.
  pine,

  /// Inverted: dark on light pages, light on dark ones. For Stop and Finish.
  ink,

  /// Page-coloured with a hairline, for a secondary floating action.
  surface,
}

/// The big round floating button (Record, Start, Pause). With a [label] it
/// stretches into a pill with the label after the icon.
class PgFab extends StatefulWidget {
  const PgFab({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.label,
    this.size = 64,
    this.tone = PgFabTone.geru,
  }) : assert(size >= 48, 'a floating button is at least 48 across');

  final IconData icon;

  /// Says what the button does. Also its screen reader label.
  final String tooltip;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Makes the button a pill with this text after the icon.
  final String? label;

  /// Diameter of the round button, or height of the pill.
  final double size;
  final PgFabTone tone;

  @override
  State<PgFab> createState() => _PgFabState();
}

class _PgFabState extends State<PgFab> with PressTracking<PgFab> {
  @override
  void didUpdateWidget(PgFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) releasePress();
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final bool enabled = widget.onPressed != null;

    Color background;
    Color foreground;
    switch (widget.tone) {
      case PgFabTone.geru:
        background = pg.geru;
        foreground = pg.onGeru;
      case PgFabTone.pine:
        background = pg.pine;
        foreground = pg.onPine;
      case PgFabTone.ink:
        background = pg.ink;
        foreground = pg.bg;
      case PgFabTone.surface:
        background = pg.surface;
        foreground = pg.ink;
    }
    if (!enabled) {
      background = pg.surfaceAlt;
      foreground = pg.inkFaint;
    }

    final bool outlined = widget.tone == PgFabTone.surface || !enabled;
    final OutlinedBorder shape = widget.label == null
        ? CircleBorder(
            side: outlined ? BorderSide(color: pg.line) : BorderSide.none,
          )
        : StadiumBorder(
            side: outlined ? BorderSide(color: pg.line) : BorderSide.none,
          );

    // A coloured button casts a shadow of its own colour in light mode; in
    // dark mode only a neutral shadow reads.
    final Color glow = pg.isDark || outlined
        ? pg.shadow
        : background.withValues(alpha: 0.34);
    final List<BoxShadow> shadows = enabled
        ? <BoxShadow>[
            BoxShadow(color: glow, blurRadius: 20, offset: const Offset(0, 8)),
            BoxShadow(
              color: pg.shadow.withValues(alpha: pg.shadow.a * 0.6),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ]
        : const <BoxShadow>[];

    final double iconSize = (widget.size * 0.44).roundToDouble();
    final Widget content = widget.label == null
        ? Icon(widget.icon, size: iconSize, color: foreground)
        : Padding(
            padding: EdgeInsets.only(
              left: widget.size * 0.34,
              right: widget.size * 0.42,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(widget.icon, size: iconSize, color: foreground),
                const SizedBox(width: Sp.x2),
                Flexible(
                  child: Text(
                    widget.label!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleMedium?.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          );

    return Tooltip(
      message: widget.tooltip,
      excludeFromSemantics: true,
      child: PressScale(
        pressed: pressed,
        scale: 0.94,
        child: FocusRing(
          child: DecoratedBox(
            decoration: ShapeDecoration(shape: shape, shadows: shadows),
            child: Material(
              color: background,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: MergeSemantics(
                child: Semantics(
                  button: true,
                  enabled: enabled,
                  label: widget.tooltip,
                  child: InkWell(
                    onTap: widget.onPressed,
                    onHighlightChanged: trackHighlight,
                    customBorder: shape,
                    overlayColor: pgStateLayer(foreground),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: widget.size,
                        minHeight: widget.size,
                        maxHeight: widget.size,
                      ),
                      child: ExcludeSemantics(
                        child: Center(widthFactor: 1, child: content),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
