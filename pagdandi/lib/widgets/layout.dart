import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/buttons.dart';

/// Colours the components derive from the palette instead of adding tokens.
extension PgTint on PgColors {
  /// [color] washed into [over] (the card surface by default): the fill of
  /// soft badges, chips and discs. Stronger in dark mode, where a faint wash
  /// would disappear.
  Color soft(Color color, {Color? over}) => Color.alphaBlend(
    color.withValues(alpha: isDark ? 0.24 : 0.13),
    over ?? surface,
  );

  /// Translucent dark fill for small controls laid over pictures. It is the
  /// same in both themes, because the picture underneath is.
  Color get overlay => scrim.withValues(alpha: 0.5);

  /// Text and icons on pictures, on [overlay] and on [scrim]: always light
  /// (the paper colour in light mode, the ink colour in dark mode).
  Color get onScrim => isDark ? ink : bg;
}

/// The house state layer for an `InkWell` or a `ButtonStyle`: a faint wash of
/// [color] (the content colour) on hover, focus and press. Large surfaces
/// such as cards pass a [strength] below one so the wash stays a hint.
WidgetStateProperty<Color?> pgStateLayer(Color color, {double strength = 1}) {
  return WidgetStateProperty.resolveWith((Set<WidgetState> states) {
    final double alpha;
    if (states.contains(WidgetState.pressed)) {
      alpha = 0.10;
    } else if (states.contains(WidgetState.focused)) {
      alpha = 0.08;
    } else if (states.contains(WidgetState.hovered)) {
      alpha = 0.06;
    } else {
      return null;
    }
    return color.withValues(alpha: alpha * strength);
  });
}

/// Draws the house keyboard-focus ring around [child] while anything inside
/// it holds keyboard focus. Touch and mouse input never show it.
///
/// The ring is drawn [gap] pixels outside the part of the box that [inset]
/// leaves, with corners that follow [borderRadius], so it hugs what the user
/// sees (a 40-pixel pill in a 48-pixel tap target, say) rather than the area
/// that takes taps.
class FocusRing extends StatefulWidget {
  const FocusRing({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(Rd.pill)),
    this.inset = EdgeInsets.zero,
    this.gap = 2,
    this.color,
  });

  final Widget child;

  /// Corners of the focused shape. The ring's corners grow by [gap] so the
  /// two stay concentric.
  final BorderRadius borderRadius;

  /// How far the visible shape sits inside the child's box on each side.
  final EdgeInsets inset;

  /// Space between the shape and the ring.
  final double gap;

  /// Colour of the ring. Defaults to geru.
  final Color? color;

  /// Thickness of the ring.
  static const double width = 2;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;
  bool _keyboard = _isKeyboard(FocusManager.instance.highlightMode);

  static bool _isKeyboard(FocusHighlightMode mode) =>
      mode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    super.dispose();
  }

  void _onHighlightMode(FocusHighlightMode mode) {
    final keyboard = _isKeyboard(mode);
    if (keyboard != _keyboard) setState(() => _keyboard = keyboard);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      // Only listens: the focusable thing is inside.
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (bool value) {
        if (value != _focused) setState(() => _focused = value);
      },
      child: CustomPaint(
        foregroundPainter: _focused && _keyboard
            ? _FocusRingPainter(
                borderRadius: widget.borderRadius,
                inset: widget.inset,
                gap: widget.gap,
                color: widget.color ?? context.pg.geru,
              )
            : null,
        child: widget.child,
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.borderRadius,
    required this.inset,
    required this.gap,
    required this.color,
  });

  final BorderRadius borderRadius;
  final EdgeInsets inset;
  final double gap;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grow = gap + FocusRing.width / 2;
    final rect = inset.deflateRect(Offset.zero & size).inflate(grow);
    final radius = borderRadius + BorderRadius.circular(grow);
    canvas.drawRRect(
      radius.toRRect(rect),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = FocusRing.width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.inset != inset ||
      oldDelegate.gap != gap ||
      oldDelegate.color != color;
}

/// A pill inset from the edges of its box. As the `customBorder` of an
/// `InkWell` it keeps the ink inside a pill that is smaller than the area
/// taking the taps (a 40-pixel chip in a 48-pixel row, say).
class InsetPill extends ShapeBorder {
  const InsetPill(this.inset);

