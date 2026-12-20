import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of Garhwal, the western half of the Uttarakhand Himalaya, in
/// catalogue order.
final List<Tour> kGarhwalTours = List<Tour>.unmodifiable(<Tour>[
  _tungnath,
  _kedarkantha,
  _valleyOfFlowers,
  _nagTibba,
]);

const Tour _tungnath = Tour(
  id: 'tungnath-chandrashila',
  name: 'Tungnath and Chandrashila',
  sport: Sport.hike,
  regionId: 'garhwal',
  place: 'Chopta',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2211,
      roughness: 0.55,
      forest: 0.55,
      snowline: 2.25,
      look: TerrainLook.alpine,
      landforms: <Landform>[
        // A knoll beyond the col at Chopta.
        Landform(0.1, 0.92, radius: 0.08, height: 0.42),
        // The ridge rising north-east to Chandrashila.
        Landform(0.38, 0.62, radius: 0.1, height: 0.49),
        Landform(0.52, 0.45, radius: 0.1, height: 0.84),
        Landform(0.68, 0.28, radius: 0.12, height: 1.4),
        // Valleys falling away on either side of it.
        Landform(0.25, 0.35, radius: 0.15, height: -0.49),
        Landform(0.75, 0.72, radius: 0.18, height: -0.63),
        // The high ground of the Chaukhamba massif, off to the north-east.
        Landform(1.05, -0.05, radius: 0.16, height: 2.6),
      ],
    ),
    points: <Offset>[
      Offset(0.18, 0.8),
      Offset(0.27, 0.74),
      Offset(0.36, 0.69),
      Offset(0.42, 0.63),
      Offset(0.47, 0.55),
      Offset(0.5, 0.46),
      Offset(0.56, 0.39),
      Offset(0.61, 0.31),
      Offset(0.67, 0.275),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 10,
    minAlt: 2680,
    maxAlt: 4000,
  ),
  scene: ScenicSpec(
    seed: 22011,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.mist},
  ),
  summary: 'Paved path through meadows to Tungnath temple and Chandrashila top',
  description:
      'From the road at Chopta a paved path climbs through rhododendron and '
      'oak, then out onto open bugyal where shepherds graze their flocks in '
      'summer. Tungnath, the highest of the Panch Kedar temples, sits in a '
      'fold of the slope with its stone roof and a cluster of small shrines. '
      'Above it a rougher trail scrambles to the rocky top of Chandrashila, '
      'where the snow peaks of Chaukhamba, Trishul and Nanda Devi line the '
      'horizon.',
  tips: <String>[
    'Start at first light: the peaks are clearest early and cloud usually '
        'gathers by late morning.',
    'The temple shuts for the winter and the upper trail can lie under snow '
        'well into spring; ask in Chopta before you set off.',
    'Chopta has dhabas and simple camps. Carry water and a warm layer; the '
        'wind on the summit is cold even in May.',
    'Go carefully on the last pitch above the temple; it is loose, and '
        'slippery after rain.',
  ],
  bestMonths: <int>[4, 5, 6, 9, 10, 11],
  highlights: <Highlight>[
    Highlight(
      id: 'tungnath-chandrashila-rhododendrons',
      name: 'Rhododendron forest',
      kind: HighlightKind.forest,
      at: 0.05,
      blurb:
          'The first stretch above Chopta winds through old rhododendron and '
          'oak, a blaze of red flowers in March and April.',
      scene: ScenicSpec(
        seed: 22012,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.pines, ScenicFeature.birds},
      ),
      saves: 430,
    ),
    Highlight(
      id: 'tungnath-chandrashila-temple',
      name: 'Tungnath temple',
      kind: HighlightKind.temple,
      at: 0.39,
      blurb:
          'The highest of the five Panch Kedar shrines, a small temple of grey '
          'stone with lesser shrines clustered around it in a fold of the '
          'meadow.',
      scene: ScenicSpec(
        seed: 22013,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.temple},
      ),
      saves: 1960,
    ),
    Highlight(
      id: 'tungnath-chandrashila-summit',
      name: 'Chandrashila summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A bare, rocky top with the Garhwal Himalaya laid out around it, '
          'from Bandarpunch in the west to Nanda Devi in the east.',
      scene: ScenicSpec(
        seed: 22014,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.mist},
      ),
      saves: 2280,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.steps: 0.55,
    Surface.trail: 0.25,
    Surface.rocky: 0.2,
  },
  wayTypes: <WayType, double>{WayType.footpath: 0.7, WayType.mountainPath: 0.3},
  rating: 4.8,
  ratingCount: 1920,
  authorId: 'arjun',
);

