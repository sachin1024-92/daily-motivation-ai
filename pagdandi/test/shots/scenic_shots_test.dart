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
/// changing the size the art is composed for. [art] replaces the plain
/// picture, for frames of the animation or of parallax.
Widget _tile(ScenicSpec spec, Size size, String label, {double scale = 1, bool poster = false, Widget? art}) {
  art ??= poster ? _Poster(spec: spec) : ScenicArt(spec: spec);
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

/// A different handful of features for every seed, so that a sweep of seeds
/// also sweeps the ways features meet.
Set<ScenicFeature> _mixFor(int seed) => <ScenicFeature>{
  for (final feature in ScenicFeature.values)
    if ((seed * 7 + feature.index * 5) % 11 < 3) feature,
};

/// Number of pixels that are not fully opaque.
int _holes(Uint8List rgba) {
  var holes = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] != 255) holes++;
  }
  return holes;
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

    testShot('wide and narrow boxes', (tester) async {
      await _sheet(tester, 'scenic_shapes', <Widget>[
        for (final spec in const <ScenicSpec>[
          ScenicSpec(seed: 3, biome: ScenicBiome.himalaya, time: ScenicTime.dawn, features: <ScenicFeature>{ScenicFeature.prayerFlags, ScenicFeature.hiker}),
          ScenicSpec(seed: 21, biome: ScenicBiome.coast, time: ScenicTime.golden, features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.birds}),
          ScenicSpec(seed: 8, biome: ScenicBiome.city, time: ScenicTime.dusk, features: <ScenicFeature>{ScenicFeature.cyclist}),
        ])
          _tile(spec, const Size(2000, 300), '${_label(spec)} · 2000 x 300', scale: 0.37),
        for (final spec in const <ScenicSpec>[
          ScenicSpec(seed: 5, biome: ScenicBiome.sahyadri, time: ScenicTime.day, features: <ScenicFeature>{ScenicFeature.fort}),
          ScenicSpec(seed: 9, biome: ScenicBiome.desert, time: ScenicTime.dusk),
        ])
          _tile(spec, const Size(600, 160), '${_label(spec)} · 600 x 160', scale: 0.6),
        for (final spec in const <ScenicSpec>[
          ScenicSpec(seed: 13, biome: ScenicBiome.ghats, time: ScenicTime.dawn, features: <ScenicFeature>{ScenicFeature.mist}),
          ScenicSpec(seed: 4, biome: ScenicBiome.lakeside, time: ScenicTime.day),
          ScenicSpec(seed: 6, biome: ScenicBiome.satpura, time: ScenicTime.night, features: <ScenicFeature>{ScenicFeature.temple}),
          ScenicSpec(seed: 11, biome: ScenicBiome.himalaya, time: ScenicTime.golden, features: <ScenicFeature>{ScenicFeature.tents}),
        ])
          _tile(spec, const Size(180, 640), '${spec.biome.name} · 180 x 640', scale: 0.56),
        _tile(
          const ScenicSpec(seed: 2, biome: ScenicBiome.coast, time: ScenicTime.dawn),
          const Size(300, 2000),
          'coast · 300 x 2000',
          scale: 0.2,
        ),
        _tile(
          const ScenicSpec(seed: 7, biome: ScenicBiome.sahyadri, time: ScenicTime.dusk),
          const Size(300, 2000),
          'sahyadri · 300 x 2000',
          scale: 0.2,
        ),
      ]);
    }, size: const Size(780, 1000));

    testShot('frames of the loop and of parallax', (tester) async {
      const drifting = ScenicSpec(
        seed: 9,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.birds, ScenicFeature.mist},
      );
      const sliding = ScenicSpec(seed: 3, biome: ScenicBiome.himalaya, time: ScenicTime.dawn, features: <ScenicFeature>{ScenicFeature.hiker});
      await _sheet(tester, 'scenic_motion', <Widget>[
        for (final phase in <double>[0, 0.2, 0.4, 0.6, 0.8, 1])
          _tile(drifting, _card, 'phase $phase', scale: 0.62, art: CustomPaint(painter: ScenicPainter(drifting, phase: phase), size: Size.infinite)),
        for (final parallax in <double>[-1, 0, 1])
          _tile(sliding, kPhone, 'parallax $parallax', scale: 0.4, art: CustomPaint(painter: ScenicPainter(sliding, parallax: parallax), size: Size.infinite)),
      ]);
    }, size: const Size(760, 860));

    testShot('every feature on a thumbnail', (tester) async {
      await _sheet(tester, 'scenic_features_small', <Widget>[
        for (final side in <double>[56, 96])
          for (final MapEntry(key: feature, value: (biome, time)) in _featureHomes.entries)
            _tile(
              ScenicSpec(seed: 3, biome: biome, time: time, features: <ScenicFeature>{feature}),
              Size.square(side),
              feature.name,
            ),
      ], spacing: 10);
    }, size: const Size(780, 330));

    testShot('tall backdrops with every feature', (tester) async {
      const all = <ScenicFeature>{...ScenicFeature.values};
      await _sheet(tester, 'scenic_tall_features', <Widget>[
        for (final biome in ScenicBiome.values)
          _tile(
            ScenicSpec(seed: 40 + biome.index, biome: biome, time: _hours[biome.index % _hours.length], features: all),
            kPhone,
            '${biome.name} · ${_hours[biome.index % _hours.length].name} · every feature',
            scale: 0.45,
          ),
      ]);
    }, size: const Size(820, 870));

    testShot('heroes over eight seeds', (tester) async {
      await _sheet(tester, 'scenic_seeds_hero', <Widget>[
        for (var seed = 200; seed < 208; seed++)
          _tile(
            ScenicSpec(seed: seed, biome: ScenicBiome.values[seed % 8], time: _hours[seed % _hours.length], features: _mixFor(seed)),
            _hero,
            _label(ScenicSpec(seed: seed, biome: ScenicBiome.values[seed % 8], time: _hours[seed % _hours.length], features: _mixFor(seed))),
            scale: 0.44,
          ),
      ], spacing: 10);
    }, size: const Size(780, 352));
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
            expect(_holes(rgba), 0, reason: '${biome.name} at $size, parallax $parallax');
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

    testWidgets('extreme and empty boxes paint without error', (tester) async {
      const shapes = <Size>[
        Size(1, 1),
        Size(2, 2),
        Size(0.5, 400),
        Size(10, 400),
        Size(400, 10),
        Size(2000, 300),
        Size(300, 2000),
        Size(3000, 12),
        Size(12, 3000),
      ];
      for (final size in shapes) {
        for (final biome in ScenicBiome.values) {
          for (final time in _hours) {
            _paintOnce(ScenicSpec(seed: 3, biome: biome, time: time), size);
            _paintOnce(
              ScenicSpec(seed: 4, biome: biome, time: time, features: const <ScenicFeature>{...ScenicFeature.values}),
              size,
              phase: 0.6,
              parallax: time.index.isEven ? 1 : -1,
            );
          }
        }
      }
      // Nothing to paint into: the painter returns without building.
      final before = ScenicPainter.debugBuildCount;
      for (final size in const <Size>[Size.zero, Size(0, 50), Size(50, 0), Size.infinite, Size(double.infinity, 50)]) {
        _paintOnce(const ScenicSpec(seed: 1, biome: ScenicBiome.coast), size);
      }
      expect(ScenicPainter.debugBuildCount, before);
    });

    testWidgets('a sweep of seeds and feature mixes paints without error', (tester) async {
      for (var seed = 0; seed < 40; seed++) {
        for (final biome in ScenicBiome.values) {
          final spec = ScenicSpec(seed: seed * 13 + biome.index, biome: biome, time: _hours[(seed + biome.index) % _hours.length], features: _mixFor(seed));
          _paintOnce(spec, _card, phase: seed / 40);
          _paintOnce(spec, seed.isEven ? kPhone : const Size(56, 56), parallax: seed.isEven ? 1 : -1);
        }
      }
    });

    testWidgets('every seed covers the whole frame', (tester) async {
      // Half of all seeds are mirrored and each picks its own foreground, so
      // check more than one, at both ends of the parallax travel.
      for (final biome in ScenicBiome.values) {
        for (var seed = 0; seed < 6; seed++) {
          final size = seed.isEven ? _card : const Size(206, 446);
          final parallax = seed % 3 == 0 ? -1.0 : 1.0;
          final spec = ScenicSpec(seed: 60 + seed, biome: biome, time: _hours[seed % _hours.length], features: _mixFor(seed));
          final rgba = await _pixels(tester, ScenicPainter(spec, parallax: parallax, phase: seed / 6), size);
          expect(_holes(rgba), 0, reason: '${biome.name} seed ${60 + seed} at $size, parallax $parallax');
        }
      }
    });

    testWidgets('any phase lands on the same loop', (tester) async {
      const spec = ScenicSpec(seed: 9, biome: ScenicBiome.coast, time: ScenicTime.night, features: <ScenicFeature>{ScenicFeature.birds, ScenicFeature.mist});
      final base = await _pixels(tester, ScenicPainter(spec, phase: 0.37), _card);
      expect(await _pixels(tester, ScenicPainter(spec, phase: 2.37), _card), equals(base));
      expect(await _pixels(tester, ScenicPainter(spec, phase: -0.63), _card), equals(base));
    });

    testWidgets('a box resized by a pixel or two reuses its scene', (tester) async {
      const spec = ScenicSpec(seed: 6, biome: ScenicBiome.ghats, time: ScenicTime.dawn);
      ScenicPainter.debugClearCache();
      final before = ScenicPainter.debugBuildCount;
      for (final size in const <Size>[Size(372, 210), Size(375, 211), Size(379, 213)]) {
        _paintOnce(spec, size);
      }
      expect(ScenicPainter.debugBuildCount - before, 1);
    });

    testWidgets('the cache forgets old scenes instead of growing', (tester) async {
      ScenicPainter.debugClearCache();
      final start = ScenicPainter.debugBuildCount;
      for (var seed = 0; seed < 200; seed++) {
        _paintOnce(ScenicSpec(seed: seed, biome: ScenicBiome.lakeside), const Size(56, 56));
      }
      expect(ScenicPainter.debugBuildCount - start, 200);
      // The newest is still there; the oldest has been let go.
      _paintOnce(const ScenicSpec(seed: 199, biome: ScenicBiome.lakeside), const Size(56, 56));
      expect(ScenicPainter.debugBuildCount - start, 200);
      _paintOnce(const ScenicSpec(seed: 0, biome: ScenicBiome.lakeside), const Size(56, 56));
      expect(ScenicPainter.debugBuildCount - start, 201);
    });

    testWidgets('takes a card\'s length along a side its parent leaves open', (tester) async {
      const spec = ScenicSpec(seed: 2, biome: ScenicBiome.satpura);
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 300,
              height: 500,
              child: Column(children: <Widget>[ScenicArt(spec: spec)]),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ScenicArt)), const Size(300, 210));
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 500,
              height: 120,
              child: Row(children: <Widget>[ScenicArt(spec: spec)]),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ScenicArt)), const Size(372, 120));
    });

    testWidgets('the loop stops when switched off or hidden', (tester) async {
      const spec = ScenicSpec(seed: 2, biome: ScenicBiome.coast, features: <ScenicFeature>{ScenicFeature.birds});
      Widget art({required bool animate, bool visible = true}) => Directionality(
        textDirection: TextDirection.ltr,
        child: TickerMode(
          enabled: visible,
          child: Center(child: SizedBox(width: 120, height: 80, child: ScenicArt(spec: spec, animate: animate))),
        ),
      );
      await tester.pumpWidget(art(animate: true));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(art(animate: false));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(art(animate: true));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isTrue);
      // An offscreen route mutes its tickers; the loop must not keep frames coming.
      await tester.pumpWidget(art(animate: true, visible: false));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(art(animate: false));
    });
  });
}