  /// How far the pill sits inside the box on each side.
  final EdgeInsets inset;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  Path _pill(Rect rect) {
    final inner = inset.deflateRect(rect);
    return Path()..addRRect(
      RRect.fromRectAndRadius(inner, Radius.circular(inner.shortestSide / 2)),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _pill(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _pill(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => InsetPill(inset * t);
}

/// Shrinks its child a touch while [pressed], and springs back after.
///
/// A quick tap is over before a frame is drawn, so the squeeze always plays
/// to the end before it releases. Does nothing when animations are disabled.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.pressed,
    required this.child,
    this.scale = 0.97,
  });

  final bool pressed;
  final Widget child;

  /// Size while pressed, relative to the resting size.
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
  );

  @override
  void didUpdateWidget(PressScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressed == oldWidget.pressed) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
      return;
    }
    if (widget.pressed) {
      _controller.forward();
    } else if (_controller.status == AnimationStatus.forward) {
      _controller.forward().whenCompleteOrCancel(() {
        if (mounted && !widget.pressed) _controller.reverse();
      });
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1, end: widget.scale).animate(_curve),
      child: widget.child,
    );
  }
}

/// Keeps track of whether an ink well is held down, for a state that
/// squeezes its widget with [PressScale] meanwhile.
///
/// Hand [trackHighlight] to `InkWell.onHighlightChanged` and read [pressed]
/// in `build`. Call [releasePress] from `didUpdateWidget` when the widget
/// stops taking taps: the ink well then reports the release in the middle of
/// a build, where a plain `setState` would throw.
mixin PressTracking<T extends StatefulWidget> on State<T> {
  bool _pressed = false;

  /// Whether the ink well is held down.
  bool get pressed => _pressed;

  /// For `InkWell.onHighlightChanged`.
  void trackHighlight(bool value) {
    if (value == _pressed) return;
    _pressed = value;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((Duration _) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  /// Forgets a press, for a widget that was disabled while held down.
  void releasePress() => _pressed = false;
}

/// Makes any child tappable with the house press feedback: it shrinks very
/// slightly while pressed. For cards built from artwork, where a ripple
/// would be hidden. (A [PgCard] with `onTap` already does this.)
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.borderRadius = const BorderRadius.all(Radius.circular(Rd.lg)),
    this.semanticLabel,
  });

  final Widget child;

  /// Called on tap. Null disables the feedback as well.
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Size while pressed, relative to the resting size.
  final double scale;

  /// Corners of the child, which the keyboard focus ring follows.
  final BorderRadius borderRadius;

  /// Read out by screen readers in place of nothing; the child's own text is
  /// still read after it.
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with PressTracking<Pressable> {
  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && widget.onLongPress == null) releasePress();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      pressed: pressed,
      scale: widget.scale,
      child: FocusRing(
        borderRadius: widget.borderRadius,
        child: Semantics(
          button: true,
          enabled: widget.onTap != null,
          label: widget.semanticLabel,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              onHighlightChanged: trackHighlight,
              borderRadius: widget.borderRadius,
              splashFactory: NoSplash.splashFactory,
              overlayColor: const WidgetStatePropertyAll<Color>(
                Colors.transparent,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The standard container: card surface, large radius, hairline border.
///
/// With [onTap] it becomes a button: a ripple clipped to its shape and a
/// slight squeeze while pressed. Content is clipped to the rounded shape, so
/// with `padding: EdgeInsets.zero` a picture can run to the edges.
class PgCard extends StatefulWidget {
  const PgCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(Sp.x4),
    this.color,
    this.borderColor,
    this.radius = Rd.lg,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  /// Fill. Defaults to the card surface.
  final Color? color;

  /// Hairline colour. Defaults to the line colour; pass
  /// `Colors.transparent` for a borderless tinted card.
  final Color? borderColor;
  final double radius;

  /// Read out by screen readers before the card's own text.
  final String? semanticLabel;

  @override
  State<PgCard> createState() => _PgCardState();
}

class _PgCardState extends State<PgCard> with PressTracking<PgCard> {
  @override
  void didUpdateWidget(PgCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && widget.onLongPress == null) releasePress();
  }

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final radius = BorderRadius.circular(widget.radius);
    final tappable = widget.onTap != null || widget.onLongPress != null;

    Widget content = Padding(padding: widget.padding, child: widget.child);
    if (tappable) {
      content = InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onHighlightChanged: trackHighlight,
        borderRadius: radius,
        overlayColor: pgStateLayer(pg.ink, strength: 0.7),
        child: content,
      );
    }

    final Widget card = Material(
      color: widget.color ?? pg.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: widget.borderColor ?? pg.line),
      ),
      child: content,
    );

    if (!tappable) {
      if (widget.semanticLabel == null) return card;
      return Semantics(label: widget.semanticLabel, child: card);
    }
    return PressScale(
      pressed: pressed,
      scale: 0.985,
      child: FocusRing(
        borderRadius: radius,
        child: Semantics(
          button: true,
          label: widget.semanticLabel,
          child: card,
        ),
      ),
    );
  }
}