const Tour _kedarkantha = Tour(
  id: 'kedarkantha',
  name: 'Kedarkantha summit',
  sport: Sport.hike,
  regionId: 'garhwal',
  place: 'Sankri',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2212,
      roughness: 0.55,
      forest: 0.6,
      snowline: 0.95,
      look: TerrainLook.alpine,
      landforms: <Landform>[
        // The summit cone and the ridge that runs down from it.
        Landform(0.72, 0.24, radius: 0.15, height: 1.1),
        Landform(0.55, 0.42, radius: 0.12, height: 0.4),
        // The Supin valley below Sankri.
        Landform(0.05, 0.9, radius: 0.25, height: -0.5),
      ],
    ),
    points: <Offset>[
      Offset(0.145, 0.85),
      Offset(0.16, 0.76),
      Offset(0.21, 0.675),
      Offset(0.3, 0.62),
      Offset(0.38, 0.54),
      Offset(0.46, 0.45),
      Offset(0.51, 0.39),
      Offset(0.57, 0.35),
      Offset(0.65, 0.33),
      Offset(0.68, 0.28),
      Offset(0.68, 0.24),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 20,
    minAlt: 1950,
    maxAlt: 3810,
  ),
  scene: ScenicSpec(
    seed: 22021,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{ScenicFeature.tents, ScenicFeature.pines},
  ),
  summary: 'A winter favourite: pine forest, a frozen pond and a snowy summit',
  description:
      'From the road head at Sankri the trail climbs through pine and oak '
      'above the Supin valley to Juda ka Talab, a small pond that freezes '
      'hard in midwinter. The camps on the open slopes above look straight '
      'at Swargarohini and Bandarpunch, and on a clear night the snow glows '
      'under the stars. Summit day starts long before dawn with a steady plod '
      'up a snowy ridge, timed to reach the top as the sun lights up the '
      'peaks all around.',
  tips: <String>[
    'Most people take several days, camping at Juda ka Talab and the base '
        'camp; forest permits and a local guide are arranged in Sankri.',
    'Gaiters and microspikes make the snow on the summit ridge far easier.',
    'Nights at the upper camps fall well below freezing in winter. A warm '
        'sleeping bag matters more than anything else you carry.',
    'Sankri is a long day on the road from Dehradun. Arrive a day early and '
        'walk around the village to settle in.',
  ],
  bestMonths: <int>[12, 1, 2, 3, 4],
  highlights: <Highlight>[
    Highlight(
      id: 'kedarkantha-juda-ka-talab',
      name: 'Juda ka Talab',
      kind: HighlightKind.lake,
      at: 0.29,
      blurb:
          'A small pond ringed by pine and oak, the usual first camp. In '
          'midwinter it freezes over and the forest around it lies deep in '
          'snow.',
      scene: ScenicSpec(
        seed: 22022,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{
          ScenicFeature.lake,
          ScenicFeature.pines,
          ScenicFeature.tents,
        },
      ),
      saves: 890,
    ),
    Highlight(
      id: 'kedarkantha-base',
      name: 'Kedarkantha base camp',
      kind: HighlightKind.meadow,
      at: 0.42,
      blurb:
          'An open, snowy meadow below the summit cone where most groups spend '
          'their last night, with the summit ridge rising straight above the '
          'tents.',
      scene: ScenicSpec(
        seed: 22023,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.night,
        features: <ScenicFeature>{ScenicFeature.tents},
      ),
      saves: 610,
    ),
    Highlight(
      id: 'kedarkantha-summit',
      name: 'Kedarkantha summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A rounded, snowy top with peaks on every side. Swargarohini, '
          'Bandarpunch and Black Peak stand closest.',
      scene: ScenicSpec(
        seed: 22024,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 1740,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.55,
    Surface.grass: 0.25,
    Surface.rocky: 0.2,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.85,
    WayType.footpath: 0.15,
  },
  rating: 4.7,
  ratingCount: 1650,
  authorId: 'arjun',
);

const Tour _valleyOfFlowers = Tour(
  id: 'valley-of-flowers',
  name: 'Valley of Flowers',
  sport: Sport.hike,
  regionId: 'garhwal',
  place: 'Ghangaria',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2203,
      roughness: 0.45,
      forest: 0.3,
      snowline: 1.5,
      look: TerrainLook.alpine,
      landforms: <Landform>[
        // The north wall of the valley.
        Landform(0.2, 0.15, radius: 0.15, height: 0.9),
        Landform(0.5, 0.08, radius: 0.18, height: 1.1),
        Landform(0.85, 0.05, radius: 0.18, height: 1.2),
        // The south wall.
        Landform(0.15, 0.98, radius: 0.18, height: 1.0),
        Landform(0.5, 0.92, radius: 0.18, height: 1.1),
        Landform(0.85, 0.85, radius: 0.18, height: 1.2),
        // The head of the valley, so the floor rises to the east.
        Landform(1.2, 0.32, radius: 0.35, height: 0.6),
        // Lower ground towards Ghangaria.
        Landform(-0.02, 0.62, radius: 0.2, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.1, 0.585),
      Offset(0.19, 0.54),
      Offset(0.28, 0.49),
      Offset(0.36, 0.45),
      Offset(0.44, 0.425),
      Offset(0.52, 0.41),
      Offset(0.6, 0.41),
      Offset(0.68, 0.425),
      Offset(0.76, 0.435),
      Offset(0.84, 0.44),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 10,
    minAlt: 3050,
    maxAlt: 3550,
  ),
  scene: ScenicSpec(
    seed: 22031,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.day,
    features: <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.mist},
  ),
  summary: 'A glacial valley of monsoon meadows, streams and wild flowers',
  description:
      'From Ghangaria the path climbs past the forest check post and crosses '
      'the Pushpawati on a footbridge, then eases into a broad glacial valley '
      'walled by cliffs and hanging glaciers. In the rains the meadows fill '
      'with blue poppies, primulas, balsam and cobra lilies, and mist drifts '
      'in and out between the waterfalls. Most people turn back at the grave '
      'of the botanist Joan Margaret Legge, deep in the valley, where the '
      'path fades into boulders and flowers.',
  tips: <String>[
    'Entry is by day only: walk in early and be back at the gate by late '
        'afternoon. No one may camp inside.',
    'The flowers peak with the monsoon. Expect rain most days and pack a '
        'proper waterproof.',
    'Ghangaria itself is a long walk up from Govindghat; spend a night there '
        'before going into the valley.',
    'Stay on the path. The valley is a national park and picking flowers is '
        'forbidden.',
  ],
  bestMonths: <int>[7, 8, 9],
  highlights: <Highlight>[
    Highlight(
      id: 'valley-of-flowers-pushpawati',
      name: 'Pushpawati footbridge',
      kind: HighlightKind.viewpoint,
      at: 0.1,
      blurb:
          'A footbridge over the Pushpawati at the mouth of the valley, with '
          'the river roaring through boulders below and the first meadows '
          'just ahead.',
      scene: ScenicSpec(
        seed: 22032,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.pines},
      ),
      saves: 760,
    ),
    Highlight(
      id: 'valley-of-flowers-meadows',
      name: 'Valley meadows',
      kind: HighlightKind.meadow,
      at: 0.33,
      blurb:
          'The valley floor opens into long, gently rising meadows, laced with '
          'streams off the glaciers and thick with flowers in August.',
      scene: ScenicSpec(
        seed: 22033,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.birds},
      ),
      saves: 1480,
    ),
    Highlight(
      id: 'valley-of-flowers-legge',
      name: 'Margaret Legge memorial',
      kind: HighlightKind.meadow,
      at: 0.5,
      blurb:
          'The grave of Joan Margaret Legge, a botanist who fell to her death '
          'while collecting plants here. Wild flowers grow thick around the '
          'stone.',
      scene: ScenicSpec(
        seed: 22034,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.mist},
      ),
      saves: 1090,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.6,
    Surface.rocky: 0.3,
    Surface.steps: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.75,
    WayType.footpath: 0.25,
  },
  rating: 4.8,
  ratingCount: 2210,
  authorId: 'arjun',
);

