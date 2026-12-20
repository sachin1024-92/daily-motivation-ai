import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of Ladakh, the high desert around Leh, in catalogue order.
final List<Tour> kLadakhTours = List<Tour>.unmodifiable(<Tour>[
  _khardungLa,
  _lehHeritageWalk,
]);

const Tour _khardungLa = Tour(
  id: 'khardung-la',
  name: 'Leh to Khardung La',
  sport: Sport.ride,
  regionId: 'ladakh',
  place: 'Leh',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2311,
      roughness: 0.55,
      forest: 0.03,
      snowline: 2.6,
      look: TerrainLook.dry,
      landforms: <Landform>[
        // The Ladakh range, rising all the way from Leh to the pass.
        Landform(0.5, -0.3, radius: 0.6, height: 3.0),
        // The Indus valley below the town.
        Landform(0.5, 1.3, radius: 0.6, height: -3.0),
        // Snowy peaks on either side of the pass.
        Landform(0.24, 0.05, radius: 0.12, height: 1.4),
        Landform(0.86, 0.07, radius: 0.12, height: 1.4),
      ],
    ),
    points: <Offset>[
      Offset(0.36, 0.88),
      Offset(0.52, 0.83),
      Offset(0.66, 0.77),
      Offset(0.7, 0.71),
      Offset(0.56, 0.66),
      Offset(0.4, 0.61),
      Offset(0.3, 0.55),
      Offset(0.36, 0.49),
      Offset(0.52, 0.45),
      Offset(0.66, 0.4),
      Offset(0.6, 0.33),
      Offset(0.46, 0.28),
      Offset(0.47, 0.2),
      Offset(0.55, 0.13),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 78,
    minAlt: 3500,
    maxAlt: 5359,
  ),
  scene: ScenicSpec(
    seed: 23011,
    biome: ScenicBiome.desert,
    time: ScenicTime.day,
    features: <ScenicFeature>{ScenicFeature.prayerFlags, ScenicFeature.cyclist},
  ),
  summary: 'The big climb out of Leh to a high pass on the road to Nubra',
  description:
      'The road leaves the top of Leh and climbs in long loops above the '
      'town, with the green strip of the Indus and the Stok range opening '
      'out behind you. Beyond the check post at South Pullu the air '
      'thins, the surface turns to broken stone in places and every hairpin '
      'feels slower than the last. At the top prayer flags snap over the '
      'pass, army trucks grind by, and the chai at the canteen tastes better '
      'than anywhere else in Ladakh.',
  tips: <String>[
    'Spend at least two days in Leh before you ride. The thin air makes the '
        'top half far harder than the gradient suggests.',
    'Papers are checked at South Pullu. Ask in Leh the day before what the '
        'current rules need, and carry ID.',
    'Carry a windproof and gloves for the descent: it is cold at the top '
        'even in summer, and the way down is long.',
    'Set off early, ahead of the convoys and the afternoon wind.',
  ],
  bestMonths: <int>[6, 7, 8, 9],
  highlights: <Highlight>[
    Highlight(
      id: 'khardung-la-indus-view',
      name: 'Indus valley view',
      kind: HighlightKind.viewpoint,
      at: 0.1,
      blurb:
          'From the loops above Leh the town drops away and the green strip '
          'of the Indus runs below the Stok range, snow-capped well into '
          'summer.',
      scene: ScenicSpec(
        seed: 23012,
        biome: ScenicBiome.desert,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.stupa},
      ),
      saves: 690,
    ),
    Highlight(
      id: 'khardung-la-south-pullu',
      name: 'South Pullu',
      kind: HighlightKind.cafe,
      at: 0.31,
      blurb:
          'The check post where papers are inspected, with a few dhabas for '
          'tea and Maggi before the roughest part of the climb.',
      scene: ScenicSpec(
        seed: 23013,
        biome: ScenicBiome.desert,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.prayerFlags},
      ),
      saves: 310,
    ),
    Highlight(
      id: 'khardung-la-top',
      name: 'Khardung La top',
      kind: HighlightKind.pass,
      at: 0.5,
      blurb:
          'Prayer flags, a signboard everyone photographs and a canteen with '
          'hot chai. Snow lingers on the slopes around the pass well into '
          'summer.',
      scene: ScenicSpec(
        seed: 23014,
        biome: ScenicBiome.desert,
        time: ScenicTime.day,
        features: <ScenicFeature>{
          ScenicFeature.prayerFlags,
          ScenicFeature.cyclist,
        },
      ),
      saves: 2350,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 0.75, Surface.gravel: 0.25},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.7,
  ratingCount: 640,
  authorId: 'tenzin',
);