/// A section title with an optional text action on the right ("See all").
///
/// It carries the screen's side margin itself, so headers line up across
/// screens even above full-bleed carousels. Inside an already padded parent
/// pass `padding: EdgeInsets.zero`. Every header is at least 48 high, with or
/// without an action, so the space around it is the same on every screen.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: Sp.screen),
  });

  final String title;

  /// A quiet second line under the title.
  final String? subtitle;

  /// Label of the trailing action. Shown only together with [onAction].
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  /// Side padding of the trailing text button. The button is nudged out by
  /// the same amount so its label, not its ink, sits on the margin.
  static const double _actionInset = 12;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    final hasAction = actionLabel != null && onAction != null;

    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            // The action sits on the title's baseline, also when a subtitle
            // makes the block taller.
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: tt.headlineSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: tt.bodySmall?.copyWith(color: pg.inkSoft),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (hasAction) ...<Widget>[
                const SizedBox(width: Sp.x2),
                Transform.translate(
                  offset: Offset(
                    Directionality.of(context) == TextDirection.rtl
                        ? -_actionInset
                        : _actionInset,
                    0,
                  ),
                  child: TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _actionInset,
                      ),
                    ),
                    child: Text(actionLabel!, maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What a list shows when it has nothing to show: an icon in a soft disc, a
/// title, a line of explanation and, optionally, one thing to do about it.
///
/// Given a short space (a card, half a screen) it draws a smaller disc and
/// tighter gaps, so the button stays in view; only when even that does not
/// fit does it scroll.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;

  /// Label of the button. Shown only together with [onAction].
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Below this height the compact layout is used. The full layout needs
  /// about this much with a two-line title and message at a large text size.
  static const double compactBelow = 420;

  @override
  Widget build(BuildContext context) {
    final pg = context.pg;
    final tt = context.tt;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxHeight < compactBelow;
        final double disc = compact ? 56 : 76;
        final double gap = compact ? Sp.x3 : Sp.x5;
        return Center(
          // Scrolls rather than overflows when squeezed into a short space.
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: Sp.x8,
              vertical: compact ? Sp.x4 : Sp.x6,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: disc,
                    height: disc,
                    decoration: BoxDecoration(
                      color: pg.geruSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: disc * 0.45, color: pg.onGeruSoft),
                  ),
                  SizedBox(height: gap),
                  Text(
                    title,
                    // The compact title keeps the display face, a size down.
                    style: compact
                        ? tt.headlineSmall?.copyWith(
                            fontSize: tt.titleLarge?.fontSize,
                          )
                        : tt.headlineSmall,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (message != null) ...<Widget>[
                    const SizedBox(height: Sp.x2),
                    Text(
                      message!,
                      style: tt.bodyMedium?.copyWith(color: pg.inkSoft),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (actionLabel != null && onAction != null) ...<Widget>[
                    SizedBox(height: gap),
                    FilledButton(
                      onPressed: onAction,
                      child: Text(
                        actionLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Entrance animation: the child fades in while sliding [distance] pixels
/// into place, once, when it first appears. With animations disabled the
/// child is simply there.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = Mo.slow,
    this.distance = 16,
    this.axis = Axis.vertical,
    this.curve = Mo.ease,
  });

  /// The [index]th item of a list: each item starts [step] after the one
  /// before it. Items far down the list stop adding delay, so a long list
  /// never keeps anyone waiting.
  FadeSlideIn.staggered({
    super.key,
    required int index,
    required this.child,
    Duration step = staggerStep,
    Duration delay = Duration.zero,
    this.duration = Mo.slow,
    this.distance = 16,
    this.axis = Axis.vertical,
    this.curve = Mo.ease,
  }) : delay = delay + step * math.min(index, _maxStaggered);

  final Widget child;

  /// Time to wait before starting.
  final Duration delay;
  final Duration duration;

  /// How far the child travels. Positive comes up from below (or in from the
  /// right when [axis] is horizontal), negative the other way.
  final double distance;
  final Axis axis;
  final Curve curve;

  /// Default gap between two staggered items.
  static const Duration staggerStep = Duration(milliseconds: 60);

  static const int _maxStaggered = 8;

  /// Wraps each of [children] so they enter one after another. Handy for the
  /// `children` of a Column or ListView.
  static List<Widget> stagger(
    List<Widget> children, {
    Duration step = staggerStep,
    Duration delay = Duration.zero,
    double distance = 16,
  }) {
    return <Widget>[
      for (var i = 0; i < children.length; i++)
        FadeSlideIn.staggered(
          index: i,
          step: step,
          delay: delay,
          distance: distance,
          child: children[i],
        ),
    ];
  }

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _progress;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // The wait is part of the one animation rather than a timer, so nothing
    // is left pending if the widget goes away early.
    final total = widget.delay + widget.duration;
    final totalMs = math.max(1, total.inMilliseconds);
    _controller = AnimationController(vsync: this, duration: total);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        (widget.delay.inMilliseconds / totalMs).clamp(0.0, 1.0),
        1,
        curve: widget.curve,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final t = _progress.value;
        final shift = (1 - t) * widget.distance;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: widget.axis == Axis.vertical
                ? Offset(0, shift)
                : Offset(shift, 0),
            child: child,
          ),
        );
      },
    );
  }
}

