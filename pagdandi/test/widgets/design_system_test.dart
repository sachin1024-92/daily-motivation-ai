import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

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

import '../support/shots.dart' show kSmallPhone, loadAppFonts;

// Behaviour of the design system components: what they report, what they
// announce, and that they keep their shape on a small phone with large text.
// The pictures are in test/shots/design_system_shots_test.dart.

void _noop() {}

Person _person(String name, {int hue = 20}) =>
    Person(id: name.toLowerCase(), name: name, home: 'Pune', hue: hue);

/// Pumps [child] in a themed app, inside a Scaffold and a scroll view so
/// tall content never overflows the test window.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  bool reduceMotion = false,
  bool screenReader = false,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: dark ? PgTheme.dark() : PgTheme.light(),
      builder: (BuildContext context, Widget? app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          accessibleNavigation: screenReader,
          textScaler: TextScaler.linear(textScale),
        ),
        child: app!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Sp.screen),
          child: child,
        ),
      ),
    ),
  );
}

/// The text of the only [Text] inside [of].
String _textIn(WidgetTester tester, Finder of) => tester
    .widget<Text>(find.descendant(of: of, matching: find.byType(Text)))
    .data!;

/// The label set on the outermost [Semantics] inside [of].
String? _labelIn(WidgetTester tester, Finder of) => tester
    .widget<Semantics>(
      find.descendant(of: of, matching: find.byType(Semantics)).first,
    )
    .properties
    .label;

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
        .toUpperCase();