const Tour _nagTibba = Tour(
  id: 'nag-tibba',
  name: 'Nag Tibba',
  sport: Sport.hike,
  regionId: 'garhwal',
  place: 'Pantwari',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 2204,
      roughness: 0.5,
      forest: 0.7,
      look: TerrainLook.alpine,
      landforms: <Landform>[
        // Nag Tibba and the shoulder below it where the camps are.
        Landform(0.72, 0.27, radius: 0.16, height: 0.9),
        Landform(0.6, 0.42, radius: 0.1, height: 0.3),
        // The valley below Pantwari.
        Landform(0.05, 0.95, radius: 0.3, height: -0.5),
      ],
    ),
    points: <Offset>[
      Offset(0.15, 0.795),
      Offset(0.21, 0.72),
      Offset(0.27, 0.645),
      Offset(0.33, 0.53),
      Offset(0.39, 0.48),
      Offset(0.43, 0.4),
      Offset(0.45, 0.35),
      Offset(0.52, 0.335),
      Offset(0.62, 0.3),
      Offset(0.7, 0.29),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 16,
    minAlt: 1420,
    maxAlt: 3022,
  ),
  scene: ScenicSpec(
    seed: 22041,
    biome: ScenicBiome.himalaya,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.pines,
      ScenicFeature.tents,
      ScenicFeature.hiker,
    },
  ),
  summary:
      'A weekend climb through oak forest to the top of the Nag Tibba range',
  description:
      'The trail leaves Pantwari between terraced fields and stone houses and '
      'climbs steadily into oak and rhododendron, where langurs crash through '
      'the canopy. Higher up the forest opens onto grassy clearings where '
      'most groups camp, a short walk below the small temple to Nag Devta. '
      'From the top the snow peaks of Bandarpunch, Swargarohini and the '
      'Kedarnath group line the northern horizon.',
  tips: <String>[
    'Most people camp a night near the top and go for the summit at dawn; '
        'outfits in Pantwari rent tents and mules.',
    'Water is scarce higher up. Carry enough from Pantwari and ask at the '
        'camps before relying on a spring.',
    'In winter the upper trail lies under snow; microspikes help and the '
        'nights are bitterly cold.',
    'Avoid the monsoon, when the clay paths turn to slides and leeches wait '
        'in the grass.',
  ],
  bestMonths: <int>[3, 4, 5, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'nag-tibba-pantwari',
      name: 'Pantwari',
      kind: HighlightKind.village,
      at: 0.0,
      blurb:
          'A hill village of terraced fields and stone houses where the trail '
          'leaves the road.',
      scene: ScenicSpec(
        seed: 22042,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.pines, ScenicFeature.temple},
      ),
      saves: 240,
    ),
    Highlight(
      id: 'nag-tibba-camps',
      name: 'Camping clearings',
      kind: HighlightKind.meadow,
      at: 0.43,
      blurb:
          'Grassy clearings in the forest below the top, where most groups '
          'pitch their tents and watch the sun go down over the ridges.',
      scene: ScenicSpec(
        seed: 22043,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.tents, ScenicFeature.pines},
      ),
      saves: 520,
    ),
    Highlight(
      id: 'nag-tibba-nag-devta',
      name: 'Nag Devta temple',
      kind: HighlightKind.temple,
      at: 0.46,
      blurb:
          'A small shrine to the serpent god who gives the peak its name. '
          'Villagers from below walk up to pray for the safety of their cattle.',
      scene: ScenicSpec(
        seed: 22044,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.pines},
      ),
      saves: 380,
    ),
    Highlight(
      id: 'nag-tibba-summit',
      name: 'Nag Tibba summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A small clearing of grass and rock among the last oaks, with a '
          'sweep of snow peaks to the north from Bandarpunch to the Kedarnath '
          'group.',
      scene: ScenicSpec(
        seed: 22045,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 1170,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.75,
    Surface.grass: 0.15,
    Surface.rocky: 0.1,
  },
  wayTypes: <WayType, double>{WayType.mountainPath: 0.8, WayType.footpath: 0.2},
  rating: 4.5,
  ratingCount: 980,
  authorId: 'arjun',
);