/// Shows a modal bottom sheet in the house style and returns what it was
/// popped with.
///
/// The sheet hugs its content up to most of the screen height, keeps clear of
/// the keyboard and the system bars, and gets its drag handle from the theme.
/// With a [title] it gets a header row with a close button. The body scrolls
/// when it does not fit; pass `scrollable: false` for a body that brings its
/// own scroll view.
Future<T?> showPgSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  bool scrollable = true,
  bool dismissible = true,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(
    Sp.screen,
    0,
    Sp.screen,
    Sp.x5,
  ),
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    constraints: const BoxConstraints(maxWidth: 640),
    // With animations turned off the sheet is simply there, and gone.
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (BuildContext sheetContext) => _PgSheet(
      title: title,
      scrollable: scrollable,
      padding: padding,
      child: Builder(builder: builder),
    ),
  );
}

class _PgSheet extends StatelessWidget {
  const _PgSheet({
    required this.title,
    required this.scrollable,
    required this.padding,
    required this.child,
  });

  final String? title;
  final bool scrollable;
  final EdgeInsetsGeometry padding;
  final Widget child;

  static const double _closeSize = 36;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final tt = context.tt;
    // Leave a strip of the page visible above the sheet, minus whatever the
    // keyboard takes.
    final maxHeight = math.max(
      160.0,
      media.size.height * 0.88 - media.viewInsets.bottom,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (title != null)
                Padding(
                  // The close disc, not its larger tap area, sits on the
                  // margin, in line with the content below.
                  padding: const EdgeInsetsDirectional.only(
                    start: Sp.screen,
                    end:
                        Sp.screen - (kMinInteractiveDimension - _closeSize) / 2,
                    bottom: Sp.x2,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title!,
                            style: tt.headlineSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: Sp.x2),
                      CircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        variant: CircleIconVariant.tonal,
                        size: _closeSize,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
              Flexible(
                child: scrollable
                    ? SingleChildScrollView(padding: padding, child: child)
                    : Padding(padding: padding, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a floating snack bar with an optional leading [icon], replacing any
/// that is still on screen. Needs a Scaffold above [context].
///
/// The toast goes away by itself after [duration]: four seconds, or six when
/// it carries an action, which takes longer to read and reach. While a
/// screen reader is running, a toast with an action stays until it is used,
/// so nobody misses the chance to undo.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showPgToast(
  BuildContext context,
  String message, {
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final pg = context.pg;
  final bool hasAction = actionLabel != null && onAction != null;
  final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      duration: duration ?? Duration(seconds: hasAction ? 6 : 4),
      persist: hasAction && MediaQuery.accessibleNavigationOf(context),
      content: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            // The bar is ink-coloured, so its content takes the page colour.
            Icon(icon, size: 20, color: pg.bg),
            const SizedBox(width: Sp.x3),
          ],
          Expanded(
            child: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      action: hasAction
          ? SnackBarAction(label: actionLabel, onPressed: onAction)
          : null,
    ),
    // With animations turned off the toast is simply there, and gone.
    snackBarAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
  );
}
