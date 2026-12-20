import 'package:flutter/material.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/layout.dart';

/// A selectable pill for filter rows.
///
/// Selected chips are tinted, outlined and lead with a check mark, so the
/// state does not hang on colour alone. A chip with a null [onTap] is
/// disabled; for a label that is never tappable use [TagPill].
class PgChip extends StatelessWidget {
  const PgChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.accent,
    this.trailingIcon,
  });

  final String label;

  /// Called on tap; the parent flips [selected]. Null disables the chip.
  final VoidCallback? onTap;

  /// Leading icon. While selected its place is taken by the check mark.
  final IconData? icon;
  final bool selected;

  /// Colour of the leading icon and of the selected state. Defaults to geru.
  final Color? accent;

  /// Small icon after the label, e.g. a caret on a chip that opens a sheet.
  final IconData? trailingIcon;

  /// Height of the visible pill. The chip itself is 48 high to take taps.
  static const double pillHeight = 40;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final bool enabled = onTap != null;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration fast = reduceMotion ? Duration.zero : Mo.fast;

    final Color tone = accent ?? pg.geru;
    final Color fill = selected
        ? (accent == null ? pg.geruSoft : pg.soft(tone))
        : pg.surfaceAlt;
    final Color text = !enabled
        ? pg.inkFaint
        : (selected && accent == null ? pg.onGeruSoft : pg.ink);
    final Color leading = !enabled
        ? pg.inkFaint
        : (selected || accent != null ? tone : pg.inkSoft);

    final bool hasLeading = selected || icon != null;
    final Widget leadingIcon = AnimatedSwitcher(
      duration: fast,
      transitionBuilder: (Widget child, Animation<double> animation) =>
          ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
      child: Icon(
        selected ? Icons.check_rounded : icon,
        key: ValueKey<bool>(selected),
        size: 18,
        color: leading,
      ),
    );

    final Widget pill = AnimatedContainer(
      duration: fast,
      curve: Mo.ease,
      height: pillHeight,
      padding: EdgeInsets.only(
        left: hasLeading ? Sp.x3 : Sp.x4,
        right: trailingIcon != null ? Sp.x2 + 2 : Sp.x4,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(Rd.pill),
        border: Border.all(
          color: selected && enabled ? tone : fill,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AnimatedSize(
            duration: fast,
            curve: Mo.ease,
            alignment: Alignment.centerLeft,
            child: hasLeading
                ? Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: leadingIcon,
                  )
                : const SizedBox(height: 18),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelLarge?.copyWith(color: text),
            ),
          ),
          if (trailingIcon != null) ...<Widget>[
            const SizedBox(width: 2),
            Icon(trailingIcon, size: 18, color: enabled ? pg.inkSoft : text),
          ],
        ],
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const InsetPill(
            EdgeInsets.symmetric(
              vertical: (kMinInteractiveDimension - pillHeight) / 2,
            ),
          ),
          overlayColor: pgStateLayer(pg.ink),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: kMinInteractiveDimension,
              minHeight: kMinInteractiveDimension,
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}

/// A [PgChip] for one [Sport], with that sport's icon and colour.
class SportChip extends StatelessWidget {
  const SportChip(
    this.sport, {
    super.key,
    required this.onTap,
    this.selected = false,
    this.label,
  });

  final Sport sport;
  final VoidCallback? onTap;
  final bool selected;

  /// Overrides the sport's short name.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return PgChip(
      label: label ?? sport.label,
      icon: sport.icon,
      accent: context.pg.sport(sport),
      selected: selected,
      onTap: onTap,
    );
  }
}

/// A sport's icon on a softly tinted disc (or rounded square), [size] across.
/// Typical sizes: 24 in dense rows, 36 in lists, 48 for headers.
class SportBadge extends StatelessWidget {
  const SportBadge(
    this.sport, {
    super.key,
    this.size = 36,
    this.square = false,
    this.solid = false,
  });

  final Sport sport;
  final double size;

  /// A rounded square instead of a disc.
  final bool square;

  /// Full-strength fill with a contrasting icon, for use on maps and over
  /// pictures where a soft tint would be lost.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final color = pg.sport(sport);
    return Semantics(
      label: sport.label,
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: solid ? color : pg.soft(color),
          shape: square ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: square ? BorderRadius.circular(size * 0.3) : null,
        ),
        child: Icon(
          sport.icon,
          size: (size * 0.56).roundToDouble(),
          // On the solid fill the icon takes the page colour: light on the
          // deep light-mode colours, dark on the pale dark-mode ones.
          color: solid ? pg.bg : color,
        ),
      ),
    );
  }
}

/// How hard a route is: a coloured dot and the word. The word is always
/// there, so the grade never depends on telling the colours apart.
class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge(this.difficulty, {super.key, this.filled = true});

  final Difficulty difficulty;

  /// Whether the dot and label sit in a tinted pill. Turn it off in dense
  /// rows of plain text.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final color = pg.difficulty(difficulty);
    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            difficulty.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelMedium?.copyWith(
              color: filled ? pg.ink : pg.inkSoft,
            ),
          ),
        ),
      ],
    );
    if (!filled) return content;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: pg.soft(color),
        borderRadius: BorderRadius.circular(Rd.pill),
      ),
      child: content,
    );
  }
}

/// Colour families of a [TagPill].
enum TagTone {
  neutral,
  geru,
  pine,
  marigold,

  /// Translucent dark with light text, for tags laid over pictures.
  overlay,
}

/// A tiny label pill, not tappable: "Loop", "New", "Offline".
class TagPill extends StatelessWidget {
  const TagPill(
    this.label, {
    super.key,
    this.icon,
    this.tone = TagTone.neutral,
  });

  final String label;
  final IconData? icon;
  final TagTone tone;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final Color fill;
    final Color text;
    switch (tone) {
      case TagTone.neutral:
        fill = pg.surfaceAlt;
        text = pg.inkSoft;
      case TagTone.geru:
        fill = pg.geruSoft;
        text = pg.onGeruSoft;
      case TagTone.pine:
        fill = pg.pineSoft;
        text = pg.onPineSoft;
      case TagTone.marigold:
        fill = pg.soft(pg.marigold);
        // Marigold itself is too pale to read on its own light tint.
        text = pg.isDark ? pg.marigold : pg.onMarigold;
      case TagTone.overlay:
        fill = pg.scrim;
        text = pg.onScrim;
    }
    return Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 8 : 6, 3, 8, 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(Rd.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: text),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: PgFonts.ui,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                height: 1.3,
                letterSpacing: 0.2,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
