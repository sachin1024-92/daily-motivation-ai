import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of the Dhauladhar, the granite range above Dharamshala and Bir in
/// Himachal Pradesh, in catalogue order.
final List<Tour> kDhauladharTours = List<Tour>.unmodifiable(<Tour>[
  _triund,
  _birBilling,
]);

const Tour _triund = Tour(
  id: 'triund',
  name: 'Triund Ridge',
  sport: Sport.hike,
  regionId: 'dhauladhar',
  place: 'Gallu Devi temple, McLeod Ganj',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2121,
      roughness: 0.5,
      forest: 0.6,
      snowline: 3.0,
      look: TerrainLook.alpine,
      landforms: <Landform>[
        // The Dhauladhar wall along the north edge.
        Landform(0.1, -0.12, radius: 0.2, height: 3.3),
        Landform(0.48, -0.14, radius: 0.22, height: 3.75),
        Landform(0.88, -0.1, radius: 0.2, height: 3.45),
        // The Triund ridge, running east to west below the wall.
        Landform(0.48, 0.3, radius: 0.07, height: 0.68),
        Landform(0.6, 0.28, radius: 0.07, height: 0.82),
        Landform(0.72, 0.25, radius: 0.08, height: 0.75),
        // The gully between the ridge and the wall.
        Landform(0.52, 0.16, radius: 0.07, height: -0.6),
        // The drop to the Kangra valley.
        Landform(0.0, 1.05, radius: 0.3, height: -0.9),
      ],
    ),
    points: <Offset>[
      Offset(0.17, 0.87),
      Offset(0.24, 0.77),
      Offset(0.33, 0.7),
      Offset(0.4, 0.63),
      Offset(0.37, 0.53),
      Offset(0.33, 0.45),
      Offset(0.38, 0.36),
      Offset(0.45, 0.31),
      Offset(0.53, 0.27),
      Offset(0.61, 0.255),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 12,
    minAlt: 2130,
    maxAlt: 2850,
  ),
  scene: ScenicSpec(
    seed: 21011,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.pines,
      ScenicFeature.hiker,
      ScenicFeature.birds,
    },
  ),
  summary: 'Oak woods and switchbacks to a grassy crest under the Dhauladhar',
  description:
      'The path leaves the Gallu Devi shrine above Dharamkot and climbs '
      'through oak and rhododendron, past tin-roofed chai shacks where mules '
      'wait in the shade. Beyond Magic View the forest steepens into a long '
      'run of stony switchbacks, then opens all at once onto a broad crest of '
      'grass. Across a deep gully the granite wall of the Dhauladhar fills '
      'the sky, and behind you the Kangra valley fades into haze.',
  tips: <String>[
    'Start early: cloud often boils up from the valley by midday and hides '
        'the range.',
    'Chai, water and Maggi are sold all the way up, at prices that climb '
        'with the trail. Carry a bottle you can refill.',
    'Night stays on the ridge are controlled by the forest department and '
        'have been banned at times; check before you pack a tent.',
    'After rain the stones on the upper switchbacks turn slick. Shoes with '
        'grip matter more than speed.',
  ],
  bestMonths: <int>[3, 4, 5, 9, 10, 11],
  highlights: <Highlight>[
    Highlight(
      id: 'triund-gallu-devi',
      name: 'Gallu Devi temple',
      kind: HighlightKind.temple,
      at: 0.0,
      blurb:
          'A small shrine at the top of Dharamkot where the lane runs out and '
          'the forest trail begins, with a first long look down over McLeod '
          'Ganj.',
      scene: ScenicSpec(
        seed: 21012,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.pines},
      ),
      saves: 210,
    ),
    Highlight(
      id: 'triund-magic-view',
      name: 'Magic View Cafe',
      kind: HighlightKind.cafe,
      at: 0.3,
      blurb:
          'A tin-roofed cafe on a bend of the trail, about where the easy '
          'going ends. Sit outside with a chai and look out over the Kangra '
          'valley before the steep part.',
      scene: ScenicSpec(
        seed: 21013,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.pines, ScenicFeature.mist},
      ),
      saves: 640,
    ),
    Highlight(
      id: 'triund-top',
      name: 'Triund top',
      kind: HighlightKind.viewpoint,
      at: 0.5,
      blurb:
          'A long, open ridge of grass at the foot of the range. At dusk the '
          'granite across the gully turns pink and the lights of the Kangra '
          'valley come on behind you.',
      scene: ScenicSpec(
        seed: 21014,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.tents},
      ),
      saves: 2410,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.rocky: 0.4,
    Surface.steps: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.85,
    WayType.footpath: 0.15,
  },
  rating: 4.6,
  ratingCount: 2840,
  authorId: 'dev',
);

