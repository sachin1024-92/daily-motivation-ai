import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of the Western Ghats in Karnataka, Kerala and Tamil Nadu: the grass
/// ridges of Kudremukh, the forest climb to Kumara Parvatha, Chembra in
/// Wayanad and the tea roads of the Nilgiris, in catalogue order.
final List<Tour> kWesternGhatsTours = List<Tour>.unmodifiable(<Tour>[
  _kudremukh,
  _kumaraParvatha,
  _chembra,
  _coonoorKotagiri,
]);

const Tour _kudremukh = Tour(
  id: 'kudremukh',
  name: 'Kudremukh Peak',
  sport: Sport.hike,
  regionId: 'western-ghats',
  place: 'Mullodi',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 5138,
      roughness: 0.55,
      forest: 0.4,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Kudremukh, at the head of the grass.
        Landform(0.27, 0.21, radius: 0.13, height: 1.3),
        // The sheer western face, falling away towards the coast.
        Landform(0.02, 0.1, radius: 0.12, height: -0.6),
        // Rolling grass ridges on the way.
        Landform(0.45, 0.45, radius: 0.1, height: 0.35),
        Landform(0.62, 0.62, radius: 0.1, height: 0.25),
        // The valley of Mullodi.
        Landform(0.84, 0.84, radius: 0.15, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.83, 0.84),
      Offset(0.878, 0.743),
      Offset(0.858, 0.723),
      Offset(0.478, 0.718),
      Offset(0.418, 0.628),
      Offset(0.443, 0.608),
      Offset(0.403, 0.533),
      Offset(0.423, 0.488),
      Offset(0.373, 0.433),
      Offset(0.297, 0.175),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 18,
    minAlt: 1150,
    maxAlt: 1894,
  ),
  scene: ScenicSpec(
    seed: 51011,
    biome: ScenicBiome.ghats,
    time: ScenicTime.golden,
    features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.hiker},
  ),
  summary: 'Rolling grass ridges and shola woods to the horse-faced peak',
  description:
      'From the hamlet of Mullodi the trail wades a string of cold streams '
      'and climbs into a sea of grass, folded into ridge after ridge with '
      'dark shola woods tucked into every crease. It rolls for a long time '
      'before it rises in earnest, past the lone tree where everyone stops '
      'for a rest, and the last pull to the top is steep and unrelenting. On '
      'a clear day the view runs out over the coastal plain; just as often '
      'cloud boils up the western face and the hills appear and vanish around '
      'you.',
  tips: <String>[
    'A permit and a forest guide are compulsory, and numbers are capped each '
        'day. Book through the forest department before you travel.',
    'Camping is not allowed in the national park, so the whole trek is done '
        'in a day. Start at first light.',
    'Leeches thrive in the grass after rain. Long socks and a pinch of salt '
        'help.',
    'The last stretch of road to Mullodi is rough, and most people come in '
        'by local jeep.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'kudremukh-mullodi',
      name: 'Mullodi',
      kind: HighlightKind.village,
      at: 0.0,
      blurb:
          'A handful of farmhouses at the edge of the national park, where '
          'trekkers meet their guides and homestays serve breakfast before '
          'the walk.',
      scene: ScenicSpec(
        seed: 51012,
        biome: ScenicBiome.ghats,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 260,
    ),
    Highlight(
      id: 'kudremukh-ontimara',
      name: 'Ontimara',
      kind: HighlightKind.viewpoint,
      at: 0.18,
      blurb:
          'Onti mara means lone tree in Kannada, and this one stands by '
          'itself on an open shoulder of grass. It is the usual first rest, '
          'with the summit still far off across the ridges.',
      scene: ScenicSpec(
        seed: 51013,
        biome: ScenicBiome.ghats,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 720,
    ),
    Highlight(
      id: 'kudremukh-summit',
      name: 'Kudremukh summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A rounded crown of grass above a sheer western face. Seen from the '
          'side, that profile gives the mountain its name, the horse face.',
      scene: ScenicSpec(
        seed: 51014,
        biome: ScenicBiome.ghats,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 1940,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.55,
    Surface.grass: 0.3,
    Surface.rocky: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.9,
    WayType.forestTrack: 0.1,
  },
  rating: 4.8,
  ratingCount: 1870,
  authorId: 'ananya',
);

const Tour _kumaraParvatha = Tour(
  id: 'kumara-parvatha',
  name: 'Kumara Parvatha',
  sport: Sport.hike,
  regionId: 'western-ghats',
  place: 'Kukke Subramanya',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 5174,
      roughness: 0.6,
      forest: 0.75,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The massif, rising high above the plain.
        Landform(0.72, 0.24, radius: 0.3, height: 1.4),
        // Kumara Parvatha, and Shesha Parvatha before it, with a forested
        // dip between the two tops.
        Landform(0.8, 0.15, radius: 0.06, height: 0.3),
        Landform(0.66, 0.23, radius: 0.05, height: 0.22),
        Landform(0.73, 0.19, radius: 0.03, height: -0.12),
        // The plain around Kukke Subramanya.
        Landform(0.12, 0.88, radius: 0.3, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.14, 0.86),
      Offset(0.213, 0.763),
      Offset(0.318, 0.693),
      Offset(0.433, 0.488),
      Offset(0.533, 0.368),
      Offset(0.613, 0.233),
      Offset(0.66, 0.24),
      Offset(0.768, 0.268),
      Offset(0.792, 0.166),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 22,
    minAlt: 130,
    maxAlt: 1712,
  ),
  scene: ScenicSpec(
    seed: 51021,
    biome: ScenicBiome.ghats,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.mist,
      ScenicFeature.hiker,
      ScenicFeature.birds,
    },
  ),
  summary: 'Rainforest, grassland and two summits above Kukke Subramanya',
  description:
      'The trail leaves the temple town of Kukke Subramanya and climbs into '
      'tall evergreen forest, steep, root-bound and loud with cicadas. It '
      'breaks out onto grass at Girigadde, where a family house feeds '
      'trekkers, with the rocky crest of Shesha Parvatha standing ahead. '
      'Beyond it the path drops into a pocket of forest and claws up a band of '
      'rock onto Kumara Parvatha, with the forests of the Ghats rolling away '
      'on every side.',
  tips: <String>[
    'The trail is closed through the monsoon, and the forest department caps '
        'the numbers each day. Book ahead and carry the confirmation.',
    'Bhattara Mane is the only place for a meal on the climb; fill every '
        'bottle there before going higher.',
    'Leave Kukke at first light and agree on a time to turn back, summit or '
        'no summit. The forest is slow going in the dark.',
    'The forest section is humid and full of leeches after rain. Wear long '
        'socks and carry salt.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'kumara-parvatha-kukke',
      name: 'Kukke Subramanya temple',
      kind: HighlightKind.temple,
      at: 0.0,
      blurb:
          'The great temple of the serpent god at the foot of the hills. '
          'Trekkers set off from the lanes behind it in the dark, as the '
          'first pilgrims arrive.',
      scene: ScenicSpec(
        seed: 51022,
        biome: ScenicBiome.ghats,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.mist},
      ),
      saves: 690,
    ),
    Highlight(
      id: 'kumara-parvatha-bhattara-mane',
      name: 'Bhattara Mane',
      kind: HighlightKind.cafe,
      at: 0.27,
      blurb:
          'A farmhouse at Girigadde where a family has fed trekkers for '
          'years, with rice, sambar and buttermilk at long tables. The forest '
          'check post where trekkers sign in is close by.',
      scene: ScenicSpec(
        seed: 51023,
        biome: ScenicBiome.ghats,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 1150,
    ),
    Highlight(
      id: 'kumara-parvatha-shesha',
      name: 'Shesha Parvatha',
      kind: HighlightKind.summit,
      at: 0.4,
      blurb:
          'An exposed rocky crest where the trail tops out before the final '
          'summit, with sheer drops on one side. Most people rest here before '
          'the steep descent into the last patch of forest.',
      scene: ScenicSpec(
        seed: 51024,
        biome: ScenicBiome.ghats,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 830,
    ),
    Highlight(
      id: 'kumara-parvatha-summit',
      name: 'Kumara Parvatha summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A crown of rock and stunted forest high above the plains. On a '
          'clear morning the ridges of the Ghats run to every horizon.',
      scene: ScenicSpec(
        seed: 51025,
        biome: ScenicBiome.ghats,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 1720,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.rocky: 0.3,
    Surface.grass: 0.2,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.95,
    WayType.road: 0.05,
  },
  rating: 4.8,
  ratingCount: 1590,
  authorId: 'ananya',
);

const Tour _chembra = Tour(
  id: 'chembra',
  name: 'Chembra heart lake trail',
  sport: Sport.hike,
  regionId: 'western-ghats',
  place: 'Meppadi, Wayanad',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 5205,
      roughness: 0.5,
      forest: 0.45,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Chembra peak, beyond the end of the trail.
        Landform(0.84, 0.12, radius: 0.18, height: 1.2),
        // The grassy shoulder that holds the lake.
        Landform(0.6, 0.33, radius: 0.08, height: 0.4),
        // The tea estates above Meppadi.
        Landform(0.15, 0.85, radius: 0.22, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.17, 0.84),
      Offset(0.218, 0.878),
      Offset(0.298, 0.863),
      Offset(0.313, 0.838),
      Offset(0.403, 0.768),
      Offset(0.538, 0.493),
      Offset(0.563, 0.408),
      Offset(0.613, 0.303),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 7,
    minAlt: 1150,
    maxAlt: 1700,
  ),
  scene: ScenicSpec(
    seed: 51031,
    biome: ScenicBiome.ghats,
    time: ScenicTime.day,
    features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.hiker},
  ),
  summary: 'Tea gardens and steep grass to a heart-shaped lake in Wayanad',
  description:
      'The walk begins among the tea bushes above Meppadi, follows an estate '
      'track to the old watchtower and then heads straight up the grassy '
      'shoulder of Chembra. The slope is steep and open, the grass taller '
      'than you in places, and the wind carries the smell of eucalyptus up '
      'from the estates. The path ends at a small lake in a fold of the hill, '
      'its outline a near perfect heart, with the green of Wayanad spread out '
      'behind you.',
  tips: <String>[
    'Permits and guides come from the forest office at the start, and only '
        'a set number of walkers go up each day. Be there in the morning.',
    'The summit beyond the lake is closed to visitors, so the lake is the '
        'end of the walk.',
    'Wear shoes with grip: the grass is slick after rain, and the way down '
        'is harder on the knees than the way up.',
    'Carry your plastic back down. The forest staff are strict about litter, '
        'and rightly so.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'chembra-watchtower',
      name: 'Chembra watchtower',
      kind: HighlightKind.viewpoint,
      at: 0.13,
      blurb:
          'A forest watchtower above the last of the tea, where the estate '
          'track gives way to open grass and the real climb begins. The view '
          'already reaches across the estates to the hills around Meppadi.',
      scene: ScenicSpec(
        seed: 51032,
        biome: ScenicBiome.ghats,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 340,
    ),
    Highlight(
      id: 'chembra-heart-lake',
      name: 'Heart lake',
      kind: HighlightKind.lake,
      at: 0.5,
      blurb:
          'A small pool in a hollow of the grass, which locals call Hridaya '
          'Saras for its shape. It is said never to dry up, even at the end '
          'of the dry season.',
      scene: ScenicSpec(
        seed: 51033,
        biome: ScenicBiome.ghats,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.lake},
      ),
      saves: 1460,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.45,
    Surface.grass: 0.3,
    Surface.forestRoad: 0.25,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.75,
    WayType.forestTrack: 0.25,
  },
  rating: 4.5,
  ratingCount: 930,
  authorId: 'nisha',
);

