import 'dart:math' as math;

import 'package:flutter/material.dart' show Colors;
import 'package:flutter/widgets.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/map/map_data.dart';

/// A pin and the local point it is drawn at.
typedef PlacedPin = ({MapPin pin, Offset at});

/// Text, weight, text scale, fill and halo colour of a laid-out label.
typedef _LabelKey = (String, bool, double, int, int);

/// Text, font family, font package, size, colour and weight of a glyph.
typedef _GlyphKey = (String, String?, String?, double, int, int);

/// Draws map pins and their labels at constant screen size, and finds the pin
/// under a finger. Keeps laid-out text between frames.
class PinArtist {
  // Keyed by the colours themselves: during a theme animation every frame
  // has its own blend, and a key by brightness alone would keep one of
  // those blends for good.
  final Map<_LabelKey, (TextPainter, TextPainter)> _labels =
      <_LabelKey, (TextPainter, TextPainter)>{};
  final Map<_GlyphKey, TextPainter> _glyphs = <_GlyphKey, TextPainter>{};

  /// Laid-out text kept between frames. A theme animation adds a set per
  /// frame, so past these sizes the caches start again.
  static const int _maxLabels = 96;
  static const int _maxGlyphs = 64;

  void dispose() {
    _dropLabels();
    _dropGlyphs();
  }

  void _dropLabels() {
    for (final (TextPainter, TextPainter) p in _labels.values) {
      p.$1.dispose();
      p.$2.dispose();
    }
    _labels.clear();
  }

  void _dropGlyphs() {
    for (final TextPainter p in _glyphs.values) {
      p.dispose();
    }
    _glyphs.clear();
  }

  /// How many laid-out labels and glyphs are kept, for tests.
  @visibleForTesting
  int get debugCachedText => _labels.length + _glyphs.length;

  /// [pins] in the order they are drawn: ordinary pins, then the user, then
  /// selected pins on top.
  static List<MapPin> drawOrder(List<MapPin> pins) => <MapPin>[
    for (final MapPin p in pins)
      if (!p.selected && p.kind != MapPinKind.user) p,
    for (final MapPin p in pins)
      if (!p.selected && p.kind == MapPinKind.user) p,
    for (final MapPin p in pins)
      if (p.selected) p,
  ];

  /// Radius of the round body of [pin].
  static double radiusOf(MapPin pin) {
    final double k = pin.selected ? 1.3 : 1;
    return k *
        switch (pin.kind) {
          MapPinKind.start => 8.5,
          MapPinKind.finish => 12,
          MapPinKind.highlight => 13,
          MapPinKind.place => pin.icon == null ? 5 : 9.5,
          MapPinKind.waypoint => 11.5,
          MapPinKind.user => 10,
        };
  }

  /// Centre of the body of [pin] relative to its anchor: the flag of a
  /// finish pin stands above and to the right of the point it marks.
  static Offset bodyOffset(MapPin pin) => pin.kind == MapPinKind.finish
      ? Offset(6, -13) * (pin.selected ? 1.3 : 1)
      : Offset.zero;

  /// The pin under [local], if any: a selected pin first, then the topmost
  /// pin whose symbol contains the point, then the nearest within reach.
  static MapPin? hit(List<PlacedPin> pins, Offset local, {double reach = 24}) {
    MapPin? best;
    int bestRank = 9;
    double bestDistance = double.infinity;
    for (int i = pins.length - 1; i >= 0; i--) {
      final MapPin pin = pins[i].pin;
      final Offset body = pins[i].at + bodyOffset(pin);
      final double r = radiusOf(pin);
      final double d = (local - body).distance;
      // Written so that a pin with no usable position (NaN) is never hit,
      // rather than winning every tap.
      if (!(d <= math.max(reach, r + 6))) continue;
      final int rank = pin.selected ? 0 : (d <= r + 2 ? 1 : 2);
      if (rank < bestRank || (rank == 2 && bestRank == 2 && d < bestDistance)) {
        best = pin;
        bestRank = rank;
        bestDistance = d;
      }
    }
    return best;
  }

  /// What a screen reader says for [pin].
  static String describe(MapPin pin) {
    final String? label = pin.label;
    if (label != null && label.isNotEmpty) return label;
    return switch (pin.kind) {
      MapPinKind.start => 'Start',
      MapPinKind.finish => 'Finish',
      MapPinKind.user => 'Your position',
      MapPinKind.waypoint =>
        pin.number == null ? 'Stop' : 'Stop ${pin.number}',
      MapPinKind.highlight => 'Highlight',
      MapPinKind.place => 'Place',
    };
  }