const Tour _lehHeritageWalk = Tour(
  id: 'leh-heritage-walk',
  name: 'Shanti Stupa and Leh Palace loop',
  sport: Sport.hike,
  regionId: 'ladakh',
  place: 'Leh bazaar',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2302,
      roughness: 0.2,
      forest: 0.1,
      look: TerrainLook.dry,
      landforms: <Landform>[
        // The foot of the Ladakh range behind the town.
        Landform(0.5, -0.35, radius: 0.45, height: 0.5),
        // The town slopes down towards the Indus.
        Landform(0.5, 1.3, radius: 0.45, height: -0.5),
        // The ridge Shanti Stupa stands on.
        Landform(0.19, 0.43, radius: 0.065, height: 0.6),
        // Namgyal hill, with the palace on its southern flank.
        Landform(0.72, 0.28, radius: 0.075, height: 0.65),
        // The fields of Changspa between the two.
        Landform(0.43, 0.36, radius: 0.09, height: -0.2),
      ],
    ),
    points: <Offset>[
      Offset(0.58, 0.82),
      Offset(0.44, 0.76),
      Offset(0.31, 0.67),
      Offset(0.24, 0.56),
      Offset(0.2, 0.45),
      Offset(0.28, 0.35),
      Offset(0.42, 0.31),
      Offset(0.56, 0.3),
      Offset(0.67, 0.36),
      Offset(0.7, 0.5),
      Offset(0.66, 0.66),
    ],
    kind: RouteKind.loop,
    distanceKm: 7,
    minAlt: 3500,
    maxAlt: 3650,
  ),
  scene: ScenicSpec(
    seed: 23021,
    biome: ScenicBiome.desert,
    time: ScenicTime.golden,
    features: <ScenicFeature>{ScenicFeature.stupa, ScenicFeature.prayerFlags},
  ),
  summary: 'Old Leh on foot: up to the white stupa, then the palace above town',
  description:
      'The walk starts in the bustle of the main bazaar and wanders out along '
      'Changspa road, past willow-lined fields, guest houses and bakeries, to '
      'the long flight of steps up to Shanti Stupa. From the white dome the '
      'whole town spreads below, with the Stok range across the Indus valley. '
      'The way back climbs through the lanes of the old town, where mud-brick '
      'houses lean on each other, to the weathered walls of Leh Palace, then '
      'drops straight down to the bazaar.',
  tips: <String>[
    'Take it slowly in your first days in Leh: even this short climb leaves '
        'new arrivals breathless.',
    'The stupa is loveliest at sunset, when the steps are busiest. Go at '
        'sunrise for quiet.',
    'The palace charges an entry fee and keeps opening hours; the lanes of '
        'the old town below are free to wander.',
    'Carry water and a hat. The sun is fierce in the thin, dry air.',
  ],
  bestMonths: <int>[5, 6, 7, 8, 9, 10],
  highlights: <Highlight>[
    Highlight(
      id: 'leh-heritage-walk-changspa',
      name: 'Changspa road',
      kind: HighlightKind.village,
      at: 0.12,
      blurb:
          'A lane of guest houses, bakeries and willow-shaded barley fields '
          'leading out of town towards the stupa.',
      scene: ScenicSpec(
        seed: 23022,
        biome: ScenicBiome.desert,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.prayerFlags},
      ),
      saves: 280,
    ),
    Highlight(
      id: 'leh-heritage-walk-shanti-stupa',
      name: 'Shanti Stupa',
      kind: HighlightKind.temple,
      at: 0.36,
      blurb:
          'A white domed stupa on the ridge above Changspa, built by Japanese '
          'monks with the people of Leh and reached by a long flight of steps. '
          'The view from the top is the best in town.',
      scene: ScenicSpec(
        seed: 23023,
        biome: ScenicBiome.desert,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.stupa},
      ),
      saves: 1630,
    ),
    Highlight(
      id: 'leh-heritage-walk-palace',
      name: 'Leh Palace',
      kind: HighlightKind.fort,
      at: 0.68,
      blurb:
          'The old royal palace of Ladakh, a tall stack of mud brick and '
          'timber on the ridge above the old town. Climb to the roof for the '
          'view.',
      scene: ScenicSpec(
        seed: 23033,
        biome: ScenicBiome.desert,
        time: ScenicTime.golden,
        features: <ScenicFeature>{
          ScenicFeature.fort,
          ScenicFeature.prayerFlags,
        },
      ),
      saves: 1240,
    ),
    Highlight(
      id: 'leh-heritage-walk-old-town',
      name: 'Old town',
      kind: HighlightKind.village,
      at: 0.82,
      blurb:
          'A warren of narrow lanes and mud-brick houses below the palace, '
          'some carefully restored, others still leaning on their neighbours.',
      scene: ScenicSpec(
        seed: 23025,
        biome: ScenicBiome.desert,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.stupa},
      ),
      saves: 470,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 0.45,
    Surface.trail: 0.25,
    Surface.steps: 0.15,
    Surface.rocky: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.road: 0.4,
    WayType.footpath: 0.45,
    WayType.stairs: 0.15,
  },
  rating: 4.6,
  ratingCount: 520,
  authorId: 'tenzin',
);
