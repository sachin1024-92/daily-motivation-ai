import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/geo/route_geometry.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/theme/app_theme.dart';
import 'package:pagdandi/widgets/elevation_chart.dart';

const TerrainSpec hills = TerrainSpec(
  seed: 31,
  roughness: 0.3,
  forest: 0.6,
  landforms: <Landform>[Landform(0.5, 0.45, radius: 0.22, height: 0.25)],
);

const TerrainSpec mountains = TerrainSpec(
  seed: 108,
  roughness: 0.85,
  snowline: 0.86,
  look: TerrainLook.alpine,
);

RouteGeometry route({
  TerrainSpec terrain = hills,
  List<Offset> points = const <Offset>[
    Offset(0.2, 0.7),
    Offset(0.35, 0.5),
    Offset(0.5, 0.45),
    Offset(0.65, 0.3),
    Offset(0.8, 0.25),
  ],
  double km = 12,
  double minAlt = 620,
  double maxAlt = 1180,
}) => RouteGeometry.of(
  RouteSpec(
    terrain: terrain,
    points: points,
    kind: RouteKind.pointToPoint,
    distanceKm: km,
    minAlt: minAlt,
    maxAlt: maxAlt,
  ),
);

final RouteGeometry hilly = route();
final RouteGeometry flat = route(minAlt: 12, maxAlt: 12, km: 3.2);
final RouteGeometry short = route(
  points: const <Offset>[Offset(0.5, 0.5), Offset(0.52, 0.49)],
  km: 0.4,
  minAlt: 1120,
  maxAlt: 1146,
);
final RouteGeometry long = route(
  terrain: mountains,
  points: const <Offset>[
    Offset(0.05, 0.9),
    Offset(0.3, 0.7),
    Offset(0.5, 0.45),
    Offset(0.8, 0.3),
    Offset(0.95, 0.1),
  ],
  km: 182,
  minAlt: 1450,
  maxAlt: 4120,
);