  Object? _layoutKey;
  Map<int, Offset> _layout = const <int, Offset>{};

  /// Paints [pins], which must be in [drawOrder], with their labels placed
  /// so they do not overlap each other or other pins, and where possible
  /// clear of the polylines [avoid] gives (routes, in local pixels) and then
  /// of those [avoidSoftly] gives (trails, which a label may sit on sooner
  /// than on a route).
  ///
  /// Label placement is kept while [layoutKey] stays equal, so a pulsing
  /// pin does not lay the labels out again on every frame.
  void paint(
    Canvas canvas,
    Size size,
    List<PlacedPin> pins,
    PgColors c, {
    double? pulse,
    double textScale = 1,
    List<List<Offset>> Function()? avoid,
    List<List<Offset>> Function()? avoidSoftly,
    Object? layoutKey,
  }) {
    // Room for every label on screen, so a crowded map does not start
    // again on every frame.
    if (_labels.length > math.max(_maxLabels, pins.length * 2)) _dropLabels();
    if (_glyphs.length > math.max(_maxGlyphs, pins.length * 2)) _dropGlyphs();
    final Map<int, Offset> labelAt;
    if (layoutKey != null && layoutKey == _layoutKey) {
      labelAt = _layout;
    } else {
      labelAt = _placeLabels(
        size,
        pins,
        c,
        textScale,
        avoid?.call() ?? const <List<Offset>>[],
        avoidSoftly?.call() ?? const <List<Offset>>[],
      );
      _layout = labelAt;
      _layoutKey = layoutKey;
    }

    void drawLabel(int i) {
      final Offset? at = labelAt[i];
      if (at == null) return;
      final (TextPainter halo, TextPainter fill) = _label(pins[i].pin, c, textScale);
      halo.paint(canvas, at);
      fill.paint(canvas, at);
    }

    int i = 0;
    while (i < pins.length &&
        !pins[i].pin.selected &&
        pins[i].pin.kind != MapPinKind.user) {
      _pin(canvas, pins[i], c, pulse);
      i++;
    }
    final int ordinary = i;
    for (int k = 0; k < ordinary; k++) {
      drawLabel(k);
    }
    for (; i < pins.length && !pins[i].pin.selected; i++) {
      _pin(canvas, pins[i], c, pulse);
      drawLabel(i);
    }
    for (; i < pins.length; i++) {
      _pin(canvas, pins[i], c, pulse);
      drawLabel(i);
    }
  }

