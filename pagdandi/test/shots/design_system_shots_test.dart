import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/format.dart';
import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
import 'package:pagdandi/core/theme/tokens.dart';
import 'package:pagdandi/widgets/avatar.dart';
import 'package:pagdandi/widgets/brand.dart';
import 'package:pagdandi/widgets/buttons.dart';
import 'package:pagdandi/widgets/chips.dart';
import 'package:pagdandi/widgets/controls.dart';
import 'package:pagdandi/widgets/layout.dart';
import 'package:pagdandi/widgets/stats.dart';

import '../support/shots.dart';

// Contact sheets of the design system. Run with PG_SHOTS=1 to write the PNGs
// to build/shots/ds_*.png; without it the same code runs as smoke tests.

// ---------------------------------------------------------------------------
// Logo sketches that were not chosen. They stay here, next to the mark that
// was, so the comparison sheet can always be rendered again.
// ---------------------------------------------------------------------------

abstract class _Sketch extends CustomPainter {
  const _Sketch();

  /// Where the sketch puts the destination dot; the early sketches were
  /// drawn around this spot.
  Offset get dot => const Offset(74.5, 21.5);

  void glyph(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      BrandMarkPainter.tilePath(size.shortestSide),
      Paint()..color = PgColors.light.geru,
    );
    canvas.save();
    canvas.scale(size.shortestSide / BrandGlyph.grid);
    glyph(canvas);
    canvas.drawCircle(
      dot,
      BrandGlyph.dotRadius,
      Paint()..color = PgColors.light.marigold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sketch A: one ribbon of constant width with round hairpins.
class _RibbonSketch extends _Sketch {
  const _RibbonSketch();

  static const List<Offset> _corners = <Offset>[
    Offset(21, 77),
    Offset(84, 66),
    Offset(18, 49),
    Offset(60, 39),
  ];
  static const double _bend = 5.5;

  @override
  void glyph(Canvas canvas) {
    final path = Path()..moveTo(_corners.first.dx, _corners.first.dy);
    for (var i = 1; i < _corners.length - 1; i++) {
      final corner = _corners[i];
      final back = _corners[i - 1] - corner;
      final ahead = _corners[i + 1] - corner;
      final b = back / back.distance;
      final a = ahead / ahead.distance;
      final angle = math.acos(b.dx * a.dx + b.dy * a.dy);
      final cut = _bend / math.tan(angle / 2);
      final from = corner + b * cut;
      final to = corner + a * cut;
      path
        ..lineTo(from.dx, from.dy)
        ..arcToPoint(
          to,
          radius: const Radius.circular(_bend),
          clockwise: b.dx * a.dy - b.dy * a.dx < 0,
        );
    }
    path.lineTo(_corners.last.dx, _corners.last.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = PgColors.light.bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

/// Sketch B: one unbroken brush sweep.
class _SweepSketch extends _Sketch {
  const _SweepSketch();

  @override
  void glyph(Canvas canvas) {
    final centre = Path()
      ..moveTo(20, 79)
      ..cubicTo(52, 82, 84, 76, 78, 64)
      ..cubicTo(72, 52, 26, 62, 28, 48)
      ..cubicTo(30, 38, 50, 40, 61, 37);
    // A tapering stroke, stamped as overlapping discs along the centre line.
    final stroke = Path();
    for (final metric in centre.computeMetrics()) {
      for (var d = 0.0; d <= metric.length; d += 0.3) {
        stroke.addOval(
          Rect.fromCircle(
            center: metric.getTangentForOffset(d)!.position,
            radius: ui.lerpDouble(6.5, 3.1, d / metric.length)!,
          ),
        );
      }
    }
    canvas.drawPath(stroke, Paint()..color = PgColors.light.bg);
  }
}

/// Sketch C: the first draft of the chosen idea, three tapering legs whose
/// two turns mirror each other. Same construction as [BrandGlyph], copied so
/// the draft can be drawn beside the final numbers.
class _MirroredSketch extends _Sketch {
  const _MirroredSketch();

  // Start, bend and end of each leg, then the half-widths at both ends.
  static const List<(Offset, Offset, Offset, double, double)> _legs =
      <(Offset, Offset, Offset, double, double)>[
        (Offset(22, 77), Offset(50, 75), Offset(77.5, 65), 6.25, 5.25),
        (Offset(77.5, 65), Offset(56.5, 58.5), Offset(36, 47), 5.25, 4.25),
        (Offset(36, 47), Offset(49.5, 42), Offset(61, 32.5), 4.25, 3.25),
      ];

  static Offset _unit(Offset v) => v / v.distance;

  static Offset _turn(Offset v) => Offset(-v.dy, v.dx);

  static Offset _meet(Offset p, Offset pTo, Offset q, Offset qTo) {
    final d1 = pTo - p;
    final d2 = qTo - q;
    final cross = d1.dx * d2.dy - d1.dy * d2.dx;
    final w = q - p;
    return p + d1 * ((w.dx * d2.dy - w.dy * d2.dx) / cross);
  }

  @override
  void glyph(Canvas canvas) {
    final path = Path();
    for (final (a, c, b, ra, rb) in _legs) {
      final tA = _unit(c - a);
      final tB = _unit(b - c);
      final nA = _turn(tA);
      final nB = _turn(tB);
      final rm = (ra + rb) / 2;
      Offset control(double side) => _meet(
        a + nA * (side * ra),
        c + nA * (side * rm),
        b + nB * (side * rb),
        c + nB * (side * rm),
      );
      final near = control(1);
      final far = control(-1);
      final startNear = a + nA * ra;
      final startFar = a - nA * ra;
      final endNear = b + nB * rb;
      final endFar = b - nB * rb;
      path
        ..moveTo(startNear.dx, startNear.dy)
        ..quadraticBezierTo(near.dx, near.dy, endNear.dx, endNear.dy)
        ..arcToPoint(b + tB * rb, radius: Radius.circular(rb), clockwise: false)
        ..arcToPoint(endFar, radius: Radius.circular(rb), clockwise: false)
        ..quadraticBezierTo(far.dx, far.dy, startFar.dx, startFar.dy)
        ..arcToPoint(a - tA * ra, radius: Radius.circular(ra), clockwise: false)
        ..arcToPoint(startNear, radius: Radius.circular(ra), clockwise: false)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = PgColors.light.bg);
  }
}

// ---------------------------------------------------------------------------
// Specimen data.
// ---------------------------------------------------------------------------

/// Fictional people from different regions, for the avatar specimens.
const List<Person> _people = <Person>[
  Person(id: 'p0', name: 'Tara Deshmukh', home: 'Pune', hue: 14),
  Person(id: 'p1', name: 'Arjun Nair', home: 'Kochi', hue: 205),
  Person(id: 'p2', name: 'Meera Iyer', home: 'Chennai', hue: 320),
  Person(id: 'p3', name: 'Kabir Sethi', home: 'Delhi', hue: 48),
  Person(id: 'p4', name: 'Ananya Bose', home: 'Kolkata', hue: 268),
  Person(id: 'p5', name: 'Rohan Kulkarni', home: 'Nashik', hue: 140),
  Person(id: 'p6', name: 'Zoya Qureshi', home: 'Lucknow', hue: 350),
  Person(id: 'p7', name: 'Tenzin Dolma', home: 'Dharamshala', hue: 180),
  Person(id: 'p8', name: 'Ishaan Reddy', home: 'Hyderabad', hue: 95),
  Person(id: 'p9', name: 'Lalrin Pachuau', home: 'Aizawl', hue: 235),
  Person(id: 'p10', name: 'Gurpreet Kaur', home: 'Amritsar', hue: 30),
  Person(id: 'p11', name: 'Neha Joshi', home: 'Dehradun', hue: 290),
];

/// Monthly kilometres for the chart specimens.
const List<double> _monthKm = <double>[
  42,
  38,
  55,
  31,
  12,
  18,
  64,
  71,
  48,
  59,
  86,
  44,
];

const UnitSystem _metric = UnitSystem.metric;

// ---------------------------------------------------------------------------
// Sheet scaffolding.
// ---------------------------------------------------------------------------

/// A caption above a specimen.
class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: PgType.overline(context));
  }
}

/// A captioned group of specimens.
class _Section extends StatelessWidget {
  const _Section(this.caption, this.child);
  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Caption(caption),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// A titled page of sections.
class _Sheet extends StatelessWidget {
  const _Sheet(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: context.tt.headlineMedium),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }
}

/// A row of specimens that wraps.
class _Row extends StatelessWidget {
  const _Row(this.children, {this.spacing = 12});
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// A stand-in picture for components that sit on artwork: a pale dusk sky
/// over two ridges, the worst case for a translucent control.
class _Artwork extends CustomPainter {
  const _Artwork();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFF6DDB0), Color(0xFFE9A577)],
        ).createShader(rect),
    );
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.62)
        ..quadraticBezierTo(w * 0.28, h * 0.38, w * 0.55, h * 0.56)
        ..quadraticBezierTo(w * 0.8, h * 0.7, w, h * 0.5)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF8A9470),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.86)
        ..quadraticBezierTo(w * 0.45, h * 0.66, w, h * 0.9)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF3F5A45),
    );
  }

  @override
  bool shouldRepaint(_Artwork oldDelegate) => false;
}