Future<void> pumpChart(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  UnitSystem units = UnitSystem.metric,
  double width = 360,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? PgTheme.dark() : PgTheme.light(),
      home: AppScope(
        state: AppState()..units = units,
        child: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Every piece of text on screen.
List<String> texts(WidgetTester tester) => <String>[
  for (final Text t in tester.widgetList<Text>(find.byType(Text)))
    if (t.data != null) t.data!,
];

void main() {
  group('ElevationChart', () {
    for (final bool dark in <bool>[false, true]) {
      testWidgets('builds full and compact in ${dark ? 'dark' : 'light'}', (
        WidgetTester tester,
      ) async {
        const Key compact = ValueKey<String>('compact');
        await pumpChart(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ElevationChart(
                geometry: hilly,
                progress: 0.4,
                marks: const <double>[0.2, 0.7],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 120,
                  height: 40,
                  child: ElevationChart(
                    key: compact,
                    geometry: hilly,
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
          dark: dark,
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(ElevationChart).first), const Size(360, 150));
        // The sparkline fills the box it is given.
        expect(tester.getSize(find.byKey(compact)), const Size(120, 40));
        final List<String> labels = texts(tester);
        expect(labels.where((String s) => s.endsWith(' m')), isNotEmpty);
        expect(labels.where((String s) => s.endsWith(' km')), hasLength(1));
        expect(labels.length, lessThanOrEqualTo(12));
      });
    }

    testWidgets('scrubbing reports increasing t, then null on release', (
      WidgetTester tester,
    ) async {
      final List<double?> seen = <double?>[];
      await pumpChart(tester, ElevationChart(geometry: hilly, onScrub: seen.add));
      final Rect box = tester.getRect(find.byType(ElevationChart));
      final TestGesture finger = await tester.startGesture(
        Offset(box.left + box.width * 0.3, box.center.dy),
      );
      await tester.pump();
      for (int i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(24, 0));
        await tester.pump();
      }
      final List<double> ts = seen.whereType<double>().toList();
      expect(ts.length, greaterThanOrEqualTo(5));
      for (int i = 1; i < ts.length; i++) {
        expect(ts[i], greaterThan(ts[i - 1]));
      }
      expect(seen, everyElement(isNotNull));
      // A readout with the gradient shows while the finger is down, inside
      // the chart.
      final Finder grade = find.textContaining('%');
      expect(grade, findsOneWidget);
      final Rect readout = tester.getRect(grade);
      expect(box.contains(readout.topLeft) && box.contains(readout.bottomRight), isTrue);

      // Dragged past the right edge the readout still stays inside.
      await finger.moveTo(Offset(box.right + 40, box.center.dy));
      await tester.pump();
      expect(seen.last, 1.0);
      final Rect atEnd = tester.getRect(grade);
      expect(atEnd.right, lessThanOrEqualTo(box.right));
      expect(atEnd.left, greaterThanOrEqualTo(box.left));

      await finger.up();
      await tester.pump();
      expect(seen.last, isNull);
      expect(find.textContaining('%'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a compact or non-interactive chart ignores drags', (
      WidgetTester tester,
    ) async {
      final List<double?> seen = <double?>[];
      await pumpChart(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ElevationChart(geometry: hilly, interactive: false, onScrub: seen.add),
            SizedBox(
              height: 40,
              child: ElevationChart(geometry: hilly, compact: true, onScrub: seen.add),
            ),
          ],
        ),
      );
      for (final Element e in find.byType(ElevationChart).evaluate().toList()) {
        await tester.drag(find.byWidget(e.widget), const Offset(80, 0));
        await tester.pump();
      }
      expect(seen, isEmpty);
    });

    for (final (String name, RouteGeometry g) in <(String, RouteGeometry)>[
      ('flat', flat),
      ('short', short),
      ('long', long),
    ]) {
      testWidgets('a $name route draws at 360 wide with large text', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpChart(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ElevationChart(geometry: g, progress: 0.5, marks: const <double>[0.5]),
              SizedBox(height: 36, child: ElevationChart(geometry: g, compact: true)),
            ],
          ),
          dark: name == 'long',
        );
        expect(tester.takeException(), isNull);
        final TestGesture finger = await tester.startGesture(
          tester.getCenter(find.byType(ElevationChart).first),
        );
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await finger.up();
        await tester.pump();
        final List<String> labels = texts(tester);
        expect(labels, isNotEmpty);
        expect(labels.where((String s) => s.contains('NaN') || s.contains('Infinity')), isEmpty);
      });
    }

    testWidgets('imperial units change the labels', (WidgetTester tester) async {
      await pumpChart(tester, ElevationChart(geometry: hilly));
      final List<String> metric = texts(tester);
      expect(metric.where((String s) => s.endsWith(' m')), isNotEmpty);
      expect(metric.where((String s) => s.endsWith(' km')), hasLength(1));
      expect(metric.where((String s) => s.endsWith(' ft') || s.endsWith(' mi')), isEmpty);

      await pumpChart(tester, ElevationChart(geometry: hilly), units: UnitSystem.imperial);
      final List<String> imperial = texts(tester);
      expect(imperial.where((String s) => s.endsWith(' ft')), isNotEmpty);
      expect(imperial.where((String s) => s.endsWith(' mi')), hasLength(1));
      expect(imperial.where((String s) => s.endsWith(' m') || s.endsWith(' km')), isEmpty);
      expect(
        find.bySemanticsLabel(RegExp(r'^Elevation profile: [\d.]+ mi, ')),
        findsOneWidget,
      );
    });

    testWidgets('altitude labels are two or three round, evenly spaced values', (
      WidgetTester tester,
    ) async {
      for (final UnitSystem units in UnitSystem.values) {
        final bool metric = units == UnitSystem.metric;
        final RegExp altitude = RegExp(metric ? r'^(-?[\d,]+) m$' : r'^(-?[\d,]+) ft$');
        for (final double height in <double>[110, 150, 200]) {
          for (final (double, double) range in const <(double, double)>[
            (620, 1180),
            (12, 12),
            (520, 545),
            (1450, 4120),
            (2900, 3300),
            (-20, 15),
            (100, 260),
            (4, 86),
          ]) {
            final RouteGeometry g = route(minAlt: range.$1, maxAlt: range.$2, km: 6);
            await pumpChart(tester, ElevationChart(geometry: g, height: height), units: units);
            final List<int> values = <int>[
              for (final String s in texts(tester))
                if (altitude.firstMatch(s) case final RegExpMatch m)
                  int.parse(m.group(1)!.replaceAll(',', '')),
            ];
            final String where = '$range at $height px in ${units.name}: $values';
            expect(values.length, inInclusiveRange(2, 3), reason: where);
            for (final int v in values) {
              expect(v % (metric ? 10 : 50), 0, reason: where);
            }
            for (int i = 2; i < values.length; i++) {
              expect(values[i - 1] - values[i], values[0] - values[1], reason: where);
            }
          }
        }
      }
    });

    testWidgets('a tap reports the point under the finger', (WidgetTester tester) async {
      final List<double?> seen = <double?>[];
      await pumpChart(tester, ElevationChart(geometry: hilly, onScrub: seen.add));
      // Distance labels are centred on their distance, so a tap on the
      // middle of one is a tap at that distance.
      final String label = texts(tester).firstWhere(
        (String s) => RegExp(r'^\d+$').hasMatch(s) && s != '0',
      );
      // The label's box is two pixels wider than its text, on the right.
      final double x = tester.getRect(find.text(label)).center.dx - 1;
      final Rect box = tester.getRect(find.byType(ElevationChart));
      await tester.tapAt(Offset(x, box.center.dy));
      await tester.pump();
      expect(seen, hasLength(2));
      expect(seen.first, closeTo(double.parse(label) / hilly.distanceKm, 0.006));
      expect(seen.last, isNull);
    });

    for (final (String name, RouteGeometry g) in <(String, RouteGeometry)>[
      ('long', long),
      ('short', short),
    ]) {
      testWidgets('the readout stays whole and inside at both ends ($name, large text)', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpChart(tester, ElevationChart(geometry: g), units: UnitSystem.imperial);
        final Rect box = tester.getRect(find.byType(ElevationChart));
        final TestGesture finger = await tester.startGesture(box.center);
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        for (final double x in <double>[box.left - 30, box.left + 2, box.right - 2, box.right + 30]) {
          await finger.moveTo(Offset(x, box.center.dy));
          await tester.pump();
          for (final Finder part in <Finder>[find.textContaining('·'), find.textContaining('%')]) {
            final Rect r = tester.getRect(part);
            expect(
              box.contains(r.topLeft) && box.contains(r.bottomRight),
              isTrue,
              reason: 'at $x the readout is at $r, outside $box',
            );
          }
        }
        expect(tester.takeException(), isNull);
        await finger.up();
        await tester.pump();
      });
    }

    testWidgets('very narrow and very low charts do not throw', (WidgetTester tester) async {
      for (final Size size in const <Size>[
        Size(12, 150),
        Size(48, 48),
        Size(90, 150),
        Size(360, 36),
      ]) {
        await pumpChart(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox.fromSize(
                size: size,
                child: ElevationChart(geometry: hilly, height: size.height, progress: 0.5),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: size.width / 4,
                height: size.height / 4,
                child: ElevationChart(geometry: hilly, compact: true),
              ),
            ],
          ),
        );
        final Rect box = tester.getRect(find.byType(ElevationChart).first);
        final TestGesture finger = await tester.startGesture(box.center);
        await finger.moveBy(const Offset(20, 0));
        await tester.pump();
        await finger.up();
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });

    testWidgets('a new route, or scrubbing turned off, clears the readout and says so', (
      WidgetTester tester,
    ) async {
      final List<double?> seen = <double?>[];
      Widget chart(RouteGeometry g, {bool interactive = true}) =>
          ElevationChart(geometry: g, interactive: interactive, onScrub: seen.add);
      await pumpChart(tester, chart(hilly));
      final Offset centre = tester.getCenter(find.byType(ElevationChart));
      final TestGesture finger = await tester.startGesture(centre);
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(seen.last, isNotNull);

      // The parent hears about it once the frame is done, so that a map
      // marker driven by the chart does not linger on the old route.
      await pumpChart(tester, chart(long));
      expect(seen.last, isNull);
      expect(find.textContaining('%'), findsNothing);
      // The finger is still down: moving it inspects the new route.
      await finger.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(seen.last, isNotNull);
      expect(find.textContaining('%'), findsOneWidget);

      await pumpChart(tester, chart(long, interactive: false));
      expect(seen.last, isNull);
      expect(find.textContaining('%'), findsNothing);
      await finger.up();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('scrubbing repaints the readout layer, not the profile', (
      WidgetTester tester,
    ) async {
      await pumpChart(tester, ElevationChart(geometry: hilly, progress: 0.3));
      final TestGesture finger = await tester.startGesture(
        tester.getCenter(find.byType(ElevationChart)),
      );
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      await finger.moveBy(const Offset(12, 0));
      await tester.pump(null, EnginePhase.layout);
      final List<RenderCustomPaint> painters = tester
          .renderObjectList<RenderCustomPaint>(
            find.descendant(
              of: find.byType(ElevationChart),
              matching: find.byType(CustomPaint),
            ),
          )
          .toList();
      expect(painters, hasLength(2));
      expect(painters.first.debugNeedsPaint, isFalse, reason: 'the profile');
      expect(painters.last.debugNeedsPaint, isTrue, reason: 'the hairline');
      await finger.up();
      await tester.pump();
    });

    testWidgets('describes the profile to screen readers', (WidgetTester tester) async {
      await pumpChart(tester, ElevationChart(geometry: hilly));
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Elevation profile: .+ up, .+ down, highest point .+'),
        ),
        findsOneWidget,
      );
      await pumpChart(
        tester,
        ElevationChart(geometry: hilly, semanticLabel: 'Climb to the fort'),
      );
      expect(find.bySemanticsLabel('Climb to the fort'), findsOneWidget);
    });
  });
}