  /// Where each pin's label goes, by index into [pins]. Labels are placed
  /// in order of importance; a label that finds no free spot is left out,
  /// except a selected pin's, which is always shown.
  Map<int, Offset> _placeLabels(
    Size size,
    List<PlacedPin> pins,
    PgColors c,
    double textScale,
    List<List<Offset>> avoid,
    List<List<Offset>> soft,
  ) {
    final Rect box = (Offset.zero & size).deflate(2);
    final _Lines hard = _Lines(avoid);
    final _Lines gentle = _Lines(soft);
    // The lines a label keeps clear of, strictest first: every line, then
    // the routes alone, then none, as a label over a route is still better
    // than no label.
    final List<List<_Lines>> passes = <List<_Lines>>[
      <_Lines>[hard, gentle],
      if (!hard.isEmpty && !gentle.isEmpty) <_Lines>[hard],
      if (!hard.isEmpty || !gentle.isEmpty) const <_Lines>[],
    ];
    final List<Rect> taken = <Rect>[];
    final List<Rect> bodies = <Rect>[
      for (final PlacedPin p in pins)
        Rect.fromCircle(
          center: p.at + bodyOffset(p.pin),
          radius: radiusOf(p.pin) + 1,
        ),
    ];

    // Labels are placed in order of importance, then drawn in pin order.
    final List<int> byImportance = <int>[
      for (int i = 0; i < pins.length; i++)
        if (pins[i].pin.label != null && pins[i].pin.label!.isNotEmpty) i,
    ]..sort((int a, int b) => _rank(pins[a].pin).compareTo(_rank(pins[b].pin)));
    final Map<int, Offset> labelAt = <int, Offset>{};
    for (final int i in byImportance) {
      final MapPin pin = pins[i].pin;
      final (TextPainter halo, TextPainter _) = _label(pin, c, textScale);
      final Size s = halo.size;
      final Offset body = pins[i].at + bodyOffset(pin);
      final double r = radiusOf(pin) + 4;
      final double d = r * 0.72;
      final List<Offset> spots = <Offset>[
        Offset(body.dx + r, body.dy - s.height / 2),
        Offset(body.dx - r - s.width, body.dy - s.height / 2),
        Offset(body.dx - s.width / 2, body.dy - r - s.height),
        Offset(body.dx - s.width / 2, body.dy + r),
        Offset(body.dx + d, body.dy - d - s.height),
        Offset(body.dx + d, body.dy + d),
        Offset(body.dx - d - s.width, body.dy - d - s.height),
        Offset(body.dx - d - s.width, body.dy + d),
      ];
      Offset? chosen;
      for (final List<_Lines> lines in passes) {
        for (final Offset spot in spots) {
          final Rect rect = (spot & s).inflate(1.5);
          if (!box.contains(rect.topLeft) || !box.contains(rect.bottomRight)) {
            continue;
          }
          bool clash = false;
          for (final Rect t in taken) {
            if (t.overlaps(rect)) {
              clash = true;
              break;
            }
          }
          for (int j = 0; j < bodies.length && !clash; j++) {
            if (j != i && bodies[j].overlaps(rect)) clash = true;
          }
          if (!clash) {
            final Rect clear = rect.inflate(2.5);
            for (final _Lines l in lines) {
              if (l.crosses(clear)) {
                clash = true;
                break;
              }
            }
          }
          if (!clash) {
            chosen = spot;
            break;
          }
        }
        if (chosen != null) break;
      }
      if (chosen == null && pin.selected) {
        final Offset spot = spots.first;
        chosen = Offset(
          spot.dx.clamp(box.left, math.max(box.left, box.right - s.width)),
          spot.dy.clamp(box.top, math.max(box.top, box.bottom - s.height)),
        );
      }
      if (chosen != null) {
        labelAt[i] = chosen;
        taken.add((chosen & s).inflate(1.5));
      }
    }
    return labelAt;
  }

  /// Whether any segment of [line] passes through [rect].
  static bool _crosses(Rect rect, List<Offset> line) {
    for (int k = 0; k + 1 < line.length; k++) {
      final Offset a = line[k];
      final Offset b = line[k + 1];
      if (math.max(a.dx, b.dx) < rect.left ||
          math.min(a.dx, b.dx) > rect.right ||
          math.max(a.dy, b.dy) < rect.top ||
          math.min(a.dy, b.dy) > rect.bottom) {
        continue;
      }
      if (rect.contains(a) || rect.contains(b)) return true;
      if (_cut(a, b, rect.topLeft, rect.topRight) ||
          _cut(a, b, rect.topRight, rect.bottomRight) ||
          _cut(a, b, rect.bottomRight, rect.bottomLeft) ||
          _cut(a, b, rect.bottomLeft, rect.topLeft)) {
        return true;
      }
    }
    return false;
  }

  /// Whether segments [a]-[b] and [p]-[q] cross.
  static bool _cut(Offset a, Offset b, Offset p, Offset q) {
    double side(Offset o, Offset u, Offset v) =>
        (v.dx - u.dx) * (o.dy - u.dy) - (v.dy - u.dy) * (o.dx - u.dx);
    final double d1 = side(p, a, b);
    final double d2 = side(q, a, b);
    final double d3 = side(a, p, q);
    final double d4 = side(b, p, q);
    return ((d1 > 0) != (d2 > 0)) && ((d3 > 0) != (d4 > 0));
  }

  static int _rank(MapPin pin) {
    if (pin.selected) return 0;
    return switch (pin.kind) {
      MapPinKind.highlight => 1,
      MapPinKind.place => 2,
      MapPinKind.waypoint => 3,
      MapPinKind.start || MapPinKind.finish => 4,
      MapPinKind.user => 5,
    };
  }