void main() {
  // Real fonts, so sizes and overflow are what people see.
  setUpAll(loadAppFonts);

  group('PgChip', () {
    testWidgets('toggles and reports every tap', (WidgetTester tester) async {
      var taps = 0;
      var selected = false;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) => PgChip(
            label: 'Loops',
            selected: selected,
            onTap: () => setState(() {
              taps++;
              selected = !selected;
            }),
          ),
        ),
      );
      final chip = find.byType(PgChip);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(
        tester.getSemantics(chip),
        isSemantics(
          label: 'Loops',
          isButton: true,
          isEnabled: true,
          isSelected: false,
        ),
      );

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(selected, isTrue);
      // Selection is shown by a check mark, not only by colour.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.getSemantics(chip), isSemantics(isSelected: true));

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(taps, 2);
      expect(selected, isFalse);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    });

    testWidgets('takes taps across a 48-pixel-high target', (
      WidgetTester tester,
    ) async {
      var taps = 0;
      await _pump(tester, PgChip(label: 'Loops', onTap: () => taps++));
      final rect = tester.getRect(find.byType(PgChip));
      expect(rect.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      // Above the visible 40-pixel pill, still inside the target.
      await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
      expect(taps, 1);
    });

    testWidgets('without onTap it is disabled but keeps its state', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const PgChip(label: 'Offline', selected: true, onTap: null),
      );
      await tester.tap(find.byType(PgChip), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(PgChip)),
        isSemantics(isEnabled: false, isSelected: true),
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('SportChip shows its sport and reports taps', (
      WidgetTester tester,
    ) async {
      Sport? tapped;
      await _pump(
        tester,
        Wrap(
          children: <Widget>[
            for (final sport in Sport.values)
              SportChip(sport, onTap: () => tapped = sport),
          ],
        ),
      );
      await tester.tap(find.text(Sport.ride.label));
      expect(tapped, Sport.ride);
      for (final sport in Sport.values) {
        expect(find.byIcon(sport.icon), findsOneWidget);
      }
    });
  });

  group('SportBadge', () {
    testWidgets('says its sport, a given label, or nothing', (
      WidgetTester tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        const Wrap(
          children: <Widget>[
            SportBadge(Sport.hike),
            SportBadge(Sport.ride, semanticLabel: 'Ride, 42 km'),
            SportBadge(Sport.run, excludeFromSemantics: true),
          ],
        ),
      );
      expect(find.bySemanticsLabel(Sport.hike.label), findsOneWidget);
      expect(find.bySemanticsLabel('Ride, 42 km'), findsOneWidget);
      expect(find.bySemanticsLabel(Sport.ride.label), findsNothing);
      expect(find.bySemanticsLabel(Sport.run.label), findsNothing);
      handle.dispose();
    });
  });

  group('PgSegmented', () {
    const segments = <PgSegment<String>>[
      PgSegment<String>('week', 'Week'),
      PgSegment<String>('month', 'Month'),
      PgSegment<String>('year', 'Year'),
    ];

    testWidgets('changes value when another segment is tapped', (
      WidgetTester tester,
    ) async {
      var value = 'week';
      final changes = <String>[];
      await _pump(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) =>
              PgSegmented<String>(
                segments: segments,
                value: value,
                onChanged: (String next) => setState(() {
                  changes.add(next);
                  value = next;
                }),
              ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Week')),
        isSemantics(
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      await tester.tap(find.text('Year'));
      await tester.pumpAndSettle();
      expect(changes, <String>['year']);
      expect(value, 'year');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Year')),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Week')),
        isSemantics(isSelected: false),
      );

      // The chosen segment does not report again.
      await tester.tap(find.text('Year'));
      await tester.pumpAndSettle();
      expect(changes, <String>['year']);
    });

    testWidgets('without onChanged it ignores taps', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const PgSegmented<String>(
          segments: segments,
          value: 'week',
          onChanged: null,
        ),
      );
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Month')),
        isSemantics(isEnabled: false, isSelected: false),
      );
    });
  });

  group('AnimatedCount', () {
    testWidgets('counts up and ends exactly on its target', (
      WidgetTester tester,
    ) async {
      Widget count(num value) =>
          AnimatedCount(value: value, from: 0, format: Fmt.count);
      final finder = find.byType(AnimatedCount);

      await _pump(tester, count(1248));
      expect(_textIn(tester, finder), '0');
      await tester.pump(const Duration(milliseconds: 300));
      expect(_textIn(tester, finder), isNot(anyOf('0', '1,248')));
      await tester.pumpAndSettle();
      expect(_textIn(tester, finder), '1,248');

      // A new value counts on from where it is.
      await _pump(tester, count(2026));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_textIn(tester, finder), isNot(anyOf('1,248', '2,026')));
      await tester.pumpAndSettle();
      expect(_textIn(tester, finder), '2,026');
    });

    testWidgets('shows the target at once with animations off', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const AnimatedCount(value: 1248, from: 0, format: Fmt.count),
        reduceMotion: true,
      );
      expect(_textIn(tester, find.byType(AnimatedCount)), '1,248');
    });

    testWidgets('figures never get negative tracking', (
      WidgetTester tester,
    ) async {
      late TextStyle display;
      await _pump(
        tester,
        Builder(
          builder: (BuildContext context) {
            display = PgType.display(context, size: 48);
            return AnimatedCount(
              value: 1248,
              format: Fmt.count,
              style: display,
            );
          },
        ),
      );
      expect(display.letterSpacing, lessThan(0));
      final style = tester
          .widget<Text>(
            find.descendant(
              of: find.byType(AnimatedCount),
              matching: find.byType(Text),
            ),
          )
          .style!;
      expect(style.letterSpacing, greaterThan(0));
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    testWidgets('screen readers hear only the target', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const AnimatedCount(value: 1248, from: 0, format: Fmt.count),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.bySemanticsLabel('1,248'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('Buttons', () {
    testWidgets('expose their tooltips and report presses', (
      WidgetTester tester,
    ) async {
      final pressed = <String>[];
      await _pump(
        tester,
        Wrap(
          children: <Widget>[
            CircleIconButton(
              icon: Icons.bookmark_border_rounded,
              tooltip: 'Save route',
              onPressed: () => pressed.add('save'),
            ),
            CircleIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              variant: CircleIconVariant.tonal,
              badgeCount: 3,
              onPressed: () => pressed.add('bell'),
            ),
            const CircleIconButton(
              icon: Icons.ios_share_rounded,
              tooltip: 'Share',
              variant: CircleIconVariant.overlay,
              onPressed: null,
            ),
            PgFab(
              icon: Icons.fiber_manual_record_rounded,
              tooltip: 'Start recording',
              onPressed: () => pressed.add('record'),
            ),
            PgFab(
              icon: Icons.flag_rounded,
              tooltip: 'Finish the ride',
              label: 'Finish',
              tone: PgFabTone.ink,
              onPressed: () => pressed.add('finish'),
            ),
          ],
        ),
      );
      for (final tip in <String>[
        'Save route',
        'Notifications',
        'Share',
        'Start recording',
        'Finish the ride',
      ]) {
        expect(find.byTooltip(tip), findsOneWidget, reason: tip);
      }

      await tester.tap(find.byTooltip('Save route'));
      await tester.tap(find.byTooltip('Notifications'));
      await tester.tap(find.byTooltip('Share'), warnIfMissed: false);
      await tester.tap(find.byTooltip('Start recording'));
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(pressed, <String>['save', 'bell', 'record', 'finish']);

      expect(
        tester.getSemantics(find.byTooltip('Notifications')),
        isSemantics(tooltip: 'Notifications', value: '3', isButton: true),
      );
      expect(
        tester.getSemantics(find.byTooltip('Share')),
        isSemantics(tooltip: 'Share', isEnabled: false),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Finish the ride')),
        isSemantics(isButton: true, isEnabled: true),
      );
    });

    testWidgets('show the tooltip on long press', (WidgetTester tester) async {
      await _pump(
        tester,
        const CircleIconButton(
          icon: Icons.layers_outlined,
          tooltip: 'Map layers',
          onPressed: _noop,
        ),
      );
      expect(find.text('Map layers'), findsNothing);
      await tester.longPress(find.byTooltip('Map layers'));
      await tester.pumpAndSettle();
      expect(find.text('Map layers'), findsOneWidget);
      // Let the tooltip time out so no timer is left behind.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Map layers'), findsNothing);
    });

    testWidgets('keep a 48 x 48 target around small discs', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const Wrap(
          children: <Widget>[
            CircleIconButton(
              key: Key('small'),
              icon: Icons.close_rounded,
              tooltip: 'Close',
              size: 32,
              onPressed: _noop,
            ),
            CircleIconButton(
              key: Key('busy'),
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              badgeCount: 120,
              onPressed: _noop,
            ),
          ],
        ),
      );
      final size = tester.getSize(find.byKey(const Key('small')));
      expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(find.text('99+'), findsOneWidget);
    });

    for (final direction in TextDirection.values) {
      testWidgets('a long count grows away from the icon (${direction.name})', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          Directionality(
            textDirection: direction,
            child: const Center(
              child: CircleIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                badgeCount: 128,
                onPressed: _noop,
              ),
            ),
          ),
        );
        final icon = tester.getRect(
          find.byIcon(Icons.notifications_none_rounded),
        );
        final badge = tester.getRect(find.text('99+'));
        // The count stays on the far side of the icon's middle, so the bell
        // is never hidden behind it.
        if (direction == TextDirection.ltr) {
          expect(badge.left, greaterThan(icon.center.dx));
        } else {
          expect(badge.right, lessThan(icon.center.dx));
        }
        expect(badge.bottom, lessThan(icon.center.dy));
      });
    }

    testWidgets('a button disabled mid-press springs back', (
      WidgetTester tester,
    ) async {
      // A card that stops taking taps drops its squeeze altogether, which
      // counts as resting.
      double scaleOf(Finder button) {
        final squeeze = find.descendant(
          of: button,
          matching: find.byType(ScaleTransition),
        );
        if (squeeze.evaluate().isEmpty) return 1;
        return tester.widget<ScaleTransition>(squeeze.first).scale.value;
      }

      Widget page({required bool enabled}) => Column(
        children: <Widget>[
          PgFab(
            icon: Icons.fiber_manual_record_rounded,
            tooltip: 'Record',
            onPressed: enabled ? _noop : null,
          ),
          PgCard(
            onTap: enabled ? _noop : null,
            child: const Text('Route card'),
          ),
          Pressable(
            onTap: enabled ? _noop : null,
            child: const Text('Pressable row'),
          ),
        ],
      );

      for (final target in <Finder>[
        find.byType(PgFab),
        find.byType(PgCard),
        find.byType(Pressable),
      ]) {
        await _pump(tester, page(enabled: true));
        final gesture = await tester.startGesture(tester.getCenter(target));
        // The first frame registers the press, the second shows the squeeze.
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 150));
        expect(scaleOf(target), lessThan(1), reason: '$target squeezes');

        await _pump(tester, page(enabled: false));
        await tester.pumpAndSettle();
        expect(scaleOf(target), 1, reason: '$target springs back');
        await gesture.up();
        await tester.pumpAndSettle();
      }
    });
  });

  group('Sheet and toast', () {
    Widget opener(void Function(BuildContext context) open) => MaterialApp(
      theme: PgTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => Center(
            child: TextButton(
              onPressed: () => open(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    testWidgets('the sheet shows, closes and hands back a value', (
      WidgetTester tester,
    ) async {
      Future<String?>? result;
      await tester.pumpWidget(
        opener(
          (BuildContext context) => result = showPgSheet<String>(
            context,
            title: 'Filter routes',
            builder: (BuildContext context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('Sport'),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop('apply'),
                  child: const Text('Show routes'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Filter routes'), findsOneWidget);
      expect(find.text('Sport'), findsOneWidget);

      // The close button.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Filter routes'), findsNothing);
      expect(await result, isNull);

      // A tap on the page behind.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Filter routes'), findsNothing);

      // Popped with a value.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show routes'));
      await tester.pumpAndSettle();
      expect(find.text('Filter routes'), findsNothing);
      expect(await result, 'apply');
    });

    testWidgets('a sheet that is not dismissible ignores the page behind', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        opener(
          (BuildContext context) => showPgSheet<void>(
            context,
            dismissible: false,
            builder: (BuildContext context) => const Text('Saving offline'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Saving offline'), findsOneWidget);
    });

    testWidgets('the toast shows, runs its action and goes away', (
      WidgetTester tester,
    ) async {
      var undone = 0;
      late BuildContext page;
      await tester.pumpWidget(opener((BuildContext context) => page = context));
      await tester.tap(find.text('Open'));

      showPgToast(
        page,
        'Saved to your routes',
        icon: Icons.bookmark_rounded,
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved to your routes'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Saved to your routes'), findsNothing);

      // A toast replaces the one before it.
      showPgToast(page, 'Route deleted');
      showPgToast(page, 'Route renamed');
      await tester.pumpAndSettle();
      expect(find.text('Route deleted'), findsNothing);
      expect(find.text('Route renamed'), findsOneWidget);

      // And goes away by itself.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Route renamed'), findsNothing);
    });

    testWidgets('with a screen reader a toast with an action waits', (
      WidgetTester tester,
    ) async {
      late BuildContext page;
      await _pump(
        tester,
        Builder(
          builder: (BuildContext context) {
            page = context;
            return const SizedBox(height: 100);
          },
        ),
        screenReader: true,
      );
      showPgToast(
        page,
        'Saved to your routes',
        actionLabel: 'Undo',
        onAction: _noop,
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('Saved to your routes'), findsOneWidget);
    });
  });

  group('Avatars', () {
    testWidgets('PersonAvatar shows up to two initials', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        Wrap(
          children: <Widget>[
            PersonAvatar(_person('Meera Kulkarni')),
            PersonAvatar(_person('Ishaan')),
            PersonAvatar(_person('Anjali Rao Deshmukh')),
            PersonAvatar(_person('nikhil  joshi')),
          ],
        ),
      );
      expect(find.text('MK'), findsOneWidget);
      expect(find.text('I'), findsOneWidget);
      expect(find.text('AD'), findsOneWidget);
      expect(find.text('NJ'), findsOneWidget);
      expect(find.bySemanticsLabel('Meera Kulkarni'), findsOneWidget);
    });

    testWidgets('AvatarStack shows monograms and counts the rest', (
      WidgetTester tester,
    ) async {
      final people = <Person>[
        _person('Meera Kulkarni'),
        _person('Kabir Shah'),
        _person('Asha Pillai'),
        _person('Rohan Das'),
        _person('Zoya Khan'),
      ];
      await _pump(
        tester,
        Column(
          children: <Widget>[
            AvatarStack(people, key: const Key('five')),
            AvatarStack(
              people.take(3).toList(),
              total: 42,
              key: const Key('42'),
            ),
          ],
        ),
      );
      final five = find.byKey(const Key('five'));
      Finder inFive(String text) =>
          find.descendant(of: five, matching: find.text(text));
      // The next avatar covers the right half of each one, so one letter.
      expect(inFive('M'), findsOneWidget);
      expect(inFive('MK'), findsNothing);
      expect(inFive('+2'), findsOneWidget);
      expect(
        _labelIn(tester, five),
        'Meera Kulkarni, Kabir Shah, Asha Pillai and 2 others',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('42')),
          matching: find.text('+39'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Stats', () {
    const four = <StatTile>[
      StatTile(label: 'Distance', value: '18.6', unit: 'km'),
      StatTile(label: 'Ascent', value: '1,240', unit: 'm'),
      StatTile(label: 'Time', value: '6:35', unit: 'h'),
      StatTile(label: 'Highest', value: '1,646', unit: 'm'),
    ];

    testWidgets('a wide strip keeps four tiles in one row', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const SizedBox(width: 600, child: StatStrip(tiles: four)),
      );
      final top = tester.getRect(find.text('DISTANCE')).top;
      for (final label in <String>['ASCENT', 'TIME', 'HIGHEST']) {
        expect(tester.getRect(find.text(label)).top, top, reason: label);
      }
      expect(
        _labelIn(tester, find.byType(StatStrip)),
        'Distance: 18.6 km, Ascent: 1,240 m, Time: 6:35 h, Highest: 1,646 m',
      );
    });

    testWidgets('a narrow strip with large text wraps into two rows', (
      WidgetTester tester,
    ) async {
      // The inside of a card on a 360-wide phone.
      await _pump(
        tester,
        const SizedBox(width: 288, child: StatStrip(tiles: four)),
        textScale: 1.3,
      );
      Rect at(String label) => tester.getRect(find.text(label));
      expect(at('ASCENT').top, at('DISTANCE').top);
      expect(at('HIGHEST').top, at('TIME').top);
      expect(at('TIME').top, greaterThan(at('DISTANCE').bottom));
      expect(at('TIME').left, at('DISTANCE').left);
      // Every tile stays inside the strip.
      final strip = tester.getRect(find.byType(StatStrip));
      for (final tile in four) {
        final rect = at(tile.label.toUpperCase());
        expect(strip.left <= rect.left && rect.right <= strip.right, isTrue);
      }
    });

    testWidgets('three tiles shrink together rather than overflow', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        SizedBox(width: 220, child: StatStrip(tiles: four.take(3).toList())),
        textScale: 1.3,
      );
      final strip = tester.getRect(find.byType(StatStrip));
      final top = tester.getRect(find.text('DISTANCE')).top;
      for (final label in <String>['DISTANCE', 'ASCENT', 'TIME']) {
        final rect = tester.getRect(find.text(label));
        expect(rect.top, top, reason: label);
        expect(rect.right, lessThanOrEqualTo(strip.right + 0.01));
      }
    });
  });

  group('Controls', () {
    test('BestMonthsRow describes a season in words', () {
      expect(
        BestMonthsRow.describe(const <int>[10, 11, 12, 1, 2]),
        'October to February',
      );
      expect(
        BestMonthsRow.describe(const <int>[3, 6, 7, 8]),
        'March, and June to August',
      );
      expect(
        BestMonthsRow.describe(List<int>.generate(12, (int i) => i + 1)),
        'All year',
      );
      expect(BestMonthsRow.describe(const <int>[]), 'No best months given');
    });

    testWidgets('MonthBars picks the tapped month and follows the arrows', (
      WidgetTester tester,
    ) async {
      var month = 4;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) => MonthBars(
            values: List<double>.generate(12, (int i) => (i * 7 % 12) + 1.0),
            highlight: month,
            valueLabel: '44.0 km',
            onChanged: (int next) => setState(() => month = next),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byType(MonthBars));
      await tester.tapAt(
        Offset(rect.left + rect.width * 9.5 / 12, rect.center.dy),
      );
      await tester.pumpAndSettle();
      expect(month, 9);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(month, 10);
      // A controlled widget: each press moves on from the value the parent
      // last gave it, so the parent gets a frame to rebuild in between.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(month, 8);
    });

    testWidgets('ShareBar percentages always add up to 100', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const ShareBar.surfaces(<Surface, double>{
          Surface.trail: 1,
          Surface.rocky: 1,
          Surface.steps: 1,
        }),
      );
      final total = tester
          .widgetList<Text>(find.textContaining('%'))
          .map((Text t) => int.parse(t.data!.replaceAll('%', '')))
          .fold<int>(0, (int a, int b) => a + b);
      expect(total, 100);
    });

    testWidgets('RatingStars and ProgressRing say what they show', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const Column(
          children: <Widget>[
            RatingStars(4.5, count: 1200, showValue: true),
            RatingStars(0),
            ProgressRing(progress: 0.62, semanticLabel: 'Monthly goal'),
          ],
        ),
      );
      expect(
        find.bySemanticsLabel('Rated 4.5 out of 5 by 1,200 people'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Not rated yet'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Monthly goal')),
        isSemantics(value: '62%'),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('RatingStars takes a missing or impossible rating calmly', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        const Column(
          children: <Widget>[
            // What an average over no ratings comes out as.
            RatingStars(double.nan, showValue: true),
            RatingStars(7, showValue: true),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Not rated yet'), findsOneWidget);
      expect(find.bySemanticsLabel('Rated 5.0 out of 5'), findsOneWidget);
      expect(find.text('5.0'), findsOneWidget);
    });
  });

  group('Layout', () {
    testWidgets('cards, headers, empty states and pressables report taps', (
      WidgetTester tester,
    ) async {
      final taps = <String>[];
      await _pump(
        tester,
        Column(
          children: <Widget>[
            SectionHeader(
              'Popular near Pune',
              actionLabel: 'See all',
              onAction: () => taps.add('header'),
            ),
            PgCard(
              onTap: () => taps.add('card'),
              child: const Text('Kalsubai summit trail'),
            ),
            Pressable(
              onTap: () => taps.add('pressable'),
              semanticLabel: 'Open the route',
              child: const SizedBox(height: 56, width: 200),
            ),
            SizedBox(
              height: 360,
              child: EmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'No saved routes yet',
                actionLabel: 'Explore routes',
                onAction: () => taps.add('empty'),
              ),
            ),
          ],
        ),
      );
      await tester.tap(find.text('See all'));
      await tester.tap(find.text('Kalsubai summit trail'));
      await tester.tap(find.bySemanticsLabel('Open the route'));
      await tester.tap(find.text('Explore routes'));
      await tester.pumpAndSettle();
      expect(taps, <String>['header', 'card', 'pressable', 'empty']);
    });

    testWidgets('EmptyState keeps its button in view in a short space', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = kSmallPhone * 2;
      addTearDown(tester.view.reset);

      Widget empty(double height) => SizedBox(
        key: ValueKey<double>(height),
        height: height,
        child: const EmptyState(
          icon: Icons.route_rounded,
          title: 'Nothing planned for this weekend',
          message: 'Plan a route and it will wait for you here.',
          actionLabel: 'Plan a route',
          onAction: _noop,
        ),
      );

      await _pump(
        tester,
        Column(children: <Widget>[empty(320), empty(560)]),
        textScale: 1.3,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final short = find.byKey(const ValueKey<double>(320));
      final tall = find.byKey(const ValueKey<double>(560));
      Finder inside(Finder box, Finder what) =>
          find.descendant(of: box, matching: what);

      // In the short box everything fits without scrolling.
      final button = tester.getRect(inside(short, find.byType(FilledButton)));
      expect(button.bottom, lessThanOrEqualTo(tester.getRect(short).bottom));
      final scroll = tester.state<ScrollableState>(
        inside(short, find.byType(Scrollable)),
      );
      expect(scroll.position.maxScrollExtent, 0);
      // It gets there with a smaller disc, not by dropping anything.
      final small = tester.getSize(inside(short, find.byType(Icon)));
      final large = tester.getSize(inside(tall, find.byType(Icon)));
      expect(small.width, lessThan(large.width));
    });

    testWidgets('sheet and toast skip their motion when animations are off', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        Builder(
          builder: (BuildContext context) => Column(
            children: <Widget>[
              TextButton(
                onPressed: () => showPgSheet<void>(
                  context,
                  title: 'Layers',
                  builder: (BuildContext context) => const Text('Terrain'),
                ),
                child: const Text('Open'),
              ),
              TextButton(
                onPressed: () => showPgToast(context, 'Saved'),
                child: const Text('Toast'),
              ),
            ],
          ),
        ),
        reduceMotion: true,
      );
      // Two frames after the tap (build, then lay out) each is already where
      // it comes to rest; with motion it would still be sliding in.
      Future<void> expectInPlace(String text) async {
        await tester.pump();
        await tester.pump();
        final early = tester.getRect(find.text(text));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.text(text)), early, reason: text);
      }

      await tester.tap(find.text('Open'));
      await expectInPlace('Terrain');
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Terrain'), findsNothing);

      await tester.tap(find.text('Toast'));
      await expectInPlace('Saved');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('FadeSlideIn enters once, or is simply there', (
      WidgetTester tester,
    ) async {
      double opacity() => tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(FadeSlideIn),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

      await _pump(tester, const FadeSlideIn(child: Text('Hello')));
      expect(opacity(), 0);
      await tester.pumpAndSettle();
      expect(opacity(), 1);

      await tester.pumpWidget(const SizedBox());
      await _pump(
        tester,
        const FadeSlideIn(child: Text('Hello')),
        reduceMotion: true,
      );
      expect(opacity(), 1);
    });
  });

  for (final dark in <bool>[false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('nothing overflows at 360 x 640 and text scale 1.3 ($theme)', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = kSmallPhone * 2;
      addTearDown(tester.view.reset);

      await _pump(tester, const _Everything(), dark: dark, textScale: 1.3);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(Scaffold)), kSmallPhone);

      await tester.tap(find.text('Open filters'));
      await tester.pumpAndSettle();
      expect(find.text(_Everything.sheetTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Show a toast'));
      await tester.pumpAndSettle();
      expect(find.text(_Everything.toast), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
    });
  }

  group('Launcher icon', () {
    const res = 'android/app/src/main/res';

    /// `android:name` to `android:pathData` for each path in [file].
    Map<String, String> paths(String file) {
      final xml = File(file).readAsStringSync();
      return <String, String>{
        for (final match in RegExp(r'<path\b([^>]*)>').allMatches(xml))
          RegExp(r'android:name="([^"]*)"')
              .firstMatch(match[1]!)![1]!: RegExp(r'android:pathData="([^"]*)"')
              .firstMatch(match[1]!)![1]!,
      };
    }

    double attribute(String xml, String name) =>
        double.parse(RegExp('android:$name="([^"]*)"').firstMatch(xml)![1]!);

    test('the vectors are drawn from BrandGlyph', () {
      for (final name in <String>[
        'ic_launcher_foreground',
        'ic_launcher_monochrome',
      ]) {
        final drawn = paths('$res/drawable/$name.xml');
        expect(drawn['trail'], BrandGlyph.trailPathData, reason: name);
        expect(drawn['dot'], BrandGlyph.dotPathData, reason: name);
      }
      final foreground = File('$res/drawable/ic_launcher_foreground.xml')
          .readAsStringSync();
      expect(foreground, contains(_hex(PgColors.light.bg)));
      expect(foreground, contains(_hex(PgColors.light.marigold)));
    });

    test('the glyph stays inside the 66 dp safe zone', () {
      final xml = File('$res/drawable/ic_launcher_foreground.xml')
          .readAsStringSync();
      expect(attribute(xml, 'viewportWidth'), 108);
      expect(attribute(xml, 'viewportHeight'), 108);
      final scale = attribute(xml, 'scaleX');
      expect(attribute(xml, 'scaleY'), scale);
      final shift = Offset(
        attribute(xml, 'translateX'),
        attribute(xml, 'translateY'),
      );
      const centre = Offset(54, 54);
      Offset place(Offset p) => shift + p * scale;

      var farthest =
          (place(BrandGlyph.dotCenter) - centre).distance +
          BrandGlyph.dotRadius * scale;
      for (final metric in BrandGlyph.trail().computeMetrics()) {
        for (var d = 0.0; d <= metric.length; d += 0.25) {
          final point = metric.getTangentForOffset(d)!.position;
          farthest = math.max(farthest, (place(point) - centre).distance);
        }
      }
      expect(farthest, lessThanOrEqualTo(33));
      // And it is not timid: the glyph spans most of the safe zone.
      expect(BrandGlyph.bounds.width * scale, greaterThan(44));
    });

    test('the mark sits centred on its tile', () {
      final bounds = BrandGlyph.bounds;
      // A hair above the middle, where the eye puts the centre of a tile.
      expect((bounds.center.dx - BrandGlyph.grid / 2).abs(), lessThan(1.5));
      expect(bounds.center.dy, inInclusiveRange(47, 50));
    });

    test('adaptive icons stack geru, the glyph and a monochrome layer', () {
      for (final name in <String>['ic_launcher', 'ic_launcher_round']) {
        final xml = File('$res/mipmap-anydpi-v26/$name.xml').readAsStringSync();
        expect(xml, contains('@color/ic_launcher_background'), reason: name);
        expect(xml, contains('@drawable/ic_launcher_foreground'), reason: name);
        expect(xml, contains('@drawable/ic_launcher_monochrome'), reason: name);
      }
      final colors = File('$res/values/colors.xml').readAsStringSync();
      expect(
        colors,
        contains(
          '<color name="ic_launcher_background">'
          '${_hex(PgColors.light.geru)}</color>',
        ),
      );
    });

    test('the launch screen uses the paper colours of the app', () {
      String colour(String folder) => RegExp(
        r'<color name="launch_background">(#[0-9A-F]{6})</color>',
      ).firstMatch(File('$res/$folder/colors.xml').readAsStringSync())![1]!;
      expect(colour('values'), _hex(PgColors.light.bg));
      expect(colour('values-night'), _hex(PgColors.dark.bg));
    });

    test('the app is called Pagdandi', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:label="Pagdandi"'));
    });
  });

  group('Web', () {
    test('the manifest names the app in its paper colour', () {
      final manifest = json.decode(
        File('web/manifest.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(manifest['name'], 'Pagdandi');
      expect(manifest['short_name'], 'Pagdandi');
      expect(manifest['background_color'], _hex(PgColors.light.bg));
      expect(manifest['theme_color'], _hex(PgColors.light.bg));
    });

    test('index.html keeps the Flutter bootstrap and sets the bar colour', () {
      final html = File('web/index.html').readAsStringSync();
      expect(html, contains('<title>Pagdandi</title>'));
      expect(
        html,
        contains('<script src="flutter_bootstrap.js" async></script>'),
      );
      for (final paper in <Color>[PgColors.light.bg, PgColors.dark.bg]) {
        expect(html, contains('name="theme-color" content="${_hex(paper)}"'));
      }
    });
  });
}

/// Every component at once, for the small-phone check.
class _Everything extends StatelessWidget {
  const _Everything();

  static const String toast = 'Saved to your routes for offline use';

  /// Long on purpose: at 360 wide the sheet title has to ellipsize.
  static const String sheetTitle =
      'Filter routes by sport, length and difficulty';

  static final List<Person> _people = <Person>[
    _person('Meera Kulkarni', hue: 15),
    _person('Kabir Shah', hue: 200),
    _person('Asha Pillai', hue: 120),
    _person('Rohan Das', hue: 280),
    _person('Zoya Khan', hue: 45),
  ];

  static const List<double> _monthKm = <double>[
    24, 21, 30, 18, 9, 12, 38, 41, 29, 34, 52, 44, //
  ];

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: Sp.x4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: Wordmark(showDeva: true)),
            CircleIconButton(
              icon: Icons.search_rounded,
              tooltip: 'Search',
              onPressed: () {},
            ),
            CircleIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              badgeCount: 4,
              onPressed: () {},
            ),
            PersonAvatar(_people.first, ring: true),
          ],
        ),
        gap,
        Wrap(
          spacing: Sp.x2,
          children: <Widget>[
            TextButton(
              onPressed: () => showPgSheet<void>(
                context,
                title: sheetTitle,
                builder: (BuildContext context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      spacing: Sp.x2,
                      children: <Widget>[
                        for (final sport in Sport.values)
                          SportChip(
                            sport,
                            selected: sport == Sport.hike,
                            onTap: () {},
                          ),
                      ],
                    ),
                    const PgSegmented<int>(
                      segments: <PgSegment<int>>[
                        PgSegment<int>(0, 'Any length'),
                        PgSegment<int>(1, 'Short'),
                        PgSegment<int>(2, 'A full day'),
                        PgSegment<int>(3, 'Several days'),
                      ],
                      value: 2,
                      onChanged: null,
                    ),
                    gap,
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Show 24 routes'),
                    ),
                  ],
                ),
              ),
              child: const Text('Open filters'),
            ),
            TextButton(
              onPressed: () => showPgToast(
                context,
                toast,
                icon: Icons.bookmark_rounded,
                actionLabel: 'Undo',
                onAction: () {},
              ),
              child: const Text('Show a toast'),
            ),
          ],
        ),
        gap,
        Wrap(
          spacing: Sp.x2,
          runSpacing: Sp.x2,
          children: <Widget>[
            for (final variant in CircleIconVariant.values)
              CircleIconButton(
                icon: Icons.favorite_border_rounded,
                selectedIcon: Icons.favorite_rounded,
                selected: variant == CircleIconVariant.tonal,
                tooltip: 'Like',
                variant: variant,
                onPressed: () {},
              ),
            const CircleIconButton(
              icon: Icons.ios_share_rounded,
              tooltip: 'Share',
              onPressed: null,
            ),
            CircleIconButton(
              icon: Icons.inbox_rounded,
              tooltip: 'Inbox',
              size: 56,
              badgeCount: 120,
              onPressed: () {},
            ),
            PgFab(
              icon: Icons.fiber_manual_record_rounded,
              tooltip: 'Record',
              onPressed: () {},
            ),
            PgFab(
              icon: Icons.play_arrow_rounded,
              tooltip: 'Start',
              label: 'Start recording this long ride',
              onPressed: () {},
            ),
          ],
        ),
        gap,
        Wrap(
          spacing: Sp.x2,
          children: <Widget>[
            PgChip(label: 'Loops', onTap: () {}),
            PgChip(label: 'Under 10 km', selected: true, onTap: () {}),
            PgChip(
              label: 'Sort',
              icon: Icons.swap_vert_rounded,
              trailingIcon: Icons.expand_more_rounded,
              onTap: () {},
            ),
            const PgChip(label: 'Offline', onTap: null),
          ],
        ),
        PgChip(
          label: 'Monsoon waterfalls of the northern Sahyadri in one weekend',
          icon: Icons.forest_rounded,
          onTap: () {},
        ),
        Wrap(
          spacing: Sp.x2,
          runSpacing: Sp.x2,
          children: <Widget>[
            for (final sport in Sport.values) SportBadge(sport),
            for (final sport in Sport.values)
              SportBadge(sport, size: 48, square: true, solid: true),
            for (final d in Difficulty.values) DifficultyBadge(d),
            for (final d in Difficulty.values)
              DifficultyBadge(d, filled: false),
            for (final tone in TagTone.values)
              TagPill(
                'Best after the rains',
                icon: Icons.water_drop,
                tone: tone,
              ),
          ],
        ),
        gap,
        const Wrap(
          spacing: Sp.x5,
          runSpacing: Sp.x3,
          children: <Widget>[
            StatTile(
              label: 'Distance',
              value: '12.4',
              unit: 'km',
              size: StatSize.small,
            ),
            StatTile(
              label: 'Highest point on the route',
              value: '1,646',
              unit: 'm',
            ),
            StatTile(
              label: 'This year',
              value: '1,248',
              unit: 'km',
              size: StatSize.large,
            ),
          ],
        ),
        gap,
        const StatStrip(
          tiles: <StatTile>[
            StatTile(label: 'Distance', value: '18.6', unit: 'km'),
            StatTile(label: 'Ascent', value: '1,240', unit: 'm'),
            StatTile(label: 'Moving time', value: '6:35', unit: 'h'),
            StatTile(label: 'Highest', value: '1,646', unit: 'm'),
          ],
        ),
        gap,
        const PgCard(
          child: StatStrip(
            size: StatSize.large,
            tiles: <StatTile>[
              StatTile(label: 'Distance', value: '186.4', unit: 'km'),
              StatTile(label: 'Ascent', value: '12,240', unit: 'm'),
              StatTile(label: 'Time', value: '46:35', unit: 'h'),
            ],
          ),
        ),
        gap,
        const StatStrip(
          center: true,
          size: StatSize.large,
          tiles: <StatTile>[
            StatTile(label: 'This year', value: '1,248', unit: 'km'),
            StatTile(label: 'Outings', value: '64'),
          ],
        ),
        gap,
        const Wrap(
          spacing: Sp.x4,
          children: <Widget>[
            InlineStat(icon: Icons.straighten_rounded, text: '18.6 km'),
            InlineStat(icon: Icons.trending_up_rounded, text: '1,240 m'),
            InlineStat(icon: Icons.schedule_rounded, text: '6 h 35 min'),
          ],
        ),
        AnimatedCount(
          value: 1248,
          from: 0,
          format: Fmt.count,
          style: PgType.display(context),
        ),
        gap,
        Wrap(
          spacing: Sp.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (final size in <double>[24, 40, 72])
              PersonAvatar(_people[1], size: size),
            PersonAvatar(_people[2], size: 56, ring: true),
            AvatarStack(_people, total: 42),
          ],
        ),
        Row(
          children: <Widget>[
            AvatarStack(_people.take(3).toList(), total: 5),
            const SizedBox(width: Sp.x3),
            const Expanded(
              child: Text(
                'Meera, Kabir and 2 others gave kudos to this walk',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        gap,
        PgCard(
          onTap: () {},
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  SportBadge(Sport.hike),
                  SizedBox(width: Sp.x3),
                  Expanded(
                    child: Text(
                      'Harishchandragad by the Nalichi Vaat gully, the long way',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: Sp.x3),
              Wrap(
                spacing: Sp.x2,
                runSpacing: Sp.x2,
                children: <Widget>[
                  DifficultyBadge(Difficulty.moderate),
                  TagPill('Loop'),
                  TagPill('Best in winter', icon: Icons.wb_sunny_rounded),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(
          'Popular near Pune this winter, after the rains',
          subtitle: 'Picked for cool mornings and clear views',
          actionLabel: 'See all',
          onAction: () {},
        ),
        SizedBox(
          height: 340,
          child: EmptyState(
            icon: Icons.route_rounded,
            title: 'Nothing planned for this weekend yet',
            message: 'Plan a route and it will wait for you here.',
            actionLabel: 'Plan a route',
            onAction: () {},
          ),
        ),
        ...FadeSlideIn.stagger(<Widget>[
          for (final person in _people)
            Pressable(
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x2),
                child: Row(
                  children: <Widget>[
                    PersonAvatar(person, size: 32),
                    const SizedBox(width: Sp.x3),
                    Expanded(child: Text(person.name)),
                  ],
                ),
              ),
            ),
        ]),
        gap,
        const PgSegmented<String>(
          segments: <PgSegment<String>>[
            PgSegment<String>('map', 'Map'),
            PgSegment<String>('list', 'List'),
          ],
          value: 'map',
          onChanged: null,
        ),
        PgSegmented<Sport>(
          segments: <PgSegment<Sport>>[
            for (final sport in Sport.values.take(3))
              PgSegment<Sport>(sport, sport.label, icon: sport.icon),
          ],
          value: Sport.run,
          onChanged: (Sport value) {},
        ),
        PgSegmented<int>(
          segments: const <PgSegment<int>>[
            PgSegment<int>(0, 'Week'),
            PgSegment<int>(1, 'Month'),
            PgSegment<int>(2, 'Year'),
            PgSegment<int>(3, 'All time'),
          ],
          value: 2,
          onChanged: (int value) {},
        ),
        gap,
        const RatingStars(4.5, count: 1240, showValue: true),
        const RatingStars(3.5, size: 24, showValue: true),
        const RatingStars(0),
        gap,
        const BestMonthsRow(<int>[10, 11, 12, 1, 2], current: 12),
        const BestMonthsRow(<int>[6, 7, 8, 9]),
        gap,
        Wrap(
          spacing: Sp.x4,
          children: <Widget>[
            ProgressRing(
              progress: 0.62,
              semanticLabel: 'Monthly goal',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('62', style: PgType.stat(context)),
                  const Text('of 100 km'),
                ],
              ),
            ),
            const ProgressRing(progress: 1.4, size: 64),
          ],
        ),
        gap,
        MonthBars(
          values: _monthKm,
          highlight: 11,
          valueLabel: '44.0 km',
          onChanged: (int month) {},
        ),
        gap,
        const ShareBar.surfaces(<Surface, double>{
          Surface.trail: 0.46,
          Surface.rocky: 0.22,
          Surface.forestRoad: 0.14,
          Surface.steps: 0.12,
          Surface.grass: 0.06,
        }),
        const ShareBar.wayTypes(<WayType, double>{
          WayType.mountainPath: 0.58,
          WayType.footpath: 0.3,
          WayType.road: 0.08,
          WayType.stairs: 0.04,
        }),
        const ShareBar.sports(<Sport, double>{
          Sport.hike: 0.5,
          Sport.ride: 0.3,
          Sport.run: 0.2,
        }, showLegend: false),
        const ShareBar(<ShareSegment>[
          ShareSegment('Through the reserved forest', 0.7),
          ShareSegment('Along the reservoir', 0.3),
        ]),
        gap,
        const Center(child: PageDots(count: 5, index: 1)),
      ],
    );
  }
}
