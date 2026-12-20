import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/widgets/scenic.dart';

import '../support/shots.dart';

const Size _card = Size(372, 210);

/// One labelled picture. [scale] shrinks the tile on the sheet without
/// changing the size the art is composed for.
Widget _tile(ScenicSpec spec, Size size, String label, {double scale = 1, bool animate = false}) {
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
            child: SizedBox.fromSize(
              size: size,
              child: ScenicArt(spec: spec, animate: animate),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          label,
          style: const TextStyle(fontFamily: 'Figtree', fontSize: 10, color: Color(0xFF5F584E)),
        ),
      ),
    ],
  );
}

Future<void> _sheet(WidgetTester tester, String name, List<Widget> tiles) async {
  await pumpBare(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: 12, runSpacing: 8, children: tiles),
      ),
    ),
  );
  await settle(tester, 100);
  await shot(tester, name);
}

void main() {
  for (final biome in ScenicBiome.values) {
    testShot('scenic ${biome.name} at every hour', (tester) async {
      await _sheet(tester, 'scenic_b_${biome.name}', <Widget>[
        for (final time in ScenicTime.values)
          _tile(ScenicSpec(seed: 7 + biome.index, biome: biome, time: time), _card, '${biome.name} · ${time.name}'),
        _tile(ScenicSpec(seed: 31 + biome.index, biome: biome), _card, '${biome.name} · day · another seed'),
      ]);
    }, size: const Size(780, 740));
  }

  testShot('scenic features', (tester) async {
    const sets = <String, Set<ScenicFeature>>{
      'hiker + pines': <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.pines},
      'cyclist + birds': <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.birds},
      'fort + temple': <ScenicFeature>{ScenicFeature.fort, ScenicFeature.temple},
      'stupa + prayerFlags': <ScenicFeature>{ScenicFeature.stupa, ScenicFeature.prayerFlags},
      'waterfall + lake + mist': <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.lake, ScenicFeature.mist},
      'tents + palms + hiker': <ScenicFeature>{ScenicFeature.tents, ScenicFeature.palms, ScenicFeature.hiker},
    };
    await _sheet(tester, 'scenic_features', <Widget>[
      for (final entry in sets.entries)
        _tile(ScenicSpec(seed: 3, biome: ScenicBiome.himalaya, features: entry.value), _card, entry.key),
    ]);
  }, size: const Size(780, 740));

  testShot('scenic tall full size', (tester) async {
    await _sheet(tester, 'scenic_tall_full', <Widget>[
      _tile(
        const ScenicSpec(
          seed: 3,
          biome: ScenicBiome.himalaya,
          time: ScenicTime.dawn,
          features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.pines, ScenicFeature.birds},
        ),
        kPhone,
        'himalaya · dawn · 412 x 892',
      ),
      _tile(
        const ScenicSpec(
          seed: 12,
          biome: ScenicBiome.himalaya,
          time: ScenicTime.night,
          features: <ScenicFeature>{ScenicFeature.tents, ScenicFeature.stupa, ScenicFeature.prayerFlags},
        ),
        kPhone,
        'himalaya · night · 412 x 892',
      ),
    ]);
  }, size: const Size(860, 930));

  testShot('scenic small sizes', (tester) async {
    const spec = ScenicSpec(seed: 3, biome: ScenicBiome.himalaya, features: <ScenicFeature>{ScenicFeature.hiker});
    await _sheet(tester, 'scenic_small', <Widget>[
      for (final time in ScenicTime.values)
        for (final side in <double>[56, 72, 96])
          _tile(spec.copyWith(time: time), Size.square(side), '$side'),
      _tile(spec, const Size(412, 320), 'hero 412 x 320'),
      _tile(spec.copyWith(time: ScenicTime.golden), const Size(320, 320), 'square 320'),
    ]);
  }, size: const Size(780, 740));
}