/// Specimens laid over [_Artwork].
class _OnArtwork extends StatelessWidget {
  const _OnArtwork({required this.child, this.height = 112});
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Rd.lg),
      child: CustomPaint(
        painter: const _Artwork(),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        ),
      ),
    );
  }
}

void _noop() {}

// ---------------------------------------------------------------------------
// The sheets.
// ---------------------------------------------------------------------------

Widget _buttonsSheet(PgColors c) {
  return _Sheet('Buttons', <Widget>[
    const _Section(
      'CircleIconButton · surface: rest, toggled, badge, floating, disabled',
      _Row(<Widget>[
        CircleIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.bookmark_border_rounded,
          selectedIcon: Icons.bookmark_rounded,
          selected: true,
          tooltip: 'Save',
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          badgeCount: 3,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.my_location_rounded,
          tooltip: 'Centre the map',
          floating: true,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.ios_share_rounded,
          tooltip: 'Share',
          onPressed: null,
        ),
      ]),
    ),
    const _Section(
      'Sizes 32 · 40 · 48 · 56',
      _Row(<Widget>[
        CircleIconButton(
          icon: Icons.close_rounded,
          tooltip: 'Close',
          size: 32,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.search_rounded,
          tooltip: 'Search',
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Filters',
          size: 48,
          badgeCount: 12,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.layers_rounded,
          tooltip: 'Map layers',
          size: 56,
          onPressed: _noop,
        ),
      ]),
    ),
    const _Section(
      'Tonal: rest, toggled, badge, disabled',
      _Row(<Widget>[
        CircleIconButton(
          icon: Icons.more_horiz_rounded,
          tooltip: 'More',
          variant: CircleIconVariant.tonal,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.favorite_border_rounded,
          selectedIcon: Icons.favorite_rounded,
          selected: true,
          tooltip: 'Kudos',
          variant: CircleIconVariant.tonal,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          variant: CircleIconVariant.tonal,
          badgeCount: 128,
          onPressed: _noop,
        ),
        CircleIconButton(
          icon: Icons.ios_share_rounded,
          tooltip: 'Share',
          variant: CircleIconVariant.tonal,
          onPressed: null,
        ),
      ]),
    ),
    const _Section(
      'Overlay, on artwork: rest, toggled, badge, disabled',
      _OnArtwork(
        height: 76,
        child: _Row(<Widget>[
          CircleIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            variant: CircleIconVariant.overlay,
            onPressed: _noop,
          ),
          CircleIconButton(
            icon: Icons.bookmark_border_rounded,
            selectedIcon: Icons.bookmark_rounded,
            selected: true,
            tooltip: 'Save',
            variant: CircleIconVariant.overlay,
            onPressed: _noop,
          ),
          CircleIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            variant: CircleIconVariant.overlay,
            badgeCount: 2,
            onPressed: _noop,
          ),
          CircleIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Share',
            variant: CircleIconVariant.overlay,
            onPressed: null,
          ),
        ]),
      ),
    ),
    const _Section(
      'PgFab · geru, pine, ink, surface, disabled',
      _Row(spacing: 16, <Widget>[
        PgFab(
          icon: Icons.fiber_manual_record_rounded,
          tooltip: 'Record',
          onPressed: _noop,
        ),
        PgFab(
          icon: Icons.play_arrow_rounded,
          tooltip: 'Resume',
          tone: PgFabTone.pine,
          onPressed: _noop,
        ),
        PgFab(
          icon: Icons.stop_rounded,
          tooltip: 'Stop',
          tone: PgFabTone.ink,
          onPressed: _noop,
        ),
        PgFab(
          icon: Icons.my_location_rounded,
          tooltip: 'Centre the map',
          tone: PgFabTone.surface,
          size: 52,
          onPressed: _noop,
        ),
        PgFab(icon: Icons.pause_rounded, tooltip: 'Pause', onPressed: null),
      ]),
    ),
    const _Section(
      'PgFab with a label',
      _Row(spacing: 16, <Widget>[
        PgFab(
          icon: Icons.play_arrow_rounded,
          label: 'Start',
          tooltip: 'Start recording',
          onPressed: _noop,
        ),
        PgFab(
          icon: Icons.flag_rounded,
          label: 'Finish',
          tooltip: 'Finish the outing',
          tone: PgFabTone.ink,
          size: 52,
          onPressed: _noop,
        ),
      ]),
    ),
    _Section(
      'Theme buttons, for comparison',
      _Row(<Widget>[
        FilledButton(onPressed: _noop, child: const Text('Start route')),
        OutlinedButton(onPressed: _noop, child: const Text('Save')),
        TextButton(onPressed: _noop, child: const Text('See all')),
      ]),
    ),
  ]);
}

