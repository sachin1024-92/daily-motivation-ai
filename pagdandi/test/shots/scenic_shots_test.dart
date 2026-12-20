import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/widgets/scenic.dart';

import '../support/shots.dart';

const Size _card = Size(372, 210);
const Size _hero = Size(412, 320);
const Color _labelInk = Color(0xFF5F584E);

const List<ScenicTime> _hours = ScenicTime.values;

/// A feature shown on a biome where it belongs.
const Map<ScenicFeature, (ScenicBiome, ScenicTime)> _featureHomes = <ScenicFeature, (ScenicBiome, ScenicTime)>{
  ScenicFeature.fort: (ScenicBiome.sahyadri, ScenicTime.golden),
  ScenicFeature.temple: (ScenicBiome.satpura, ScenicTime.day),
  ScenicFeature.prayerFlags: (ScenicBiome.desert, ScenicTime.day),
  ScenicFeature.stupa: (ScenicBiome.desert, ScenicTime.golden),
  ScenicFeature.waterfall: (ScenicBiome.sahyadri, ScenicTime.day),
  ScenicFeature.lake: (ScenicBiome.himalaya, ScenicTime.dawn),
  ScenicFeature.pines: (ScenicBiome.himalaya, ScenicTime.day),
  ScenicFeature.palms: (ScenicBiome.coast, ScenicTime.day),
  ScenicFeature.birds: (ScenicBiome.lakeside, ScenicTime.dusk),
  ScenicFeature.mist: (ScenicBiome.ghats, ScenicTime.dawn),
  ScenicFeature.tents: (ScenicBiome.himalaya, ScenicTime.night),
  ScenicFeature.hiker: (ScenicBiome.sahyadri, ScenicTime.dawn),
  ScenicFeature.cyclist: (ScenicBiome.city, ScenicTime.golden),
};

/// The same features on biomes where they are less expected, to check that
/// nothing floats or collides.
const Map<ScenicFeature, (ScenicBiome, ScenicTime)> _featureAway = <ScenicFeature, (ScenicBiome, ScenicTime)>{
  ScenicFeature.fort: (ScenicBiome.coast, ScenicTime.day),
  ScenicFeature.temple: (ScenicBiome.ghats, ScenicTime.golden),
  ScenicFeature.prayerFlags: (ScenicBiome.himalaya, ScenicTime.dawn),
  ScenicFeature.stupa: (ScenicBiome.himalaya, ScenicTime.day),
  ScenicFeature.waterfall: (ScenicBiome.satpura, ScenicTime.day),
  ScenicFeature.lake: (ScenicBiome.desert, ScenicTime.day),
  ScenicFeature.pines: (ScenicBiome.city, ScenicTime.day),
  ScenicFeature.palms: (ScenicBiome.lakeside, ScenicTime.golden),
  ScenicFeature.birds: (ScenicBiome.coast, ScenicTime.golden),
  ScenicFeature.mist: (ScenicBiome.lakeside, ScenicTime.dawn),
  ScenicFeature.tents: (ScenicBiome.desert, ScenicTime.dusk),
  ScenicFeature.hiker: (ScenicBiome.coast, ScenicTime.dawn),
  ScenicFeature.cyclist: (ScenicBiome.ghats, ScenicTime.day),
};

