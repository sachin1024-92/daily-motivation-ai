import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of the Satpura country in Madhya Pradesh: the sandstone plateau of
/// Pachmarhi and, at the foot of the range, the marble gorge of the Narmada
/// at Bhedaghat, in catalogue order.
final List<Tour> kSatpuraTours = List<Tour>.unmodifiable(<Tour>[
  _dhoopgarh,
  _chauragarh,
  _pachmarhiLoop,
  _bhedaghat,
]);

const Tour _dhoopgarh = Tour(
  id: 'dhoopgarh',
  name: 'Dhoopgarh sunset trail',
  sport: Sport.hike,
  regionId: 'satpura',
  place: 'Pachmarhi',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 4123,
      roughness: 0.5,
      forest: 0.7,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The Pachmarhi plateau.
        Landform(0.55, 0.55, radius: 0.38, height: 0.35),
        // Dhoopgarh, the highest ground on the plateau, and its shoulders.
        Landform(0.24, 0.3, radius: 0.1, height: 0.8),
        Landform(0.32, 0.2, radius: 0.08, height: 0.4),
        Landform(0.17, 0.38, radius: 0.06, height: 0.25),
        // The escarpment falling away to the west, into the sunset.
        Landform(-0.12, 0.45, radius: 0.2, height: -0.9),
        // The shallow bowl the town sits in.
        Landform(0.8, 0.76, radius: 0.1, height: -0.15),
      ],
    ),
    points: <Offset>[
      Offset(0.8, 0.76),
      Offset(0.643, 0.678),
      Offset(0.548, 0.603),
      Offset(0.518, 0.593),
      Offset(0.507, 0.573),
      Offset(0.513, 0.548),
      Offset(0.493, 0.523),
      Offset(0.418, 0.558),
      Offset(0.383, 0.553),
      Offset(0.232, 0.272),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 9,
    minAlt: 1060,
    maxAlt: 1352,
  ),
  scene: ScenicSpec(
    seed: 41011,
    biome: ScenicBiome.satpura,
    time: ScenicTime.golden,
    features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.birds},
  ),
  summary: 'Sal forest and sandstone to the highest point in Madhya Pradesh',
  description:
      'The way to Dhoopgarh leaves the bungalows of Pachmarhi on a quiet '
      'forest road through sal and teak, where langurs crash through the '
      'canopy and the red earth is often printed with gaur hooves. It rises '
      'gently onto the plateau and rolls along it for a while, then climbs a '
      'last steep shoulder onto bare, wind-scoured sandstone. From the top the '
      'Satpura falls away to the west in ridge after ridge, each a shade bluer '
      'than the last, and when the sun drops behind them the chatter on the '
      'rocks dies away.',
  tips: <String>[
    'The top lies inside the Satpura Tiger Reserve, where entry is '
        'controlled. Ask at the forest office in town whether walkers need a '
        'pass or a guide before you set off.',
    'Carry a torch for the walk down. The forest gets dark quickly after '
        'sunset, and that is when gaur and sloth bear come out to feed.',
    'Winter evenings on the rocks are cold and windy; a warm layer makes the '
        'wait for sunset easier.',
    'There is little water on the way, so fill your bottles in the bazaar.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2, 3],
  highlights: <Highlight>[
    Highlight(
      id: 'dhoopgarh-sunrise-point',
      name: 'Sunrise point',
      kind: HighlightKind.viewpoint,
      at: 0.47,
      blurb:
          'A lookout just below the top, facing back east across the forested '
          'plateau. It is quieter than the sunset rocks and a good place to '
          'get your breath back after the last climb.',
      scene: ScenicSpec(
        seed: 41013,
        biome: ScenicBiome.satpura,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 380,
    ),
    Highlight(
      id: 'dhoopgarh-top',
      name: 'Dhoopgarh top',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'The highest ground in Madhya Pradesh: a broad cap of sandstone '
          'ledges facing west. In season the best ledges fill up long before '
          'sunset, so come early.',
      scene: ScenicSpec(
        seed: 41014,
        biome: ScenicBiome.satpura,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 1680,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.forestRoad: 0.6,
    Surface.trail: 0.3,
    Surface.rocky: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.forestTrack: 0.7,
    WayType.footpath: 0.3,
  },
  rating: 4.6,
  ratingCount: 1240,
  authorId: 'zoya',
);

const Tour _chauragarh = Tour(
  id: 'chauragarh',
  name: 'Chauragarh temple steps',
  sport: Sport.hike,
  regionId: 'satpura',
  place: 'Mahadeo, Pachmarhi',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 4179,
      roughness: 0.5,
      forest: 0.72,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Chauragarh, a steep-sided dome.
        Landform(0.7, 0.27, radius: 0.085, height: 1.2),
        // The shoulder the path follows before the steps.
        Landform(0.6, 0.4, radius: 0.15, height: 0.3),
        // The wooded valley of Mahadeo.
        Landform(0.2, 0.8, radius: 0.16, height: -0.35),
      ],
    ),
    points: <Offset>[
      Offset(0.2, 0.79),
      Offset(0.233, 0.793),
      Offset(0.318, 0.763),
      Offset(0.413, 0.673),
      Offset(0.488, 0.588),
      Offset(0.573, 0.458),
      Offset(0.663, 0.278),
      Offset(0.704, 0.234),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 7.5,
    minAlt: 1000,
    maxAlt: 1326,
  ),
  scene: ScenicSpec(
    seed: 41021,
    biome: ScenicBiome.satpura,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.temple,
      ScenicFeature.hiker,
      ScenicFeature.mist,
    },
  ),
  summary: 'Forest path and steep steps to a hilltop shrine full of tridents',
  description:
      'From the cave temple at Mahadeo the path wanders gently through bamboo '
      'and sal, with temple bells and the whoops of langurs for company. Past '
      'halfway the easy going ends and the steps begin, flight after flight of '
      'them laid up the steep flank of the hill. At the top the shrine of '
      'Chauragarh bristles with iron tridents left by pilgrims, and the green '
      'folds of the Satpura spread out below in every direction.',
  tips: <String>[
    'Around Mahashivratri the steps fill with pilgrims carrying tridents, '
        'some taller than they are. Come on another day unless you want to be '
        'part of the fair.',
    'Monkeys near the top know exactly what a plastic bag means. Keep food '
        'out of sight.',
    'Start early and carry water: the steps are relentless and the shade '
        'thins out higher up.',
    'Gupt Mahadeo, a cleft in the rock near the start, lets in only a few '
        'people at a time. Skip it if you dislike tight spaces.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'chauragarh-mahadeo',
      name: 'Mahadeo cave temple',
      kind: HighlightKind.temple,
      at: 0.0,
      blurb:
          'A long sandstone cave where water drips from the roof into a pool '
          'in front of the lingam. Pilgrims stop here before they set out for '
          'the hill.',
      scene: ScenicSpec(
        seed: 41022,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.temple},
      ),
      saves: 520,
    ),
    Highlight(
      id: 'chauragarh-gupt-mahadeo',
      name: 'Gupt Mahadeo',
      kind: HighlightKind.temple,
      at: 0.03,
      blurb:
          'A cleft in the rock so narrow that only a few people at a time can '
          'squeeze through to the small shrine inside. It lies a short walk '
          'from Mahadeo, where the path begins.',
      scene: ScenicSpec(
        seed: 41023,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 310,
    ),
    Highlight(
      id: 'chauragarh-temple',
      name: 'Chauragarh temple',
      kind: HighlightKind.temple,
      at: 0.5,
      blurb:
          'The hilltop shrine to Shiva, ringed by thousands of tridents of '
          'every size that pilgrims have carried up the steps. The view takes '
          'in the forested plateau and range after range of the Satpura.',
      scene: ScenicSpec(
        seed: 41024,
        biome: ScenicBiome.satpura,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.mist},
      ),
      saves: 990,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.steps: 0.35,
    Surface.rocky: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.65,
    WayType.stairs: 0.35,
  },
  rating: 4.7,
  ratingCount: 640,
  authorId: 'zoya',
);