Widget _chipsSheet(PgColors c) {
  return _Sheet('Chips, badges and tags', <Widget>[
    const _Section(
      'PgChip · rest, selected, icon, menu, disabled, disabled selected',
      _Row(spacing: 8, <Widget>[
        PgChip(label: 'Loops', onTap: _noop),
        PgChip(label: 'Under 10 km', selected: true, onTap: _noop),
        PgChip(label: 'Near me', icon: Icons.near_me_rounded, onTap: _noop),
        PgChip(
          label: 'Sort',
          trailingIcon: Icons.expand_more_rounded,
          onTap: _noop,
        ),
        PgChip(label: 'Offline', onTap: null),
        PgChip(label: 'Saved', selected: true, onTap: null),
      ]),
    ),
    const _Section(
      'A long label in a narrow space',
      SizedBox(
        width: 220,
        child: PgChip(
          label: 'Monsoon waterfalls of the Sahyadri',
          icon: Icons.forest_rounded,
          onTap: _noop,
        ),
      ),
    ),
    _Section(
      'SportChip · rest and selected',
      _Row(spacing: 8, <Widget>[
        for (final sport in Sport.values)
          SportChip(sport, selected: sport.index.isEven, onTap: _noop),
      ]),
    ),
    _Section(
      'SportBadge · 24, 36, 48, square, solid',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Row(spacing: 10, <Widget>[
            for (final sport in Sport.values) SportBadge(sport, size: 24),
            const SizedBox(width: 6),
            for (final sport in Sport.values) SportBadge(sport),
          ]),
          const SizedBox(height: 12),
          _Row(spacing: 10, <Widget>[
            for (final sport in Sport.values)
              SportBadge(sport, size: 48, square: true),
            const SizedBox(width: 6),
            for (final sport in Sport.values.take(2))
              SportBadge(sport, size: 36, solid: true),
          ]),
        ],
      ),
    ),
    _Section(
      'DifficultyBadge · filled and plain',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Row(spacing: 8, <Widget>[
            for (final d in Difficulty.values) DifficultyBadge(d),
          ]),
          const SizedBox(height: 12),
          _Row(spacing: 16, <Widget>[
            for (final d in Difficulty.values)
              DifficultyBadge(d, filled: false),
          ]),
        ],
      ),
    ),
    const _Section(
      'TagPill · neutral, geru, pine, marigold',
      _Row(spacing: 8, <Widget>[
        TagPill('Loop'),
        TagPill('New', tone: TagTone.geru),
        TagPill('Offline', icon: Icons.offline_pin_rounded, tone: TagTone.pine),
        TagPill(
          'Best in winter',
          icon: Icons.wb_sunny_rounded,
          tone: TagTone.marigold,
        ),
        TagPill('Planned by you', icon: Icons.route_rounded),
      ]),
    ),
    const _Section(
      'TagPill and SportBadge on artwork',
      _OnArtwork(
        height: 64,
        child: Align(
          alignment: Alignment.topLeft,
          child: _Row(spacing: 8, <Widget>[
            TagPill('Loop', tone: TagTone.overlay),
            TagPill(
              'Offline',
              icon: Icons.offline_pin_rounded,
              tone: TagTone.overlay,
            ),
            SportBadge(Sport.hike, size: 28, solid: true),
          ]),
        ),
      ),
    ),
  ]);
}