/// Backdrops for the tall sheets: one of every biome, every hour covered.
const List<ScenicSpec> _tallSpecs = <ScenicSpec>[
  ScenicSpec(seed: 3, biome: ScenicBiome.himalaya, time: ScenicTime.dawn, features: <ScenicFeature>{ScenicFeature.hiker}),
  ScenicSpec(seed: 5, biome: ScenicBiome.sahyadri, time: ScenicTime.day, features: <ScenicFeature>{ScenicFeature.fort}),
  ScenicSpec(seed: 8, biome: ScenicBiome.satpura, time: ScenicTime.golden, features: <ScenicFeature>{ScenicFeature.mist}),
  ScenicSpec(seed: 13, biome: ScenicBiome.ghats, time: ScenicTime.dawn),
  ScenicSpec(seed: 21, biome: ScenicBiome.coast, time: ScenicTime.dusk, features: <ScenicFeature>{ScenicFeature.palms}),
  ScenicSpec(seed: 34, biome: ScenicBiome.desert, time: ScenicTime.day, features: <ScenicFeature>{ScenicFeature.prayerFlags}),
  ScenicSpec(seed: 55, biome: ScenicBiome.lakeside, time: ScenicTime.night),
  ScenicSpec(seed: 89, biome: ScenicBiome.city, time: ScenicTime.dusk, features: <ScenicFeature>{ScenicFeature.cyclist}),
  ScenicSpec(seed: 4, biome: ScenicBiome.himalaya, time: ScenicTime.night, features: <ScenicFeature>{ScenicFeature.tents}),
  ScenicSpec(seed: 6, biome: ScenicBiome.sahyadri, time: ScenicTime.golden, features: <ScenicFeature>{ScenicFeature.hiker}),
  ScenicSpec(seed: 9, biome: ScenicBiome.satpura, time: ScenicTime.dusk),
  ScenicSpec(seed: 14, biome: ScenicBiome.ghats, time: ScenicTime.day, features: <ScenicFeature>{ScenicFeature.temple}),
  ScenicSpec(seed: 22, biome: ScenicBiome.coast, time: ScenicTime.day, features: <ScenicFeature>{ScenicFeature.fort}),
  ScenicSpec(seed: 35, biome: ScenicBiome.desert, time: ScenicTime.night, features: <ScenicFeature>{ScenicFeature.stupa}),
  ScenicSpec(seed: 56, biome: ScenicBiome.lakeside, time: ScenicTime.golden, features: <ScenicFeature>{ScenicFeature.birds}),
  ScenicSpec(seed: 90, biome: ScenicBiome.city, time: ScenicTime.day),
];

String _label(ScenicSpec spec) {
  final extras = spec.features.map((f) => f.name).join(' + ');
  return '${spec.biome.name} · ${spec.time.name}${extras.isEmpty ? '' : ' · $extras'}';
}

/// One labelled picture. [scale] shrinks the tile on the sheet without
/// changing the size the art is composed for.
Widget _tile(ScenicSpec spec, Size size, String label, {double scale = 1, bool poster = false}) {
  final art = poster ? _Poster(spec: spec) : ScenicArt(spec: spec);
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SizedBox(
        width: size.width * scale,
        height: size.height * scale,
        child: FittedBox(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size.shortestSide < 100 ? 10 : 16),
            child: SizedBox.fromSize(size: size, child: art),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 3),
        child: SizedBox(
          width: size.width * scale,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Figtree', fontSize: 10, color: _labelInk),
          ),
        ),
      ),
    ],
  );
}

/// A tall backdrop with large type over its calm sky, in the colour the
/// picture asks for, the way the yearly recap lays it out.
class _Poster extends StatelessWidget {
  const _Poster({required this.spec});

  final ScenicSpec spec;

  @override
  Widget build(BuildContext context) {
    final light = ScenicArt.hasDarkSky(spec);
    final ink = light ? const Color(0xFFFAF6EE) : const Color(0xFF2A2420);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ScenicArt(spec: spec),
        Positioned(
          left: 28,
          right: 28,
          top: 96,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('SAFARNAMA 2026', style: TextStyle(fontFamily: 'Figtree', fontSize: 13, letterSpacing: 2, color: ink.withValues(alpha: 0.8))),
              const SizedBox(height: 12),
              Text('You walked further than ever.', style: TextStyle(fontFamily: 'Fraunces', fontSize: 40, height: 1.1, color: ink)),
              const SizedBox(height: 14),
              Text('Twelve months of trails, rides and early starts.', style: TextStyle(fontFamily: 'Figtree', fontSize: 16, color: ink.withValues(alpha: 0.85))),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _sheet(WidgetTester tester, String name, List<Widget> tiles, {double spacing = 12}) async {
  await pumpBare(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: spacing, runSpacing: 8, children: tiles),
      ),
    ),
  );
  await settle(tester, 100);
  expect(tester.takeException(), isNull);
  await shot(tester, name);
}

/// Paints [painter] at [size] and returns the RGBA bytes.
Future<Uint8List> _pixels(WidgetTester tester, ScenicPainter painter, Size size) async {
  late Uint8List out;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(size.width.round(), size.height.round());
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    picture.dispose();
    out = data!.buffer.asUint8List();
  });
  return out;
}