const Tour _birBilling = Tour(
  id: 'bir-billing-climb',
  name: 'Bir to Billing',
  sport: Sport.ride,
  regionId: 'dhauladhar',
  place: 'Bir',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2102,
      roughness: 0.35,
      forest: 0.65,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The forested ridge Billing sits on, and the range behind it.
        Landform(0.3, 0.08, radius: 0.2, height: 0.8),
        Landform(0.6, 0.12, radius: 0.2, height: 0.9),
        Landform(0.9, 0.08, radius: 0.2, height: 0.8),
        // The open valley around Bir.
        Landform(0.45, 1.1, radius: 0.35, height: -0.45),
      ],
    ),
    points: <Offset>[
      Offset(0.42, 0.86),
      Offset(0.56, 0.8),
      Offset(0.67, 0.72),
      Offset(0.58, 0.62),
      Offset(0.44, 0.58),
      Offset(0.36, 0.52),
      Offset(0.42, 0.45),
      Offset(0.56, 0.42),
      Offset(0.66, 0.38),
      Offset(0.56, 0.32),
      Offset(0.46, 0.28),
      Offset(0.5, 0.22),
      Offset(0.58, 0.2),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 28,
    minAlt: 1400,
    maxAlt: 2400,
  ),
  scene: ScenicSpec(
    seed: 21021,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.day,
    features: <ScenicFeature>{
      ScenicFeature.pines,
      ScenicFeature.cyclist,
      ScenicFeature.birds,
    },
  ),
  summary:
      'A long road climb from the Tibetan colony to the paragliding launch',
  description:
      'The ride starts among the prayer flags and monasteries of the Tibetan '
      'colony at Bir, then leaves the tea gardens for a narrow road that '
      'switchbacks up through chir pine. Higher up the pines give way to oak '
      'and rhododendron, the air cools and the bends tighten. At the top is '
      'Billing, a tilted meadow where paragliders lay out their wings with '
      'the whole Kangra valley below.',
  tips: <String>[
    'Ride up early. By late morning the road fills with taxis ferrying '
        'pilots and passengers to the launch.',
    'Fill your bottles in Bir; there is little water on the way up until the '
        'tea stalls at Billing.',
    'Check your brakes before the descent: the bends are steep and the '
        'surface is broken in places.',
    'The monsoon brings slips on the road and a pause in flying; spring and '
        'autumn are the seasons.',
  ],
  bestMonths: <int>[3, 4, 5, 10, 11],
  highlights: <Highlight>[
    Highlight(
      id: 'bir-billing-climb-chokling',
      name: 'Chokling Monastery',
      kind: HighlightKind.temple,
      at: 0.01,
      blurb:
          'The big monastery of the Tibetan colony at Bir, bright with prayer '
          'flags. Morning prayers drift over the lanes as you roll out.',
      scene: ScenicSpec(
        seed: 21022,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{
          ScenicFeature.stupa,
          ScenicFeature.prayerFlags,
        },
      ),
      saves: 520,
    ),
    Highlight(
      id: 'bir-billing-climb-pines',
      name: 'Chir pine forest',
      kind: HighlightKind.forest,
      at: 0.16,
      blurb:
          'The lower bends wind through open stands of chir pine, needles '
          'thick on the verge and resin in the warm air.',
      scene: ScenicSpec(
        seed: 21023,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.pines},
      ),
      saves: 180,
    ),
    Highlight(
      id: 'bir-billing-climb-launch',
      name: 'Billing launch',
      kind: HighlightKind.viewpoint,
      at: 0.5,
      blurb:
          'A sloping meadow on the ridge where pilots run off the edge over '
          'the Kangra valley. On a good afternoon the air below is full of '
          'wings.',
      scene: ScenicSpec(
        seed: 21024,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.birds, ScenicFeature.pines},
      ),
      saves: 1850,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 0.85, Surface.gravel: 0.15},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.5,
  ratingCount: 410,
  authorId: 'dev',
);