Widget _statsSheet(PgColors c) {
  final km = Fmt.distanceNumber(12.43, _metric);
  final up = Fmt.elevationNumber(890, _metric);
  final time = Fmt.durationCompact(272);
  final top = Fmt.elevationNumber(1646, _metric);
  return Builder(
    builder: (BuildContext context) {
      return _Sheet('Statistics', <Widget>[
        _Section(
          'StatTile · small, medium, large',
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              StatTile(
                label: 'Distance',
                value: km,
                unit: 'km',
                size: StatSize.small,
              ),
              const SizedBox(width: 28),
              StatTile(label: 'Distance', value: km, unit: 'km'),
              const SizedBox(width: 28),
              StatTile(
                label: 'Distance',
                value: km,
                unit: 'km',
                size: StatSize.large,
              ),
            ],
          ),
        ),
        _Section(
          'With icon · coloured · centred',
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              StatTile(
                label: 'Ascent',
                value: up,
                unit: 'm',
                icon: Icons.trending_up_rounded,
              ),
              const SizedBox(width: 28),
              StatTile(label: 'Kudos', value: '38', color: c.geru),
              const SizedBox(width: 28),
              StatTile(
                label: 'Moving time',
                value: time,
                unit: 'h',
                center: true,
              ),
            ],
          ),
        ),
        _Section(
          'StatStrip · four, bare',
          StatStrip(
            tiles: <StatTile>[
              StatTile(label: 'Distance', value: km, unit: 'km'),
              StatTile(label: 'Ascent', value: up, unit: 'm'),
              StatTile(label: 'Time', value: time, unit: 'h'),
              StatTile(label: 'Highest', value: top, unit: 'm'),
            ],
          ),
        ),
        _Section(
          'StatStrip · three, in a card',
          PgCard(
            child: StatStrip(
              tiles: <StatTile>[
                StatTile(label: 'Distance', value: km, unit: 'km'),
                StatTile(label: 'Ascent', value: up, unit: 'm'),
                StatTile(label: 'Time', value: time, unit: 'h'),
              ],
            ),
          ),
        ),
        _Section(
          'StatStrip · two, large, centred',
          StatStrip(
            size: StatSize.large,
            center: true,
            tiles: <StatTile>[
              StatTile(label: 'This year', value: '1,248', unit: 'km'),
              StatTile(label: 'Outings', value: '64'),
            ],
          ),
        ),
        _Section(
          'InlineStat',
          _Row(spacing: 16, <Widget>[
            InlineStat(
              icon: Icons.straighten_rounded,
              text: Fmt.distance(12.43, _metric),
            ),
            InlineStat(
              icon: Icons.trending_up_rounded,
              text: Fmt.elevation(890, _metric),
            ),
            InlineStat(icon: Icons.schedule_rounded, text: Fmt.duration(272)),
            InlineStat(icon: Icons.star_rounded, text: '4.6', color: c.ink),
          ]),
        ),
        _Section(
          'AnimatedCount, after counting up',
          AnimatedCount(
            value: 1248,
            from: 0,
            format: Fmt.count,
            style: PgType.display(context, size: 48),
          ),
        ),
      ]);
    },
  );
}

Widget _avatarsSheet(PgColors c) {
  return _Sheet('Avatars', <Widget>[
    _Section(
      'PersonAvatar · every 15 degrees of hue',
      _Row(spacing: 10, <Widget>[
        for (var i = 0; i < 24; i++)
          PersonAvatar(
            Person(
              id: 'h$i',
              name: _people[i % _people.length].name,
              home: '',
              hue: i * 15,
            ),
            size: 44,
          ),
      ]),
    ),
    _Section(
      'Sizes 24 · 32 · 40 · 56 · 72',
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (final s in <double>[24, 32, 40, 56, 72]) ...<Widget>[
            PersonAvatar(_people[1], size: s),
            const SizedBox(width: 14),
          ],
        ],
      ),
    ),
    _Section(
      'Ring for you and for a selection',
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          PersonAvatar(_people[0], size: 72, ring: true),
          const SizedBox(width: 14),
          PersonAvatar(_people[0], size: 40, ring: true),
          const SizedBox(width: 14),
          PersonAvatar(_people[4], size: 40, ring: true, ringColor: c.pine),
          const SizedBox(width: 14),
          PersonAvatar(_people[4], size: 40),
        ],
      ),
    ),
    _Section(
      'AvatarStack · three · five shown as three · sample of 42',
      _Row(spacing: 24, <Widget>[
        AvatarStack(_people.take(3).toList()),
        AvatarStack(_people.skip(3).take(5).toList()),
        AvatarStack(_people.skip(6).take(3).toList(), total: 42, size: 36),
      ]),
    ),
    _Section(
      'AvatarStack on a card',
      PgCard(
        child: Row(
          children: <Widget>[
            AvatarStack(_people.skip(2).take(4).toList(), size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Meera, Kabir and 2 others gave kudos',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: c.inkSoft),
              ),
            ),
          ],
        ),
      ),
    ),
  ]);
}