void _paintOnce(ScenicSpec spec, Size size, {double phase = 0, double parallax = 0}) {
  final recorder = ui.PictureRecorder();
  ScenicPainter(spec, phase: phase, parallax: parallax).paint(Canvas(recorder), size);
  recorder.endRecording().dispose();
}

void main() {
  group('contact sheets', () {
    for (final biome in ScenicBiome.values) {
      testShot('${biome.name} at every hour', (tester) async {
        await _sheet(tester, 'scenic_b_${biome.name}', <Widget>[
          for (final time in _hours)
            _tile(ScenicSpec(seed: 7 + biome.index, biome: biome, time: time), _card, '${biome.name} · ${time.name}'),
          _tile(ScenicSpec(seed: 31 + biome.index, biome: biome), _card, '${biome.name} · day · another seed'),
        ]);
      }, size: const Size(780, 740));
    }

    for (final (part, biomes) in <(int, List<ScenicBiome>)>[
      (1, ScenicBiome.values.sublist(0, 4)),
      (2, ScenicBiome.values.sublist(4)),
    ]) {
      testShot('biomes sheet $part', (tester) async {
        await _sheet(tester, 'scenic_biomes_$part', <Widget>[
          for (final biome in biomes)
            for (final time in _hours)
              _tile(ScenicSpec(seed: 11 + biome.index, biome: biome, time: time), _card, '${biome.name} · ${time.name}', scale: 0.5),
        ], spacing: 10);
      }, size: const Size(1004, 560));
    }

    testShot('features where they belong', (tester) async {
      await _sheet(tester, 'scenic_features', <Widget>[
        for (final MapEntry(key: feature, value: (biome, time)) in _featureHomes.entries)
          _tile(ScenicSpec(seed: 3, biome: biome, time: time, features: <ScenicFeature>{feature}), _card, '${feature.name} · ${biome.name} · ${time.name}', scale: 0.62),
      ]);
    }, size: const Size(760, 790));

    testShot('features elsewhere', (tester) async {
      await _sheet(tester, 'scenic_features_2', <Widget>[
        for (final MapEntry(key: feature, value: (biome, time)) in _featureAway.entries)
          _tile(ScenicSpec(seed: 5, biome: biome, time: time, features: <ScenicFeature>{feature}), _card, '${feature.name} · ${biome.name} · ${time.name}', scale: 0.62),
      ]);
    }, size: const Size(760, 790));

    testShot('features crowded together', (tester) async {
      const all = <ScenicFeature>{...ScenicFeature.values};
      await _sheet(tester, 'scenic_features_all', <Widget>[
        for (final biome in ScenicBiome.values)
          _tile(ScenicSpec(seed: 17, biome: biome, time: ScenicTime.day, features: all), _card, '${biome.name} · every feature', scale: 0.62),
      ]);
    }, size: const Size(760, 500));

    for (var part = 1; part <= 2; part++) {
      testShot('tall sheet $part', (tester) async {
        await _sheet(tester, 'scenic_tall_$part', <Widget>[
          for (final spec in _tallSpecs.sublist((part - 1) * 8, part * 8)) _tile(spec, kPhone, _label(spec), scale: 0.45),
        ]);
      }, size: const Size(820, 870));
    }

    for (final (part, pair) in <(int, List<ScenicSpec>)>[
      (1, <ScenicSpec>[_tallSpecs[0], _tallSpecs[7]]),
      (2, <ScenicSpec>[_tallSpecs[4], _tallSpecs[13]]),
    ]) {
      testShot('tall at full size $part', (tester) async {
        await _sheet(tester, 'scenic_tall_full_$part', <Widget>[
          for (final spec in pair) _tile(spec, kPhone, '${_label(spec)} · 412 x 892', poster: true),
        ]);
      }, size: const Size(860, 930));
    }

    testShot('hero details', (tester) async {
      await _sheet(tester, 'scenic_heroes', <Widget>[
        for (final (biome, time) in <(ScenicBiome, ScenicTime)>[
          (ScenicBiome.city, ScenicTime.day),
          (ScenicBiome.coast, ScenicTime.golden),
          (ScenicBiome.desert, ScenicTime.day),
          (ScenicBiome.ghats, ScenicTime.day),
        ])
          _tile(ScenicSpec(seed: 12, biome: biome, time: time), _hero, '${biome.name} · ${time.name} · 412 x 320'),
      ]);
    }, size: const Size(880, 700));

    testShot('small sizes', (tester) async {
      await _sheet(tester, 'scenic_small', <Widget>[
        for (final biome in ScenicBiome.values)
          for (final side in <double>[56, 72, 96])
            _tile(
              ScenicSpec(seed: 2 + biome.index, biome: biome, time: _hours[(biome.index + side ~/ 40) % _hours.length], features: const <ScenicFeature>{ScenicFeature.hiker}),
              Size.square(side),
              '${biome.name.substring(0, 4)} $side',
            ),
        _tile(const ScenicSpec(seed: 3, biome: ScenicBiome.sahyadri, features: <ScenicFeature>{ScenicFeature.hiker}), _hero, 'sahyadri · hero 412 x 320', scale: 0.88),
        _tile(const ScenicSpec(seed: 4, biome: ScenicBiome.coast, time: ScenicTime.golden), _hero, 'coast · golden · hero 412 x 320', scale: 0.88),
      ], spacing: 10);
    }, size: const Size(780, 900));

    for (final biome in ScenicBiome.values) {
      final name = biome == ScenicBiome.sahyadri ? 'scenic_seeds' : 'scenic_seeds_${biome.name}';
      testShot('${biome.name} with eight seeds', (tester) async {
        await _sheet(tester, name, <Widget>[
          for (var seed = 100; seed < 108; seed++)
            _tile(
              ScenicSpec(seed: seed, biome: biome, time: _hours[seed % _hours.length]),
              _card,
              '${biome.name} · seed $seed · ${_hours[seed % _hours.length].name}',
              scale: 0.6,
            ),
        ]);
      }, size: const Size(740, 480));
    }
  });

  group('behaviour', () {
    testWidgets('every biome, hour, feature and shape paints without error', (tester) async {
      const shapes = <Size>[Size(56, 56), _card, _hero, kPhone, Size(240, 135), Size(600, 240)];
      for (final biome in ScenicBiome.values) {
        for (final time in _hours) {
          for (final size in shapes) {
            _paintOnce(ScenicSpec(seed: biome.index * 7 + time.index, biome: biome, time: time), size);
            _paintOnce(
              ScenicSpec(seed: time.index, biome: biome, time: time, features: const <ScenicFeature>{...ScenicFeature.values}),
              size,
              phase: 0.3,
              parallax: -0.7,
            );
          }
        }
        for (final feature in ScenicFeature.values) {
          _paintOnce(ScenicSpec(seed: feature.index, biome: biome, features: <ScenicFeature>{feature}), _card);
          _paintOnce(ScenicSpec(seed: feature.index, biome: biome, features: <ScenicFeature>{feature}), const Size(56, 56));
        }
      }
    });

    testWidgets('the same spec and size always give the same picture', (tester) async {
      const spec = ScenicSpec(
        seed: 42,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.birds, ScenicFeature.hiker, ScenicFeature.mist},
      );
      ScenicPainter.debugClearCache();
      final first = await _pixels(tester, ScenicPainter(spec), _card);
      ScenicPainter.debugClearCache();
      final second = await _pixels(tester, ScenicPainter(spec), _card);
      expect(second, equals(first));
      final other = await _pixels(tester, ScenicPainter(spec.copyWith(seed: 43)), _card);
      expect(other, isNot(equals(first)));
    });

    testWidgets('the animation loops without a seam', (tester) async {
      for (final biome in ScenicBiome.values) {
        final spec = ScenicSpec(
          seed: 9,
          biome: biome,
          time: ScenicTime.night,
          features: const <ScenicFeature>{ScenicFeature.birds, ScenicFeature.mist},
        );
        final start = await _pixels(tester, ScenicPainter(spec), _card);
        final end = await _pixels(tester, ScenicPainter(spec, phase: 1), _card);
        final middle = await _pixels(tester, ScenicPainter(spec, phase: 0.37), _card);
        expect(end, equals(start), reason: biome.name);
        expect(middle, isNot(equals(start)), reason: biome.name);
      }
    });

    testWidgets('parallax never uncovers the edges', (tester) async {
      for (final biome in ScenicBiome.values) {
        for (final size in <Size>[_card, const Size(206, 446)]) {
          for (final parallax in <double>[-1, 1]) {
            final spec = ScenicSpec(seed: 5, biome: biome, time: ScenicTime.golden, features: const <ScenicFeature>{...ScenicFeature.values});
            final rgba = await _pixels(tester, ScenicPainter(spec, parallax: parallax, phase: 0.5), size);
            var holes = 0;
            for (var i = 3; i < rgba.length; i += 4) {
              if (rgba[i] != 255) holes++;
            }
            expect(holes, 0, reason: '${biome.name} at $size, parallax $parallax');
          }
        }
      }
    });

    testWidgets('scenes are built once and replayed', (tester) async {
      const spec = ScenicSpec(seed: 1, biome: ScenicBiome.coast, time: ScenicTime.golden);
      ScenicPainter.debugClearCache();
      final before = ScenicPainter.debugBuildCount;
      for (var i = 0; i < 6; i++) {
        _paintOnce(spec, _card, phase: i / 6, parallax: i / 6 - 0.5);
      }
      expect(ScenicPainter.debugBuildCount - before, 1);
      _paintOnce(spec, _hero);
      expect(ScenicPainter.debugBuildCount - before, 2);
    });

    test('shouldRepaint follows the spec, phase and parallax', () {
      const spec = ScenicSpec(seed: 1, biome: ScenicBiome.city);
      final painter = ScenicPainter(spec);
      expect(painter.shouldRepaint(ScenicPainter(const ScenicSpec(seed: 1, biome: ScenicBiome.city))), isFalse);
      expect(painter.shouldRepaint(ScenicPainter(spec, phase: 0.5)), isTrue);
      expect(painter.shouldRepaint(ScenicPainter(spec, parallax: 0.2)), isTrue);
      expect(painter.shouldRepaint(ScenicPainter(spec.copyWith(time: ScenicTime.night))), isTrue);
      expect(painter.shouldRepaint(ScenicPainter(spec.copyWith(features: <ScenicFeature>{ScenicFeature.birds}))), isTrue);
    });

    testWidgets('fills its box, and animates only when asked and allowed', (tester) async {
      const spec = ScenicSpec(seed: 2, biome: ScenicBiome.lakeside, features: <ScenicFeature>{ScenicFeature.birds});
      Widget host(bool animate, {bool reduce = false}) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: SizedBox(width: 200, height: 100, child: ScenicArt(spec: spec, animate: animate))),
        ),
      );
      await tester.pumpWidget(host(false));
      expect(tester.getSize(find.byType(CustomPaint).last), const Size(200, 100));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(host(true));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(host(true, reduce: true));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(host(false));
    });

    testWidgets('is decoration unless it has a label', (tester) async {
      final handle = tester.ensureSemantics();
      const spec = ScenicSpec(seed: 2, biome: ScenicBiome.sahyadri);
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: <Widget>[
              SizedBox(width: 100, height: 60, child: ScenicArt(spec: spec, semanticLabel: 'Kalsubai at dawn')),
              SizedBox(width: 100, height: 60, child: ScenicArt(spec: spec)),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Kalsubai at dawn'), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel('Kalsubai at dawn')).flagsCollection.isImage, isTrue);
      handle.dispose();
    });

    test('colours for text and for blending', () {
      for (final biome in ScenicBiome.values) {
        expect(ScenicArt.hasDarkSky(ScenicSpec(seed: 0, biome: biome, time: ScenicTime.night)), isTrue);
        expect(ScenicArt.hasDarkSky(ScenicSpec(seed: 0, biome: biome, time: ScenicTime.dusk)), isTrue);
        // The cold desert's hard blue sky is deep enough to carry light text.
        expect(ScenicArt.hasDarkSky(ScenicSpec(seed: 0, biome: biome)), biome == ScenicBiome.desert);
        expect(ScenicArt.hasDarkSky(ScenicSpec(seed: 0, biome: biome, time: ScenicTime.golden)), isFalse);
        for (final time in _hours) {
          final spec = ScenicSpec(seed: 0, biome: biome, time: time);
          expect(ScenicArt.skyColor(spec).a, 1.0);
          expect(ScenicArt.groundColor(spec).a, 1.0);
        }
      }
    });
  });
}