  (TextPainter, TextPainter) _label(MapPin pin, PgColors c, double textScale) {
    final String text = pin.label ?? '';
    final bool strong = pin.selected;
    final _LabelKey key = (
      text,
      strong,
      textScale,
      c.mapLabel.toARGB32(),
      c.mapHalo.toARGB32(),
    );
    return _labels[key] ??= () {
      TextStyle style(Paint? stroke) => TextStyle(
        fontFamily: PgFonts.ui,
        fontSize: strong ? 12.5 : 11.5,
        fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
        height: 1.15,
        letterSpacing: 0.1,
        color: stroke == null ? c.mapLabel : null,
        foreground: stroke,
      );
      TextPainter painter(TextStyle s) => TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        textScaler: TextScaler.linear(textScale),
      )..layout(maxWidth: 160);
      final Paint halo = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeJoin = StrokeJoin.round
        ..color = c.mapHalo.withValues(alpha: 0.92);
      return (painter(style(halo)), painter(style(null)));
    }();
  }

  TextPainter _glyph(String text, String? family, String? package, double size, Color color, {FontWeight? weight}) {
    final _GlyphKey key = (
      text,
      family,
      package,
      size,
      color.toARGB32(),
      weight?.value ?? 0,
    );
    return _glyphs[key] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          package: package,
          fontSize: size,
          fontWeight: weight,
          height: 1,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  void _icon(Canvas canvas, Offset centre, IconData icon, double size, Color color) {
    final TextPainter p = _glyph(
      String.fromCharCode(icon.codePoint),
      icon.fontFamily,
      icon.fontPackage,
      size,
      color,
    );
    p.paint(canvas, centre - Offset(p.width / 2, p.height / 2));
  }

  static void _shadow(Canvas canvas, Offset at, double r, PgColors c) {
    canvas.drawCircle(
      at + const Offset(0, 1.3),
      r,
      Paint()
        ..color = c.shadow.withValues(alpha: math.min(0.6, c.shadow.a * 2.2))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
  }

  void _pin(Canvas canvas, PlacedPin placed, PgColors c, double? pulse) {
    final MapPin pin = placed.pin;
    final Offset p = placed.at;
    final bool sel = pin.selected;
    final double k = sel ? 1.3 : 1;
    switch (pin.kind) {
      case MapPinKind.start:
        final double r = 7 * k;
        _shadow(canvas, p, r + 1.6, c);
        canvas.drawCircle(p, r + 1.7, Paint()..color = c.surface);
        canvas.drawCircle(p, r, Paint()..color = c.good);
        canvas.drawCircle(p, r - 3.1 * k, Paint()..color = c.surface);
      case MapPinKind.finish:
        _flag(canvas, p, k, c);
      case MapPinKind.highlight:
        final double r = radiusOf(pin);
        _shadow(canvas, p, r, c);
        canvas.drawCircle(p, r, Paint()..color = c.surface);
        if (sel) {
          canvas.drawCircle(p, r - 2.4, Paint()..color = c.geru);
        } else {
          canvas.drawCircle(
            p,
            r - 0.8,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = c.pine.withValues(alpha: 0.5),
          );
        }
        final IconData? icon = pin.icon;
        if (icon != null) {
          _icon(canvas, p, icon, sel ? 18 : 15, sel ? c.onGeru : c.pine);
        } else {
          canvas.drawCircle(p, 3.2 * k, Paint()..color = sel ? c.onGeru : c.pine);
        }
      case MapPinKind.place:
        final IconData? icon = pin.icon;
        if (icon == null) {
          final double r = radiusOf(pin) - 1;
          canvas.drawCircle(p, r + 1.8, Paint()..color = c.mapHalo);
          canvas.drawCircle(p, r, Paint()..color = sel ? c.geru : c.mapLabel);
        } else {
          final double r = radiusOf(pin);
          _shadow(canvas, p, r, c);
          canvas.drawCircle(p, r, Paint()..color = sel ? c.geru : c.surface);
          if (!sel) {
            canvas.drawCircle(
              p,
              r - 0.6,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = c.mapLabel.withValues(alpha: 0.45),
            );
          }
          _icon(canvas, p, icon, sel ? 15 : 12, sel ? c.onGeru : c.mapLabel);
        }
      case MapPinKind.waypoint:
        final double r = radiusOf(pin);
        _shadow(canvas, p, r + 1.6, c);
        canvas.drawCircle(p, r + 1.7, Paint()..color = c.surface);
        canvas.drawCircle(p, r, Paint()..color = sel ? c.geru : c.ink);
        final int? n = pin.number;
        final Color on = sel ? c.onGeru : c.surface;
        if (n == null) {
          canvas.drawCircle(p, 3 * k, Paint()..color = on);
        } else {
          final TextPainter t = _glyph(
            '$n',
            PgFonts.ui,
            null,
            (n > 9 ? 10.5 : 12) * k,
            on,
            weight: FontWeight.w800,
          );
          t.paint(canvas, p - Offset(t.width / 2, t.height / 2));
        }
      case MapPinKind.user:
        _user(canvas, p, pin.heading, c, pulse);
    }
  }

  static void _flag(Canvas canvas, Offset p, double k, PgColors c) {
    final Offset top = p + Offset(0, -24 * k);
    final Rect cloth = Rect.fromLTWH(top.dx, top.dy, 14 * k, 10 * k);
    final Paint casing = Paint()
      ..color = c.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2 * k
      ..strokeCap = StrokeCap.round;
    canvas.drawShadow(
      Path()..addRect(cloth.inflate(1)),
      c.shadow,
      2,
      false,
    );
    canvas.drawLine(p, top, casing);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cloth.inflate(1.6 * k), Radius.circular(2 * k)),
      Paint()..color = c.surface,
    );
    canvas.drawLine(
      p,
      top,
      Paint()
        ..color = c.ink
        ..strokeWidth = 2 * k
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRect(cloth, Paint()..color = c.surface);
    final double cw = cloth.width / 4;
    final double ch = cloth.height / 3;
    final Paint check = Paint()..color = c.ink;
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 4; col++) {
        if ((row + col).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(cloth.left + col * cw, cloth.top + row * ch, cw, ch),
            check,
          );
        }
      }
    }
    canvas.drawCircle(p, 3.4 * k, Paint()..color = c.surface);
    canvas.drawCircle(p, 2.1 * k, Paint()..color = c.ink);
  }

  static void _user(Canvas canvas, Offset p, double? heading, PgColors c, double? pulse) {
    final Color blue = c.water;
    if (pulse != null) {
      final double t = pulse;
      canvas.drawCircle(
        p,
        11 + 22 * t,
        Paint()..color = blue.withValues(alpha: 0.3 * (1 - t) * (1 - t)),
      );
    } else {
      canvas.drawCircle(p, 19, Paint()..color = blue.withValues(alpha: 0.14));
    }
    if (heading != null && heading.isFinite) {
      final double a = heading - math.pi / 2;
      const double reach = 46;
      const double spread = 0.58;
      final Path wedge = Path()
        ..moveTo(p.dx, p.dy)
        ..arcTo(Rect.fromCircle(center: p, radius: reach), a - spread, 2 * spread, false)
        ..close();
      canvas.drawPath(
        wedge,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              blue.withValues(alpha: 0.7),
              blue.withValues(alpha: 0.45),
              blue.withValues(alpha: 0),
            ],
            stops: const <double>[0.2, 0.5, 1],
          ).createShader(Rect.fromCircle(center: p, radius: reach)),
      );
    }
    _shadow(canvas, p, 9.5, c);
    canvas.drawCircle(p, 10, Paint()..color = Colors.white);
    canvas.drawCircle(p, 7, Paint()..color = blue);
  }
}