const Tour _coonoorKotagiri = Tour(
  id: 'coonoor-kotagiri',
  name: 'Coonoor to Kotagiri tea road',
  sport: Sport.ride,
  regionId: 'western-ghats',
  place: 'Coonoor',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 5257,
      roughness: 0.5,
      forest: 0.35,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The bowl Coonoor sits in.
        Landform(0.14, 0.62, radius: 0.12, height: -0.15),
        // The tea ridge between the towns.
        Landform(0.36, 0.42, radius: 0.12, height: 0.4),
        // The valley on the Kotagiri side.
        Landform(0.6, 0.62, radius: 0.12, height: -0.25),
        // The shelf Kotagiri stands on.
        Landform(0.88, 0.36, radius: 0.1, height: -0.05),
      ],
    ),
    points: <Offset>[
      Offset(0.12, 0.62),
      Offset(0.253, 0.483),
      Offset(0.36, 0.42),
      Offset(0.443, 0.498),
      Offset(0.523, 0.538),
      Offset(0.6, 0.6),
      Offset(0.673, 0.373),
      Offset(0.728, 0.413),
      Offset(0.773, 0.418),
      Offset(0.86, 0.37),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 42,
    minAlt: 1750,
    maxAlt: 2000,
  ),
  scene: ScenicSpec(
    seed: 51041,
    biome: ScenicBiome.ghats,
    time: ScenicTime.day,
    features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.mist},
  ),
  summary: 'Tea, mist and tight bends between two quiet Nilgiri towns',
  description:
      "Out of Coonoor the road climbs past Sim's Park in the upper town and "
      'soon loses itself in tea, whole hillsides combed into rows with the '
      "pickers' baskets moving slowly along them. It dips through Badaga "
      'villages of brightly painted houses and swings around valleys filled '
      'with shola and eucalyptus, cool and resinous even at midday. Kotagiri, '
      'older and quieter than its neighbours, is the place to turn round over '
      'a glass of strong tea.',
  tips: <String>[
    'Ride in the morning. By afternoon mist often rolls up from the plains '
        'and the road disappears into it; use lights.',
    'Gaur graze in the tea gardens at dawn and dusk. Slow down and give them '
        'the road.',
    'Buses and tea lorries take the full width of the bends. Keep left and '
        'listen for horns.',
    'Pack a warm layer for the ride back; the air turns cold quickly once '
        'the sun drops behind the hills.',
  ],
  bestMonths: <int>[12, 1, 2, 3, 4, 5],
  highlights: <Highlight>[
    Highlight(
      id: 'coonoor-kotagiri-sims-park',
      name: "Sim's Park",
      kind: HighlightKind.forest,
      at: 0.02,
      blurb:
          'A steep Victorian garden of old trees in a ravine of upper '
          'Coonoor, home of the summer fruit show. A cool, green place to '
          'start.',
      scene: ScenicSpec(
        seed: 51042,
        biome: ScenicBiome.ghats,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.pines, ScenicFeature.birds},
      ),
      saves: 380,
    ),
    Highlight(
      id: 'coonoor-kotagiri-kotagiri',
      name: 'Kotagiri',
      kind: HighlightKind.village,
      at: 0.5,
      blurb:
          'The oldest of the Nilgiri hill stations, a quiet market town ringed '
          'by tea estates. The tea stalls by the bus stand make a good '
          'halfway stop.',
      scene: ScenicSpec(
        seed: 51044,
        biome: ScenicBiome.ghats,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 290,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 1.0,
  },
  wayTypes: <WayType, double>{
    WayType.road: 1.0,
  },
  rating: 4.6,
  ratingCount: 260,
  authorId: 'lakshmi',
);