Widget _layoutSheet(PgColors c) {
  return Builder(
    builder: (BuildContext context) {
      final tt = context.tt;
      return _Sheet('Layout', <Widget>[
        _Section(
          'PgCard',
          PgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const SportBadge(Sport.hike),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Kalsubai summit trail',
                            style: tt.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Bari village, Bhandardara',
                            style: tt.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    const DifficultyBadge(Difficulty.hard),
                    const SizedBox(width: 8),
                    const TagPill('Out and back'),
                    const Spacer(),
                    InlineStat(
                      icon: Icons.trending_up_rounded,
                      text: Fmt.elevation(890, _metric),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _Section(
          'PgCard · tappable, tinted',
          PgCard(
            onTap: _noop,
            color: c.pineSoft,
            borderColor: Colors.transparent,
            child: Row(
              children: <Widget>[
                Icon(Icons.offline_pin_rounded, color: c.onPineSoft),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sahyadri map saved for offline use',
                    style: tt.titleSmall?.copyWith(color: c.onPineSoft),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.onPineSoft),
              ],
            ),
          ),
        ),
        const _Section(
          'SectionHeader · with action · with subtitle',
          Column(
            children: <Widget>[
              SectionHeader(
                'Popular near Pune',
                actionLabel: 'See all',
                onAction: _noop,
                padding: EdgeInsets.zero,
              ),
              SizedBox(height: 12),
              SectionHeader(
                'Your planned routes',
                subtitle: 'Kept on this phone until you delete them',
                actionLabel: 'Edit',
                onAction: _noop,
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
        const _Section(
          'EmptyState, in a card',
          PgCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'No saved routes yet',
              message:
                  'Tap the bookmark on any route to keep it here for later.',
              actionLabel: 'Explore routes',
              onAction: _noop,
            ),
          ),
        ),
      ]);
    },
  );
}

Widget _controlsSheet(PgColors c) {
  return _Sheet('Controls', <Widget>[
    _Section(
      'PgSegmented · two, three with icons, four, disabled',
      Column(
        children: <Widget>[
          PgSegmented<int>(
            segments: const <PgSegment<int>>[
              PgSegment<int>(0, 'Map'),
              PgSegment<int>(1, 'List'),
            ],
            value: 0,
            onChanged: (_) {},
          ),
          const SizedBox(height: 10),
          PgSegmented<Sport>(
            segments: <PgSegment<Sport>>[
              for (final s in <Sport>[Sport.hike, Sport.run, Sport.ride])
                PgSegment<Sport>(s, s.label, icon: s.icon),
            ],
            value: Sport.run,
            onChanged: (_) {},
          ),
          const SizedBox(height: 10),
          PgSegmented<String>(
            segments: const <PgSegment<String>>[
              PgSegment<String>('w', 'Week'),
              PgSegment<String>('m', 'Month'),
              PgSegment<String>('y', 'Year'),
              PgSegment<String>('a', 'All time'),
            ],
            value: 'y',
            onChanged: (_) {},
          ),
          const SizedBox(height: 10),
          const PgSegmented<String>(
            segments: <PgSegment<String>>[
              PgSegment<String>('km', 'Kilometres'),
              PgSegment<String>('mi', 'Miles'),
            ],
            value: 'km',
            onChanged: null,
          ),
        ],
      ),
    ),
    const _Section(
      'RatingStars · value and count · half step · unrated',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          RatingStars(4.5, count: 1248, showValue: true),
          SizedBox(height: 8),
          RatingStars(3.5, size: 22, showValue: true),
          SizedBox(height: 8),
          RatingStars(0, count: 0),
        ],
      ),
    ),
    const _Section(
      'BestMonthsRow · across the new year, with this month · monsoon',
      Column(
        children: <Widget>[
          BestMonthsRow(<int>[10, 11, 12, 1, 2], current: 12),
          SizedBox(height: 10),
          BestMonthsRow(<int>[6, 7, 8, 9]),
        ],
      ),
    ),
    _Section(
      'ProgressRing',
      Builder(
        builder: (BuildContext context) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              ProgressRing(
                progress: 0.62,
                size: 112,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('62', style: PgType.stat(context, size: 26)),
                    Text('of 100 km', style: context.tt.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              ProgressRing(
                progress: 1,
                size: 72,
                strokeWidth: 7,
                color: c.pine,
                child: Icon(Icons.check_rounded, color: c.pine),
              ),
              const SizedBox(width: 20),
              const ProgressRing(progress: 0.18, size: 52, strokeWidth: 5),
            ],
          );
        },
      ),
    ),
  ]);
}

Widget _chartsSheet(PgColors c) {
  return _Sheet('Charts', <Widget>[
    _Section(
      'MonthBars · highlight with a value',
      MonthBars(
        values: _monthKm,
        highlight: 10,
        valueLabel: Fmt.distance(86, _metric),
      ),
    ),
    _Section(
      'MonthBars · pine, no highlight, short',
      MonthBars(values: _monthKm, color: c.pine, height: 72),
    ),
    const _Section(
      'ShareBar · surfaces',
      ShareBar.surfaces(<Surface, double>{
        Surface.trail: 0.46,
        Surface.rocky: 0.22,
        Surface.steps: 0.12,
        Surface.forestRoad: 0.14,
        Surface.grass: 0.06,
      }),
    ),
    const _Section(
      'ShareBar · way types',
      ShareBar.wayTypes(<WayType, double>{
        WayType.mountainPath: 0.58,
        WayType.footpath: 0.3,
        WayType.road: 0.08,
        WayType.stairs: 0.04,
      }),
    ),
    const _Section(
      'ShareBar · sports, no legend',
      ShareBar.sports(<Sport, double>{
        Sport.hike: 0.52,
        Sport.ride: 0.3,
        Sport.run: 0.12,
        Sport.mtb: 0.06,
      }, showLegend: false),
    ),
    const _Section(
      'PageDots',
      Row(
        children: <Widget>[
          PageDots(count: 5, index: 1),
          SizedBox(width: 24),
          PageDots(count: 3, index: 2),
        ],
      ),
    ),
  ]);
}