/// Polylines in local pixels, cut into short runs that each know their
/// bounds, so testing a label against a whole trail network looks only at
/// the runs near it.
final class _Lines {
  _Lines(List<List<Offset>> lines) {
    for (final List<Offset> line in lines) {
      // Each run starts on the last point of the one before, so no segment
      // falls between two runs.
      for (int start = 0; start + 1 < line.length; start += _run - 1) {
        final List<Offset> run = line.sublist(
          start,
          math.min(line.length, start + _run),
        );
        double left = run.first.dx, right = left;
        double top = run.first.dy, bottom = top;
        for (final Offset p in run) {
          left = math.min(left, p.dx);
          right = math.max(right, p.dx);
          top = math.min(top, p.dy);
          bottom = math.max(bottom, p.dy);
        }
        _runs.add(run);
        _bounds.add(Rect.fromLTRB(left, top, right, bottom));
      }
    }
  }

  static const int _run = 24;
  final List<List<Offset>> _runs = <List<Offset>>[];
  final List<Rect> _bounds = <Rect>[];

  bool get isEmpty => _runs.isEmpty;

  /// Whether any of the lines passes through [rect].
  bool crosses(Rect rect) {
    for (int i = 0; i < _runs.length; i++) {
      final Rect b = _bounds[i];
      if (b.left > rect.right ||
          b.right < rect.left ||
          b.top > rect.bottom ||
          b.bottom < rect.top) {
        continue;
      }
      if (PinArtist._crosses(rect, _runs[i])) return true;
    }
    return false;
  }
}