const Tour _pachmarhiLoop = Tour(
  id: 'pachmarhi-loop',
  name: 'Pachmarhi viewpoints loop',
  sport: Sport.ride,
  regionId: 'satpura',
  place: 'Pachmarhi bazaar',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 4209,
      roughness: 0.4,
      forest: 0.6,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The plateau.
        Landform(0.5, 0.5, radius: 0.36, height: 0.45),
        // Handi Khoh, a deep slot of a ravine cutting into it.
        Landform(0.73, 0.19, radius: 0.03, height: -0.5),
        Landform(0.772, 0.158, radius: 0.03, height: -0.5),
        Landform(0.814, 0.126, radius: 0.03, height: -0.5),
        Landform(0.856, 0.094, radius: 0.03, height: -0.5),
        Landform(0.898, 0.062, radius: 0.03, height: -0.5),
        Landform(0.94, 0.03, radius: 0.03, height: -0.5),
        // The gorge below Priyadarshini Point.
        Landform(0.25, 0.18, radius: 0.04, height: -0.45),
        Landform(0.204, 0.154, radius: 0.04, height: -0.45),
        Landform(0.158, 0.128, radius: 0.04, height: -0.45),
        Landform(0.112, 0.102, radius: 0.04, height: -0.45),
        Landform(0.066, 0.076, radius: 0.04, height: -0.45),
        Landform(0.02, 0.05, radius: 0.04, height: -0.45),
        // Rajendragiri, and the knoll of the Pandav Caves.
        Landform(0.3, 0.7, radius: 0.05, height: 0.12),
        Landform(0.7, 0.62, radius: 0.04, height: 0.08),
      ],
    ),
    points: <Offset>[
      Offset(0.56, 0.6),
      Offset(0.7, 0.62),
      Offset(0.683, 0.443),
      Offset(0.74, 0.42),
      Offset(0.68, 0.24),
      Offset(0.46, 0.2),
      Offset(0.418, 0.088),
      Offset(0.28, 0.24),
      Offset(0.22, 0.44),
      Offset(0.323, 0.538),
      Offset(0.3, 0.66),
      Offset(0.378, 0.723),
    ],
    kind: RouteKind.loop,
    distanceKm: 24,
    minAlt: 1000,
    maxAlt: 1100,
  ),
  scene: ScenicSpec(
    seed: 41031,
    biome: ScenicBiome.satpura,
    time: ScenicTime.day,
    features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.birds},
  ),
  summary: 'A gentle road loop between the viewpoints of the Pachmarhi plateau',
  description:
      'The loop rolls out of the bazaar past cantonment bungalows and old '
      'churches, then onto quiet roads under tall sal. The plateau ends '
      'abruptly on every side, and the ride keeps finding its edges: the '
      'green chasm of Handi Khoh, the long view from Priyadarshini Point, the '
      'garden on Rajendragiri where the town gathers at sunset. The climbs '
      'are short, the air is cool, and outside the holiday weekends most of '
      'the traffic is cows.',
  tips: <String>[
    'Bicycles are for hire in the bazaar. Check the brakes: the roads out to '
        'the viewpoints dip and rise sharply.',
    'Several viewpoint roads run through the tiger reserve, where private '
        'vehicles are restricted. Ask at the forest office which ones are open '
        'to bicycles before you set off.',
    'Gaur graze along the forest roads at dusk. Give them room and never '
        'ride between a mother and her calf.',
    'Time the loop to reach Rajendragiri as the sun goes down, then roll '
        'back to the bazaar for chai.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2, 3],
  highlights: <Highlight>[
    Highlight(
      id: 'pachmarhi-loop-pandav-caves',
      name: 'Pandav Caves',
      kind: HighlightKind.temple,
      at: 0.07,
      blurb:
          'Five small caves cut into a sandstone knoll, which legend gives to '
          'the Pandavas and historians to Buddhist monks. A tidy garden '
          'surrounds them.',
      scene: ScenicSpec(
        seed: 41032,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 460,
    ),
    Highlight(
      id: 'pachmarhi-loop-handi-khoh',
      name: 'Handi Khoh',
      kind: HighlightKind.viewpoint,
      at: 0.3,
      blurb:
          'A ravine with sheer walls that plunge into dense forest, the '
          'steepest on the plateau. From the railing on the rim you hear '
          'water far below but rarely see it.',
      scene: ScenicSpec(
        seed: 41033,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.birds},
      ),
      saves: 610,
    ),
    Highlight(
      id: 'pachmarhi-loop-priyadarshini',
      name: 'Priyadarshini Point',
      kind: HighlightKind.viewpoint,
      at: 0.57,
      blurb:
          'The lookout from which a British officer first saw the plateau, '
          'the sighting that made Pachmarhi a hill station. The view runs over '
          'forested gorges to the far ridges of the Satpura.',
      scene: ScenicSpec(
        seed: 41034,
        biome: ScenicBiome.satpura,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 540,
    ),
    Highlight(
      id: 'pachmarhi-loop-rajendragiri',
      name: 'Rajendragiri',
      kind: HighlightKind.viewpoint,
      at: 0.85,
      blurb:
          'A low hill at the edge of town with a garden, benches and a wide '
          'western sky. The best place on the loop to end the day.',
      scene: ScenicSpec(
        seed: 41035,
        biome: ScenicBiome.satpura,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 420,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 0.85,
    Surface.gravel: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.road: 0.9,
    WayType.forestTrack: 0.1,
  },
  rating: 4.4,
  ratingCount: 180,
  authorId: 'farhan',
);

const Tour _bhedaghat = Tour(
  id: 'bhedaghat',
  name: 'Marble Rocks and Dhuandhar Falls',
  sport: Sport.hike,
  regionId: 'satpura',
  place: 'Bhedaghat, Jabalpur',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 4257,
      roughness: 0.3,
      waterLevel: 0.2,
      forest: 0.35,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Low, open country on either side of the river.
        Landform(0.5, 0.45, radius: 0.7, height: 0.35),
        // The Narmada, cut deep and narrow into the marble.
        Landform(-0.06, 0.64, radius: 0.028, height: -0.75),
        Landform(-0.0149, 0.6342, radius: 0.028, height: -0.75),
        Landform(0.0302, 0.6284, radius: 0.028, height: -0.75),
        Landform(0.0753, 0.6225, radius: 0.028, height: -0.75),
        Landform(0.1204, 0.6167, radius: 0.028, height: -0.75),
        Landform(0.1655, 0.6109, radius: 0.028, height: -0.75),
        Landform(0.2106, 0.6051, radius: 0.028, height: -0.75),
        Landform(0.2556, 0.5985, radius: 0.028, height: -0.75),
        Landform(0.2995, 0.5868, radius: 0.028, height: -0.75),
        Landform(0.3435, 0.5751, radius: 0.028, height: -0.75),
        Landform(0.3874, 0.5634, radius: 0.028, height: -0.75),
        Landform(0.4313, 0.5516, radius: 0.028, height: -0.75),
        Landform(0.4753, 0.5399, radius: 0.028, height: -0.75),
        Landform(0.5192, 0.5282, radius: 0.028, height: -0.75),
        Landform(0.5636, 0.5211, radius: 0.028, height: -0.75),
        Landform(0.6089, 0.5247, radius: 0.028, height: -0.75),
        Landform(0.6542, 0.5283, radius: 0.028, height: -0.75),
        Landform(0.6996, 0.532, radius: 0.028, height: -0.75),
        Landform(0.7449, 0.5356, radius: 0.028, height: -0.75),
        Landform(0.7902, 0.5392, radius: 0.028, height: -0.75),
        Landform(0.8353, 0.5346, radius: 0.028, height: -0.75),
        Landform(0.8802, 0.5277, radius: 0.028, height: -0.75),
        Landform(0.9252, 0.5207, radius: 0.028, height: -0.75),
        Landform(0.9701, 0.5138, radius: 0.028, height: -0.75),
        Landform(1.0151, 0.5069, radius: 0.028, height: -0.75),
        Landform(1.06, 0.5, radius: 0.028, height: -0.75),
        // The hillock of the Chausath Yogini temple.
        Landform(0.3, 0.47, radius: 0.045, height: 0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.185, 0.559),
      Offset(0.228, 0.513),
      Offset(0.301, 0.465),
      Offset(0.363, 0.468),
      Offset(0.393, 0.453),
      Offset(0.433, 0.468),
      Offset(0.468, 0.458),
      Offset(0.56, 0.465),
      Offset(0.643, 0.468),
      Offset(0.814, 0.502),
    ],
    kind: RouteKind.pointToPoint,
    distanceKm: 5,
    minAlt: 370,
    maxAlt: 400,
  ),
  scene: ScenicSpec(
    seed: 41041,
    biome: ScenicBiome.satpura,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.waterfall,
      ScenicFeature.temple,
      ScenicFeature.birds,
    },
  ),
  summary: 'Along the marble gorge of the Narmada to the spray of Dhuandhar',
  description:
      'At Bhedaghat the Narmada squeezes between cliffs of white and grey '
      'marble, polished smooth by the water and veined with green. The walk '
      'climbs from the boat ghat to the ring of weathered goddesses at the '
      'Chausath Yogini temple, then follows village lanes upstream past stalls '
      'of marble trinkets. It ends in the roar of Dhuandhar, where the whole '
      'river pours over a lip of rock in a cloud of white spray that gives '
      'the falls their name.',
  tips: <String>[
    'The gorge is famous by moonlight. Ask at the ghat whether night boats '
        'are running when you visit.',
    'Boats stop for the monsoon, when the river runs high and fast through '
        'the gorge.',
    'The marble near the falls is slick with spray. Stay behind the '
        'railings, however good the photograph looks from the edge.',
    'Hawkers sell marble trinkets all along the lanes; a firm smile works '
        'better than an argument.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2, 3],
  highlights: <Highlight>[
    Highlight(
      id: 'bhedaghat-panchvati-ghat',
      name: 'Panchvati Ghat',
      kind: HighlightKind.viewpoint,
      at: 0.0,
      blurb:
          'The boat ghat at the mouth of the gorge, where rowing boats set off '
          'between the Marble Rocks. The boatmen keep up a running commentary '
          'of jokes and legends all the way.',
      scene: ScenicSpec(
        seed: 41042,
        biome: ScenicBiome.satpura,
        time: ScenicTime.night,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 870,
    ),
    Highlight(
      id: 'bhedaghat-chausath-yogini',
      name: 'Chausath Yogini Temple',
      kind: HighlightKind.temple,
      at: 0.22,
      blurb:
          'A circular cloister of carved goddesses on a hilltop above the '
          'river, reached by a long flight of steps. Many of the figures are '
          'damaged, but the ring of them is still haunting.',
      scene: ScenicSpec(
        seed: 41043,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.temple},
      ),
      saves: 650,
    ),
    Highlight(
      id: 'bhedaghat-dhuandhar',
      name: 'Dhuandhar Falls',
      kind: HighlightKind.waterfall,
      at: 1.0,
      blurb:
          'The Narmada plunges over a broad ledge in a roar of white water '
          'and drifting spray. A ropeway crosses the gorge beside the falls '
          'for a view from above.',
      scene: ScenicSpec(
        seed: 41045,
        biome: ScenicBiome.satpura,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.mist},
      ),
      saves: 2150,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 0.45,
    Surface.trail: 0.2,
    Surface.rocky: 0.2,
    Surface.steps: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.road: 0.45,
    WayType.footpath: 0.4,
    WayType.stairs: 0.15,
  },
  rating: 4.6,
  ratingCount: 1530,
  authorId: 'farhan',
);