/// A dense page built from many components, for the small-phone check.
Widget _smallPage(PgColors c) {
  final km = Fmt.distanceNumber(18.62, _metric);
  final up = Fmt.elevationNumber(1240, _metric);
  final time = Fmt.durationCompact(395);
  final top = Fmt.elevationNumber(1646, _metric);
  return Builder(
    builder: (BuildContext context) {
      final tt = context.tt;
      return ListView(
        padding: const EdgeInsets.only(top: 16, bottom: 32),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.screen),
            child: Row(
              children: <Widget>[
                const Wordmark(size: 22),
                const Spacer(),
                const CircleIconButton(
                  icon: Icons.search_rounded,
                  tooltip: 'Search',
                  onPressed: _noop,
                ),
                CircleIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: 'Notifications',
                  badgeCount: 4,
                  onPressed: _noop,
                ),
                const SizedBox(width: 4),
                PersonAvatar(_people[0], size: 36, ring: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Sp.screen),
            child: Row(
              children: <Widget>[
                for (final sport in Sport.values) ...<Widget>[
                  SportChip(sport, selected: sport == Sport.hike, onTap: _noop),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(
            'Popular near Pune this winter',
            actionLabel: 'See all',
            onAction: _noop,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.screen),
            child: PgCard(
              onTap: _noop,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const SportBadge(Sport.hike),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Harishchandragad by the Nalichi Vaat gully',
                          style: tt.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      DifficultyBadge(Difficulty.moderate),
                      TagPill('Loop'),
                      TagPill(
                        'Best in winter',
                        icon: Icons.wb_sunny_rounded,
                        tone: TagTone.marigold,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StatStrip(
                    tiles: <StatTile>[
                      StatTile(label: 'Distance', value: km, unit: 'km'),
                      StatTile(label: 'Ascent', value: up, unit: 'm'),
                      StatTile(label: 'Time', value: time, unit: 'h'),
                      StatTile(label: 'Highest', value: top, unit: 'm'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      AvatarStack(_people.skip(1).take(3).toList(), total: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: RatingStars(4.5, count: 1248, showValue: true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.screen),
            child: PgSegmented<String>(
              segments: const <PgSegment<String>>[
                PgSegment<String>('w', 'Week'),
                PgSegment<String>('m', 'Month'),
                PgSegment<String>('y', 'Year'),
                PgSegment<String>('a', 'All time'),
              ],
              value: 'm',
              onChanged: (_) {},
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.screen),
            child: MonthBars(
              values: _monthKm,
              highlight: 11,
              valueLabel: Fmt.distance(44, _metric),
            ),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Sp.screen),
            child: ShareBar.surfaces(<Surface, double>{
              Surface.trail: 0.46,
              Surface.rocky: 0.22,
              Surface.steps: 0.12,
              Surface.forestRoad: 0.14,
              Surface.grass: 0.06,
            }),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Sp.screen),
            child: BestMonthsRow(<int>[10, 11, 12, 1, 2], current: 12),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Sp.screen),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InlineStat(
                    icon: Icons.straighten_rounded,
                    text: '18.6 km by the longer variant',
                  ),
                ),
                SizedBox(width: 12),
                InlineStat(icon: Icons.schedule_rounded, text: '6 h 35 min'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const SizedBox(
            height: 320,
            child: EmptyState(
              icon: Icons.route_rounded,
              title: 'Nothing planned for this weekend',
              message: 'Plan a route and it will wait for you here.',
              actionLabel: 'Plan a route',
              onAction: _noop,
            ),
          ),
        ],
      );
    },
  );
}

/// Components in a grid of interaction states: rest, hover, pressed and
/// disabled. Keyboard focus is shown in a separate sweep.
class _StatesGrid extends StatelessWidget {
  const _StatesGrid();

  static const List<String> columns = <String>[
    'Rest',
    'Hover',
    'Pressed',
    'Disabled',
  ];

  static Widget cell(String row, int column) {
    final VoidCallback? tap = column == 3 ? null : _noop;
    switch (row) {
      case 'surface':
        return CircleIconButton(
          icon: Icons.bookmark_border_rounded,
          tooltip: 'Save',
          onPressed: tap,
        );
      case 'tonal':
        return CircleIconButton(
          icon: Icons.more_horiz_rounded,
          tooltip: 'More',
          variant: CircleIconVariant.tonal,
          onPressed: tap,
        );
      case 'chip':
        return PgChip(label: 'Loop', onTap: tap);
      case 'chip on':
        return PgChip(label: 'Loop', selected: true, onTap: tap);
      case 'fab':
        return PgFab(
          icon: Icons.fiber_manual_record_rounded,
          tooltip: 'Record',
          size: 56,
          onPressed: tap,
        );
      case 'card':
        return SizedBox(
          width: 72,
          child: PgCard(
            onTap: tap,
            padding: const EdgeInsets.all(12),
            child: const SizedBox(height: 24),
          ),
        );
      case 'filled':
        return FilledButton(onPressed: tap, child: const Text('Go'));
    }
    throw ArgumentError(row);
  }

  static const List<String> rows = <String>[
    'surface',
    'tonal',
    'chip',
    'chip on',
    'fab',
    'card',
    'filled',
  ];

  static Key keyOf(String row, int column) => ValueKey<String>('$row/$column');

  @override
  Widget build(BuildContext context) {
    return _Sheet('States', <Widget>[
      Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: const <int, TableColumnWidth>{0: FixedColumnWidth(64)},
        children: <TableRow>[
          TableRow(
            children: <Widget>[
              const SizedBox(),
              for (final name in columns)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Center(child: _Caption(name)),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: <Widget>[
                _Caption(row),
                for (var i = 0; i < columns.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Center(
                      child: KeyedSubtree(
                        key: keyOf(row, i),
                        child: cell(row, i),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Icon artwork. The tile itself is BrandMark; these are the two shapes the
// platforms ask for besides it.
// ---------------------------------------------------------------------------

/// The mark as a launcher or web icon that is not the plain tile: a disc
/// (Android's legacy round icon) or a full-bleed square (the web's maskable
/// icon, which the browser crops to its own shape).
class _IconArt extends CustomPainter {
  const _IconArt.round() : _round = true, _glyph = 0.9;

  /// The glyph takes the same share of the square as on the Android
  /// adaptive icon (72 of 108 dp), well inside the maskable safe circle.
  const _IconArt.fullBleed() : _round = false, _glyph = 72 / 108;

  final bool _round;

  /// Side of the 100-unit grid as a share of the icon.
  final double _glyph;

  @override
  void paint(Canvas canvas, Size size) {
    final c = PgColors.light;
    final fill = Paint()..isAntiAlias = true;
    final rect = Offset.zero & size;
    if (_round) {
      canvas.drawOval(rect, fill..color = c.geru);
    } else {
      canvas.drawRect(rect, fill..color = c.geru);
    }
    final scale = size.shortestSide * _glyph / BrandGlyph.grid;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale)
      ..translate(-BrandGlyph.grid / 2, -BrandGlyph.grid / 2)
      ..drawPath(BrandGlyph.trail(), fill..color = c.bg)
      ..drawCircle(
        BrandGlyph.dotCenter,
        BrandGlyph.dotRadius,
        fill..color = c.marigold,
      );
  }

  @override
  bool shouldRepaint(_IconArt oldDelegate) =>
      oldDelegate._round != _round || oldDelegate._glyph != _glyph;
}

// ---------------------------------------------------------------------------
// Tests.
// ---------------------------------------------------------------------------

void main() {
  testShot('logo: four sketches at 512, 96, 48 and 24 px', (tester) async {
    // The PNG is written at 2x, so these logical sizes come out as 512, 96,
    // 48 and 24 real pixels.
    const sizes = <double>[256, 48, 24, 12];
    final sketches = <(String, CustomPainter)>[
      ('A  Ribbon', const _RibbonSketch()),
      ('B  Sweep', const _SweepSketch()),
      ('C  Mirrored turns', const _MirroredSketch()),
      ('D  Switchbacks (chosen)', const BrandMarkPainter()),
    ];

    Widget band(PgColors c) {
      return ColoredBox(
        color: c.bg,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (name, painter) in sketches)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      name.toUpperCase(),
                      style: TextStyle(
                        fontFamily: PgFonts.ui,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.9,
                        color: c.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 10),
                    CustomPaint(
                      size: Size.square(sizes.first),
                      painter: painter,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        for (final s in sizes.skip(1)) ...<Widget>[
                          CustomPaint(size: Size.square(s), painter: painter),
                          const SizedBox(width: 16),
                        ],
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    await pumpBare(
      tester,
      Column(
        children: <Widget>[
          Expanded(child: band(PgColors.light)),
          Expanded(child: band(PgColors.dark)),
        ],
      ),
    );
    await shot(tester, 'ds_logo_sketches');
  }, size: const Size(1180, 800));

  testShot('icon artwork for Android and the web', (tester) async {
    // Each file is rendered at its final pixel size (logical size times the
    // 2x of the harness) on a transparent page, then copied into
    // android/app/src/main/res and web/ by hand.
    Future<void> render(String name, int pixels, Widget art) async {
      tester.view.physicalSize = Size.square(pixels.toDouble());
      await pumpBare(
        tester,
        Center(child: art),
        background: const Color(0x00000000),
      );
      await shot(tester, 'icon_$name');
    }

    Widget tile(double side) => BrandMark(size: side, semanticLabel: null);
    Widget art(double side, CustomPainter painter) =>
        CustomPaint(size: Size.square(side), painter: painter);

    const densities = <String, double>{
      'mdpi': 1,
      'hdpi': 1.5,
      'xhdpi': 2,
      'xxhdpi': 3,
      'xxxhdpi': 4,
    };
    for (final MapEntry(key: density, value: factor) in densities.entries) {
      // Legacy launcher icons: 48 dp with a 2 dp margin, as launchers that
      // predate adaptive icons show them unmasked.
      final launcher = (48 * factor).round();
      final side = launcher / kShotPixelRatio * 44 / 48;
      await render('launcher_$density', launcher, tile(side));
      await render(
        'launcher_round_$density',
        launcher,
        art(side, const _IconArt.round()),
      );
      // The tile on the launch screen, 144 dp across.
      final logo = (144 * factor).round();
      await render('launch_logo_$density', logo, tile(logo / kShotPixelRatio));
    }
    await render('web_favicon', 32, tile(32 / kShotPixelRatio));
    for (final pixels in <int>[192, 512]) {
      await render('web_$pixels', pixels, tile(pixels / kShotPixelRatio));
      await render(
        'web_maskable_$pixels',
        pixels,
        art(pixels / kShotPixelRatio, const _IconArt.fullBleed()),
      );
    }
  }, size: const Size(96, 96));

  for (final dark in <bool>[false, true]) {
    final c = dark ? PgColors.dark : PgColors.light;
    ThemeData theme() => dark ? PgTheme.dark() : PgTheme.light();
    final suffix = dark ? 'dark' : 'light';

    Future<void> sheet(
      WidgetTester tester,
      String name,
      Widget child, {
      int settleMs = 1200,
    }) async {
      await pumpBare(
        tester,
        Align(alignment: Alignment.topLeft, child: child),
        theme: theme(),
        background: c.bg,
      );
      await settle(tester, settleMs);
      await shot(tester, 'ds_${name}_$suffix');
    }

    testShot('brand: mark, glyph and wordmark ($suffix)', (tester) async {
      await pumpBare(
        tester,
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const _Caption('BrandMark'),
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  BrandMark(size: 120),
                  SizedBox(width: 20),
                  BrandMark(size: 72),
                  SizedBox(width: 20),
                  BrandMark(size: 48),
                  SizedBox(width: 20),
                  BrandMark(),
                  SizedBox(width: 20),
                  BrandMark(size: 28),
                  SizedBox(width: 20),
                  BrandMark(size: 20),
                ],
              ),
              const SizedBox(height: 28),
              const _Caption('BrandMark.glyph'),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const BrandMark.glyph(size: 96),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 56, color: c.geru),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 32, color: c.pine),
                  const SizedBox(width: 20),
                  const BrandMark.glyph(),
                  const SizedBox(width: 8),
                  const Icon(Icons.hiking_rounded),
                  const SizedBox(width: 20),
                  BrandMark.glyph(size: 18, color: c.inkSoft),
                ],
              ),
              const SizedBox(height: 28),
              const _Caption('Wordmark'),
              const SizedBox(height: 12),
              const Wordmark(),
              const SizedBox(height: 20),
              const Wordmark(size: 32, showDeva: true),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Wordmark(size: 34, stacked: true, showDeva: true),
                  const SizedBox(width: 40),
                  const Wordmark(size: 26, stacked: true),
                  const SizedBox(width: 40),
                  Wordmark(size: 30, showMark: false, color: c.geru),
                ],
              ),
            ],
          ),
        ),
        theme: theme(),
        background: c.bg,
      );
      await shot(tester, 'ds_brand_$suffix');
    }, size: const Size(560, 720));

    testShot('buttons ($suffix)', (tester) async {
      await sheet(tester, 'buttons', _buttonsSheet(c));
    }, size: const Size(440, 900));

    testShot('chips ($suffix)', (tester) async {
      await sheet(tester, 'chips', _chipsSheet(c));
    }, size: const Size(440, 920));

    testShot('stats ($suffix)', (tester) async {
      await sheet(tester, 'stats', _statsSheet(c));
    }, size: const Size(440, 900));

    testShot('avatars ($suffix)', (tester) async {
      await sheet(tester, 'avatars', _avatarsSheet(c));
    }, size: const Size(440, 780));

    testShot('layout ($suffix)', (tester) async {
      await sheet(tester, 'layout', _layoutSheet(c));
    }, size: const Size(440, 900));

    testShot('controls ($suffix)', (tester) async {
      await sheet(tester, 'controls', _controlsSheet(c));
    }, size: const Size(440, 800));

    testShot('charts ($suffix)', (tester) async {
      await sheet(tester, 'charts', _chartsSheet(c));
    }, size: const Size(440, 760));

    testShot('states ($suffix)', (tester) async {
      await pumpBare(
        tester,
        const Align(alignment: Alignment.topLeft, child: _StatesGrid()),
        theme: theme(),
        background: c.bg,
      );
      await settle(tester);

      // Hover: one mouse per cell, each its own device so they can coexist.
      final mice = <TestGesture>[];
      var device = 100;
      for (final row in _StatesGrid.rows) {
        final mouse = TestGesture(
          dispatcher: tester.sendEventToBinding,
          kind: PointerDeviceKind.mouse,
          device: device,
          pointer: device,
        );
        device++;
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(
          tester.getCenter(find.byKey(_StatesGrid.keyOf(row, 1))),
        );
        mice.add(mouse);
      }
      // Pressed: a finger held down on each cell.
      final fingers = <TestGesture>[];
      for (final row in _StatesGrid.rows) {
        fingers.add(
          await tester.startGesture(
            tester.getCenter(find.byKey(_StatesGrid.keyOf(row, 2))),
          ),
        );
      }
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 400));
      await shot(tester, 'ds_states_$suffix');

      for (final finger in fingers) {
        await finger.cancel();
      }
      for (final mouse in mice) {
        await mouse.removePointer();
      }
      await settle(tester);

      // Keyboard focus, one component at a time down the Rest column.
      for (var i = 0; i < _StatesGrid.rows.length; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await settle(tester, 300);
        await shot(tester, 'ds_focus_${suffix}_$i');
        // Skip the other columns of the row.
        for (var skip = 0; skip < 2; skip++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        }
        await settle(tester, 100);
      }
    }, size: const Size(500, 640));

    testShot('sheet and toast ($suffix)', (tester) async {
      final page = GlobalKey();
      await pumpBare(
        tester,
        Scaffold(
          key: page,
          backgroundColor: c.bg,
          body: ListView(
            padding: const EdgeInsets.only(top: 24),
            children: <Widget>[
              const SectionHeader(
                'Popular near Pune',
                actionLabel: 'See all',
                onAction: _noop,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: PgCard(
                    child: SizedBox(
                      height: 96,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SportBadge(Sport.values[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        theme: theme(),
        background: c.bg,
      );
      final context = page.currentContext!;
      final closed = showPgSheet<void>(
        context,
        title: 'Filter routes',
        builder: (BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _Caption('Sport'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final sport in Sport.values)
                  SportChip(sport, selected: sport == Sport.hike, onTap: _noop),
              ],
            ),
            const SizedBox(height: 16),
            const _Caption('Difficulty'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final d in Difficulty.values)
                  PgChip(
                    label: d.label,
                    selected: d == Difficulty.moderate,
                    onTap: _noop,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const _Caption('Length'),
            const SizedBox(height: 6),
            PgSegmented<int>(
              segments: const <PgSegment<int>>[
                PgSegment<int>(0, 'Any'),
                PgSegment<int>(1, 'Short'),
                PgSegment<int>(2, 'Day'),
                PgSegment<int>(3, 'Long'),
              ],
              value: 2,
              onChanged: (_) {},
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _noop,
                child: const Text('Show 24 routes'),
              ),
            ),
          ],
        ),
      );
      await settle(tester);
      await shot(tester, 'ds_sheet_$suffix');

      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      await closed;
      expect(find.text('Filter routes'), findsNothing);

      showPgToast(
        context,
        'Saved to your routes',
        icon: Icons.bookmark_rounded,
        actionLabel: 'Undo',
        onAction: _noop,
      );
      await settle(tester);
      await shot(tester, 'ds_toast_$suffix');
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
    }, size: kPhone);

    testShot(
      'small phone at text scale 1.3 ($suffix)',
      (tester) async {
        await pumpBare(tester, _smallPage(c), theme: theme(), background: c.bg);
        await settle(tester, 1200);
        await shot(tester, 'ds_small_${suffix}_1');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
        await settle(tester, 1200);
        await shot(tester, 'ds_small_${suffix}_2');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await settle(tester, 1200);
        await shot(tester, 'ds_small_${suffix}_3');
      },
      size: kSmallPhone,
      textScale: 1.3,
    );
  }
}
