import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of the Sahyadri around Pune, the home region: hill forts, monsoon
/// forest, lakeside roads and the city's own hills, in catalogue order.
final List<Tour> kSahyadriTours = List<Tour>.unmodifiable(<Tour>[
  _kalsubai,
  _harishchandragad,
  _sinhagadTrail,
  _katrajSinhagad,
  _torna,
  _rajgad,
  _lohagad,
  _andharban,
  _rajmachiTrailRide,
  _panshetTrailRide,
  _sinhagadClimb,
  _lavasaRide,
  _tamhiniRide,
  _khadakwaslaSpin,
  _vetalTekdiRun,
  _taljaiRun,
]);

const Tour _kalsubai = Tour(
  id: 'kalsubai',
  name: 'Kalsubai Peak',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Bari village, Bhandardara',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1101,
      roughness: 0.55,
      forest: 0.55,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Kalsubai, the highest point in Maharashtra, and the range running
        // west from it.
        Landform(0.24, 0.7, radius: 0.13, height: 1.0),
        Landform(0.04, 0.68, radius: 0.1, height: 0.45),
        // A shoulder half way up, where the path eases for a while.
        Landform(0.44, 0.56, radius: 0.08, height: 0.3),
        // Bari and its fields, low in the north-east.
        Landform(0.92, 0.1, radius: 0.25, height: -0.35),
      ],
    ),
    points: <Offset>[
      Offset(0.82, 0.2),
      Offset(0.767, 0.268),
      Offset(0.711, 0.33),
      Offset(0.668, 0.397),
      Offset(0.596, 0.444),
      Offset(0.528, 0.497),
      Offset(0.448, 0.525),
      Offset(0.373, 0.567),
      Offset(0.308, 0.622),
      Offset(0.239, 0.672),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 11,
    minAlt: 760,
    maxAlt: 1646,
  ),
  scene: ScenicSpec(
    seed: 11011,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.temple,
      ScenicFeature.mist,
      ScenicFeature.hiker,
    },
  ),
  summary: 'Fields, iron ladders and the highest summit in Maharashtra',
  description:
      'The path leaves Bari past a small Hanuman temple, crosses the paddy and '
      'a stream, and then simply climbs. The upper slopes are so steep that '
      'iron ladders and railings have been fixed to the rock, and on busy '
      'weekends people queue at them. The top is a narrow perch with the '
      'Kalsubai shrine on it and the wind trying to push you off. On a clear '
      'morning Bhandardara lake shines far below, with Alang, Madan and Kulang '
      'lined up along the range.',
  tips: <String>[
    'There is little shade above the fields. Start before first light and be '
        'off the rock before the heat builds.',
    'Villagers sell lemon sherbet, buttermilk and kanda bhaji on the way up '
        'and on the top at weekends, but carry water of your own.',
    'In the monsoon the wind on the summit can knock you off balance and the '
        'ladders run with water. Keep a hand on the rails, and turn back if '
        'the cloud closes in.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'kalsubai-bari',
      name: 'Bari',
      kind: HighlightKind.village,
      at: 0.0,
      blurb:
          'The village under the peak, where the walk starts by a small '
          'Hanuman temple. Homes along the lane serve tea and hot bhajji to '
          'walkers coming down.',
      scene: ScenicSpec(
        seed: 11012,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.birds},
      ),
      saves: 380,
    ),
    Highlight(
      id: 'kalsubai-ladders',
      name: 'The iron ladders',
      kind: HighlightKind.viewpoint,
      at: 0.32,
      blurb:
          'Where the slope turns to rock, iron ladders take you up the '
          'steepest steps. The top of the last one is the place for a first '
          'long look over the Pravara valley.',
      scene: ScenicSpec(
        seed: 11013,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.mist},
      ),
      saves: 760,
    ),
    Highlight(
      id: 'kalsubai-summit',
      name: 'Kalsubai summit',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'A small temple to Kalsubai, the goddess of the peak, on the highest '
          'ground in Maharashtra. Cloud races over the top all through the '
          'monsoon.',
      scene: ScenicSpec(
        seed: 11014,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.mist},
      ),
      saves: 1980,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.rocky: 0.35,
    Surface.steps: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.8,
    WayType.footpath: 0.15,
    WayType.stairs: 0.05,
  },
  rating: 4.7,
  ratingCount: 2650,
  authorId: 'sana',
);

const Tour _harishchandragad = Tour(
  id: 'harishchandragad',
  name: 'Harishchandragad via Pachnai',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Pachnai village',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1102,
      roughness: 0.45,
      forest: 0.6,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The broad plateau of the fort.
        Landform(0.42, 0.48, radius: 0.13, height: 0.42),
        // Taramati, the highest knoll, on the south side of the plateau.
        Landform(0.34, 0.63, radius: 0.055, height: 0.62),
        // Konkan Kada: the cliff where the plateau falls away to the Konkan.
        Landform(-0.1, 0.42, radius: 0.18, height: -1.0),
      ],
    ),
    points: <Offset>[
      Offset(0.88, 0.26),
      Offset(0.814, 0.297),
      Offset(0.746, 0.326),
      Offset(0.678, 0.357),
      Offset(0.617, 0.398),
      Offset(0.551, 0.433),
      Offset(0.484, 0.467),
      Offset(0.43, 0.511),
      Offset(0.368, 0.551),
      Offset(0.334, 0.618),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 9.5,
    minAlt: 820,
    maxAlt: 1424,
  ),
  scene: ScenicSpec(
    seed: 11021,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.temple,
      ScenicFeature.mist,
      ScenicFeature.hiker,
    },
  ),
  summary: 'Forest and a rocky gully to an old temple and Taramati peak',
  description:
      'From Pachnai the trail climbs steadily through forest and up a rocky '
      'gully, with railings on the steeper steps, before coming out on the '
      'broad top of the fort. Hidden in a fold of the plateau is the '
      'Harishchandreshwar temple, with a stepped tank beside it and the '
      'Kedareshwar cave just beyond. Taramati is the highest knoll, and from '
      'it you look across the whole plateau to the rim of Konkan Kada, where '
      'the cliff curls out over the Konkan.',
  tips: <String>[
    'Konkan Kada is a short, easy walk west of the temple and worth every step '
        'at sunset.',
    'Families from Pachnai run huts on the plateau with zunka bhakar and tea, '
        'and rent tents for the night. Carry cash.',
    'Stay well back from the edge of Konkan Kada. The rim overhangs, and in '
        'cloud it is hard to see where the ground ends.',
    'Leeches are out in force on the forest stretch through the monsoon.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'harishchandragad-temple',
      name: 'Harishchandreshwar temple',
      kind: HighlightKind.temple,
      at: 0.38,
      blurb:
          'An old stone temple in a hollow of the plateau, with the '
          'Saptatirtha tank and its ring of small shrines beside it.',
      scene: ScenicSpec(
        seed: 11022,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.lake},
      ),
      saves: 920,
    ),
    Highlight(
      id: 'harishchandragad-kedareshwar',
      name: 'Kedareshwar cave',
      kind: HighlightKind.temple,
      at: 0.4,
      blurb:
          'A cave where a great lingam stands in waist-deep, icy water. Of the '
          'pillars that once held up the roof, only one is still whole.',
      scene: ScenicSpec(
        seed: 11023,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.mist},
      ),
      saves: 1340,
    ),
    Highlight(
      id: 'harishchandragad-taramati',
      name: 'Taramati peak',
      kind: HighlightKind.summit,
      at: 0.5,
      blurb:
          'The highest point of the fort, a grassy knoll above the plateau. '
          'Sunrise from here lights up the ranges all the way round to '
          'Kalsubai.',
      scene: ScenicSpec(
        seed: 11024,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{
          ScenicFeature.hiker,
          ScenicFeature.mist,
          ScenicFeature.birds,
        },
      ),
      saves: 1610,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.55,
    Surface.rocky: 0.35,
    Surface.grass: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.85,
    WayType.footpath: 0.15,
  },
  rating: 4.8,
  ratingCount: 1780,
  authorId: 'rohan',
);

const Tour _sinhagadTrail = Tour(
  id: 'sinhagad-trail',
  name: 'Sinhagad Fort trail',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Atkarwadi, near Pune',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1143,
      roughness: 0.5,
      forest: 0.45,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The broad top of the fort.
        Landform(0.42, 0.7, radius: 0.1, height: 0.6),
        Landform(0.54, 0.75, radius: 0.1, height: 0.6),
        Landform(0.36, 0.8, radius: 0.1, height: 0.55),
        // The spur the Atkarwadi path climbs.
        Landform(0.6, 0.46, radius: 0.09, height: 0.3),
        // Low ground towards Donje and the lake.
        Landform(0.7, 0.02, radius: 0.25, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.66, 0.14),
      Offset(0.653, 0.219),
      Offset(0.628, 0.293),
      Offset(0.608, 0.368),
      Offset(0.592, 0.444),
      Offset(0.56, 0.517),
      Offset(0.556, 0.591),
      Offset(0.507, 0.653),
      Offset(0.445, 0.703),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 5.6,
    minAlt: 720,
    maxAlt: 1312,
  ),
  scene: ScenicSpec(
    seed: 11031,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.hiker,
      ScenicFeature.birds,
    },
  ),
  summary: 'Pune’s own fort, up the old foot trail from Atkarwadi',
  description:
      'The quiet way up Sinhagad leaves the road at Atkarwadi and climbs a '
      'wooded spur, steep and stony in places, with the walls of the fort '
      'growing above you. You come in through the Pune Darwaza to a broad top '
      'full of history and food: the memorial to Tanaji Malusare, old cisterns '
      'and bastions, and stall after stall of curd in clay pots and hot kanda '
      'bhaji. On a clear winter morning the whole of Pune is laid out beyond '
      'Khadakwasla lake.',
  tips: <String>[
    'Weekends get crowded from mid-morning. Go early, or on a weekday, to have '
        'the trail to yourself.',
    'The steep middle part is loose and slippery after rain. Wear shoes with '
        'grip and take the descent slowly.',
    'Leave room for pithla bhakri at the top; the stalls are as much a part of '
        'the trip as the fort.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'sinhagad-trail-pune-darwaza',
      name: 'Pune Darwaza',
      kind: HighlightKind.fort,
      at: 0.46,
      blurb:
          'The gate on the city side of the fort, a run of three doorways '
          'stacked one above the other in the walls.',
      scene: ScenicSpec(
        seed: 11032,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.birds},
      ),
      saves: 540,
    ),
    Highlight(
      id: 'sinhagad-trail-stalls',
      name: 'Curd and bhaji stalls',
      kind: HighlightKind.cafe,
      at: 0.48,
      blurb:
          'A row of stalls inside the walls selling curd set in clay pots, '
          'buttermilk, kanda bhaji and pithla bhakri.',
      scene: ScenicSpec(
        seed: 11033,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.hiker},
      ),
      saves: 2210,
    ),
    Highlight(
      id: 'sinhagad-trail-tanaji',
      name: 'Tanaji Malusare memorial',
      kind: HighlightKind.fort,
      at: 0.5,
      blurb:
          'A memorial to the general who took the fort for Shivaji in a night '
          'attack up the cliffs and died winning it.',
      scene: ScenicSpec(
        seed: 11034,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.mist},
      ),
      saves: 1150,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.rocky: 0.35,
    Surface.steps: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.75,
    WayType.footpath: 0.2,
    WayType.stairs: 0.05,
  },
  rating: 4.6,
  ratingCount: 2980,
  authorId: 'meenal',
);

const Tour _katrajSinhagad = Tour(
  id: 'katraj-sinhagad',
  name: 'Katraj to Sinhagad ridge',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Old Katraj tunnel, Pune',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1164,
      roughness: 0.55,
      forest: 0.3,
      // Walked after the rains, when the grass on the ridge has turned gold.
      look: TerrainLook.dry,
      landforms: <Landform>[
        // Sinhagad at the west end of the ridge, higher than anything on it.
        Landform(0.13, 0.52, radius: 0.065, height: 0.95),
        // The ridge from Katraj, dipping before the last climb to the fort.
        Landform(0.33, 0.48, radius: 0.07, height: 0.2),
        Landform(0.47, 0.45, radius: 0.07, height: 0.28),
        Landform(0.61, 0.45, radius: 0.07, height: 0.28),
        Landform(0.75, 0.44, radius: 0.06, height: 0.22),
        Landform(0.24, 0.5, radius: 0.03, height: -0.08),
        // The hills along the crest, each one a climb and a drop.
        Landform(0.79, 0.43, radius: 0.022, height: 0.24),
        Landform(0.71, 0.44, radius: 0.022, height: 0.3),
        Landform(0.64, 0.46, radius: 0.022, height: 0.34),
        Landform(0.57, 0.44, radius: 0.022, height: 0.3),
        Landform(0.5, 0.44, radius: 0.022, height: 0.36),
        Landform(0.43, 0.46, radius: 0.022, height: 0.22),
        Landform(0.37, 0.47, radius: 0.022, height: 0.2),
        Landform(0.3, 0.49, radius: 0.022, height: 0.16),
        // Pune and the lake country to the north, valleys to the south.
        Landform(0.55, 0.0, radius: 0.3, height: -0.35),
        Landform(0.5, 1.0, radius: 0.28, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.86, 0.45),
      Offset(0.79, 0.43),
      Offset(0.71, 0.44),
      Offset(0.64, 0.46),
      Offset(0.57, 0.44),
      Offset(0.5, 0.44),
      Offset(0.43, 0.46),
      Offset(0.37, 0.47),
      Offset(0.3, 0.49),
      Offset(0.24, 0.5),
      Offset(0.19, 0.51),
      Offset(0.125, 0.505),
    ],
    kind: RouteKind.pointToPoint,
    distanceKm: 16,
    minAlt: 880,
    maxAlt: 1312,
  ),
  scene: ScenicSpec(
    seed: 11041,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.hiker,
      ScenicFeature.mist,
    },
  ),
  summary: 'A night walk over the hills from the old Katraj tunnel to Sinhagad',
  description:
      'Pune’s favourite overnight walk starts at the mouth of the old Katraj '
      'tunnel and follows the ridge west, hill after hill, all the way to '
      'Sinhagad. Most people set off around midnight with head torches, so the '
      'sun comes up somewhere along the crest and the fort is ahead of you by '
      'breakfast. Each hill looks like the last until you top it and see '
      'another, and the final pull up to the fort comes when your legs have '
      'least left.',
  tips: <String>[
    'There is no water on the ridge. Carry more than you think you need.',
    'Go in a group and tell someone your plan. Side paths drop off the ridge '
        'and are easy to follow by mistake in the dark.',
    'Arrange a ride back from Sinhagad before you start, or walk down the '
        'Atkarwadi trail to the road.',
    'After the monsoon, and into October, the grass on every hill turns gold.',
  ],
  bestMonths: <int>[1, 2, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'katraj-sinhagad-tunnel',
      name: 'Old Katraj tunnel',
      kind: HighlightKind.pass,
      at: 0.0,
      blurb:
          'The old road tunnel under the Katraj ghat, where the walk leaves '
          'the traffic behind and scrambles straight up onto the ridge.',
      scene: ScenicSpec(
        seed: 11042,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.night,
        features: <ScenicFeature>{ScenicFeature.hiker},
      ),
      saves: 310,
    ),
    Highlight(
      id: 'katraj-sinhagad-fort',
      name: 'Sinhagad Fort',
      kind: HighlightKind.fort,
      at: 1.0,
      blurb:
          'The walls of Sinhagad at the end of the ridge, with curd, '
          'buttermilk and pithla bhakri waiting at the stalls on top.',
      scene: ScenicSpec(
        seed: 11043,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.mist},
      ),
      saves: 870,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.6,
    Surface.rocky: 0.25,
    Surface.grass: 0.15,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.65,
    WayType.footpath: 0.35,
  },
  rating: 4.5,
  ratingCount: 960,
  authorId: 'meenal',
);

const Tour _torna = Tour(
  id: 'torna',
  name: 'Torna Fort',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Velhe',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1105,
      roughness: 0.55,
      forest: 0.55,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Torna's long summit ridge, with Zunjar machi at its west end.
        Landform(0.25, 0.3, radius: 0.09, height: 0.55),
        Landform(0.38, 0.27, radius: 0.1, height: 0.65),
        Landform(0.5, 0.31, radius: 0.09, height: 0.55),
        Landform(0.12, 0.34, radius: 0.05, height: 0.3),
        // Budhla machi, the spur running east towards Rajgad.
        Landform(0.64, 0.37, radius: 0.06, height: 0.3),
        // The spur the trail climbs from Velhe.
        Landform(0.56, 0.52, radius: 0.07, height: 0.2),
        // Velhe, low in its valley to the south-east.
        Landform(0.86, 0.92, radius: 0.22, height: -0.35),
      ],
    ),
    points: <Offset>[
      Offset(0.8, 0.82),
      Offset(0.751, 0.761),
      Offset(0.691, 0.711),
      Offset(0.638, 0.653),
      Offset(0.598, 0.584),
      Offset(0.557, 0.516),
      Offset(0.508, 0.458),
      Offset(0.45, 0.408),
      Offset(0.414, 0.336),
      Offset(0.372, 0.269),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 9,
    minAlt: 700,
    maxAlt: 1403,
  ),
  scene: ScenicSpec(
    seed: 11051,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.mist,
      ScenicFeature.hiker,
    },
  ),
  summary: 'A steep climb from Velhe to the first fort Shivaji took',
  description:
      'Torna is the highest fort in Pune district, and the path from Velhe '
      'wastes no time getting there, climbing a bare spur that steepens into '
      'rock near the top. Railings help over the last stony steps to the Bini '
      'Darwaza, and inside the walls the Menghai Devi temple gives shelter '
      'from the wind. From the ramparts you look east across the valley to '
      'Rajgad, and down the long arms of Budhla and Zunjar machi.',
  tips: <String>[
    'The rock near the top turns greasy in the monsoon. Take it slowly and use '
        'the railings.',
    'Zunjar machi needs a head for heights and some scrambling. Leave it out '
        'if the rock is wet.',
    'Carry enough water for the whole day; the cisterns on top are not always '
        'fit to drink.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'torna-bini-darwaza',
      name: 'Bini Darwaza',
      kind: HighlightKind.fort,
      at: 0.46,
      blurb:
          'The main gate, reached up a last run of rock steps with railings. '
          'Turn round under the arch for the view back down to Velhe.',
      scene: ScenicSpec(
        seed: 11052,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.hiker},
      ),
      saves: 480,
    ),
    Highlight(
      id: 'torna-menghai',
      name: 'Menghai Devi temple',
      kind: HighlightKind.temple,
      at: 0.5,
      blurb:
          'The temple of the fort’s goddess, where walkers rest out of the '
          'wind and many spend the night.',
      scene: ScenicSpec(
        seed: 11053,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.fort},
      ),
      saves: 690,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.55,
    Surface.rocky: 0.35,
    Surface.steps: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.85,
    WayType.footpath: 0.15,
  },
  rating: 4.7,
  ratingCount: 1420,
  authorId: 'omkar',
);

const Tour _rajgad = Tour(
  id: 'rajgad',
  name: 'Rajgad Fort',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Gunjavane',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1166,
      roughness: 0.45,
      forest: 0.5,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The massif, and the Balekilla on top of it.
        Landform(0.52, 0.62, radius: 0.14, height: 0.45),
        Landform(0.52, 0.62, radius: 0.045, height: 0.4),
        // The Padmavati, Suvela and Sanjeevani machis.
        Landform(0.5, 0.43, radius: 0.07, height: 0.32),
        Landform(0.74, 0.62, radius: 0.06, height: 0.14),
        Landform(0.34, 0.79, radius: 0.06, height: 0.14),
        // Gunjavane in its valley.
        Landform(0.3, 0.06, radius: 0.18, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.28, 0.1),
      Offset(0.323, 0.149),
      Offset(0.352, 0.207),
      Offset(0.384, 0.264),
      Offset(0.43, 0.31),
      Offset(0.466, 0.364),
      Offset(0.5, 0.42),
      Offset(0.502, 0.485),
      Offset(0.507, 0.549),
      Offset(0.524, 0.61),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 10,
    minAlt: 740,
    maxAlt: 1376,
  ),
  scene: ScenicSpec(
    seed: 11061,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.mist,
      ScenicFeature.birds,
    },
  ),
  summary: 'Up the Chor Darwaza to Shivaji’s first capital and its Balekilla',
  description:
      'Rajgad was Shivaji’s capital for years before he moved to Raigad, and '
      'it is still the grandest of the forts around Pune. From Gunjavane the '
      'path climbs steeply through scrub to the Chor Darwaza, a narrow gate '
      'squeezed into the rock, with a chain to hold on the last pitch. Above '
      'it the Padmavati machi spreads out with its temple and lake, and a '
      'final stair of rock leads up to the Balekilla, the citadel on the very '
      'top.',
  tips: <String>[
    'The Chor Darwaza path is steep and exposed in places. If anyone in the '
        'group is unsure, the Pali Darwaza path from the south is gentler.',
    'Stay the night in the Padmavati temple to see sunrise from the Balekilla, '
        'and bring a mat for the stone floor.',
    'Filter or boil water from the Padmavati lake before you drink it.',
    'Leave time for the Suvela and Sanjeevani machis, the long walled spurs on '
        'either side of the top.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'rajgad-chor-darwaza',
      name: 'Chor Darwaza',
      kind: HighlightKind.fort,
      at: 0.33,
      blurb:
          'The thieves’ gate: a slot in the rock just wide enough for one '
          'person, at the top of a steep gully with a chain fixed to the last '
          'stretch.',
      scene: ScenicSpec(
        seed: 11062,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.hiker},
      ),
      saves: 830,
    ),
    Highlight(
      id: 'rajgad-padmavati',
      name: 'Padmavati lake',
      kind: HighlightKind.lake,
      at: 0.35,
      blurb:
          'A stone-lined lake on the Padmavati machi, below the temple where '
          'walkers stay the night. In the rains cloud pours over the rim and '
          'down onto the water.',
      scene: ScenicSpec(
        seed: 11063,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{
          ScenicFeature.lake,
          ScenicFeature.temple,
          ScenicFeature.mist,
        },
      ),
      saves: 1120,
    ),
    Highlight(
      id: 'rajgad-balekilla',
      name: 'Balekilla',
      kind: HighlightKind.fort,
      at: 0.5,
      blurb:
          'The citadel on the summit, reached up a steep stair of rock with '
          'railings. From its walls the three machis run out along their '
          'ridges, with Torna on the skyline to the west.',
      scene: ScenicSpec(
        seed: 11064,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.mist},
      ),
      saves: 1760,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.5,
    Surface.rocky: 0.4,
    Surface.steps: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.85,
    WayType.footpath: 0.1,
    WayType.stairs: 0.05,
  },
  rating: 4.8,
  ratingCount: 1650,
  authorId: 'meenal',
);

const Tour _lohagad = Tour(
  id: 'lohagad',
  name: 'Lohagad Fort via Bhaje',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Malavli station',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1167,
      roughness: 0.4,
      forest: 0.5,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Lohagad: a long, steep-sided fort hill.
        Landform(0.32, 0.62, radius: 0.035, height: 0.5),
        Landform(0.375, 0.628, radius: 0.035, height: 0.5),
        Landform(0.43, 0.635, radius: 0.035, height: 0.5),
        Landform(0.38, 0.66, radius: 0.07, height: 0.2),
        // Visapur across the saddle, a little higher.
        Landform(0.67, 0.62, radius: 0.04, height: 0.54),
        Landform(0.74, 0.63, radius: 0.04, height: 0.54),
        Landform(0.81, 0.64, radius: 0.04, height: 0.54),
        Landform(0.74, 0.67, radius: 0.08, height: 0.2),
        // The saddle between the two forts, where Lohagadwadi sits.
        Landform(0.56, 0.66, radius: 0.1, height: 0.2),
        // Vinchu Kata, the narrow spur running west, lower than the top.
        Landform(0.25, 0.6, radius: 0.03, height: 0.45),
        Landform(0.19, 0.59, radius: 0.028, height: 0.5),
        // The Indrayani valley with Malavli and Bhaje.
        Landform(0.55, -0.05, radius: 0.3, height: -0.3),
        Landform(0.1, 0.25, radius: 0.15, height: -0.3),
        Landform(0.1, 0.9, radius: 0.15, height: -0.25),
      ],
    ),
    points: <Offset>[
      Offset(0.68, 0.1),
      Offset(0.657, 0.179),
      Offset(0.633, 0.257),
      Offset(0.628, 0.336),
      Offset(0.613, 0.415),
      Offset(0.593, 0.494),
      Offset(0.563, 0.571),
      Offset(0.511, 0.618),
      Offset(0.429, 0.623),
      Offset(0.348, 0.623),
      Offset(0.269, 0.612),
      Offset(0.19, 0.59),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 11,
    minAlt: 620,
    maxAlt: 1033,
  ),
  scene: ScenicSpec(
    seed: 11071,
    biome: ScenicBiome.sahyadri,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.mist,
      ScenicFeature.hiker,
    },
  ),
  summary: 'Past the Bhaje caves and up four gates to the Vinchu Kata spur',
  description:
      'A short walk from Malavli station brings you to Bhaje, where a flight '
      'of steps leads up to Buddhist caves cut into the cliff long before any '
      'fort stood here. The path then climbs to Lohagadwadi on the saddle '
      'under the walls, and a broad stone stair winds up through four gates, '
      'one after another, to the top. Walk out along the fort to Vinchu Kata, '
      'the scorpion’s tail, a narrow spur with Pawna lake spread out below it.',
  tips: <String>[
    'Local trains between Pune and Lonavala stop at Malavli, so you can leave '
        'the car at home.',
    'Monsoon weekends bring big crowds and a slippery stair. Go on a weekday '
        'if you can.',
    'The caves charge a small entry fee and shut in the evening, so see them '
        'on the way up.',
    'Visapur, across the saddle, is quieter and a little higher, if you have '
        'legs left.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'lohagad-bhaje-caves',
      name: 'Bhaje caves',
      kind: HighlightKind.temple,
      at: 0.12,
      blurb:
          'A row of Buddhist caves cut into the cliff above Bhaje, with a '
          'great vaulted prayer hall and a cluster of stupas carved from the '
          'rock.',
      scene: ScenicSpec(
        seed: 11072,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.stupa, ScenicFeature.mist},
      ),
      saves: 1430,
    ),
    Highlight(
      id: 'lohagad-lohagadwadi',
      name: 'Lohagadwadi',
      kind: HighlightKind.village,
      at: 0.28,
      blurb:
          'The hamlet on the saddle between Lohagad and Visapur, where stalls '
          'sell nimbu pani, roasted corn and hot bhajji.',
      scene: ScenicSpec(
        seed: 11073,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.birds},
      ),
      saves: 260,
    ),
    Highlight(
      id: 'lohagad-ganesh-darwaza',
      name: 'Ganesh Darwaza',
      kind: HighlightKind.fort,
      at: 0.34,
      blurb:
          'The first of the four gates, where the stair starts to wind up '
          'between high walls.',
      scene: ScenicSpec(
        seed: 11074,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.hiker},
      ),
      saves: 390,
    ),
    Highlight(
      id: 'lohagad-vinchu-kata',
      name: 'Vinchu Kata',
      kind: HighlightKind.viewpoint,
      at: 0.5,
      blurb:
          'The scorpion’s tail: a narrow, walled spur running out from the '
          'west end of the fort, with Pawna lake below. In the rains it '
          'vanishes into mist.',
      scene: ScenicSpec(
        seed: 11075,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{
          ScenicFeature.fort,
          ScenicFeature.lake,
          ScenicFeature.mist,
        },
      ),
      saves: 1890,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.35,
    Surface.steps: 0.3,
    Surface.rocky: 0.15,
    Surface.asphalt: 0.2,
  },
  wayTypes: <WayType, double>{
    WayType.footpath: 0.35,
    WayType.mountainPath: 0.25,
    WayType.stairs: 0.25,
    WayType.road: 0.15,
  },
  rating: 4.6,
  ratingCount: 2470,
  authorId: 'rohan',
);

const Tour _andharban = Tour(
  id: 'andharban',
  name: 'Andharban forest trail',
  sport: Sport.hike,
  regionId: 'sahyadri',
  place: 'Pimpri, Tamhini',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1108,
      roughness: 0.62,
      forest: 0.9,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The Tamhini plateau, high in the north and east.
        Landform(0.78, 0.12, radius: 0.3, height: 0.6),
        Landform(0.36, 0.1, radius: 0.25, height: 0.5),
        // The Kundalika valley: the floor of the Konkan below the ghat edge.
        Landform(0.2, 0.94, radius: 0.3, height: -1.0),
        Landform(-0.05, 0.7, radius: 0.18, height: -0.5),
        Landform(0.72, 0.96, radius: 0.2, height: -0.5),
      ],
    ),
    points: <Offset>[
      Offset(0.86, 0.18),
      Offset(0.773, 0.21),
      Offset(0.713, 0.271),
      Offset(0.657, 0.343),
      Offset(0.569, 0.368),
      Offset(0.498, 0.397),
      Offset(0.446, 0.474),
      Offset(0.368, 0.525),
      Offset(0.336, 0.6),
      Offset(0.299, 0.685),
      Offset(0.259, 0.77),
      Offset(0.2, 0.84),
    ],
    kind: RouteKind.pointToPoint,
    distanceKm: 13,
    minAlt: 110,
    maxAlt: 700,
  ),
  scene: ScenicSpec(
    seed: 11081,
    biome: ScenicBiome.sahyadri,
    features: <ScenicFeature>{
      ScenicFeature.waterfall,
      ScenicFeature.mist,
      ScenicFeature.hiker,
    },
  ),
  summary: 'Down through dark forest from the Tamhini plateau to Bhira',
  description:
      'Andharban means dark forest, and for long stretches the canopy closes '
      'overhead so completely that the light turns green. The trail leaves '
      'Pimpri on the Tamhini plateau, follows the lip of the ghats past one '
      'waterfall after another, and then drops through the woods towards the '
      'Kundalika valley. It ends far below at Bhira, by the dam, where the '
      'warm air of the Konkan meets you.',
  tips: <String>[
    'The forest department takes an entry fee at Pimpri and closes the trail '
        'after very heavy rain. Check before you go.',
    'This is a one-way walk. Arrange a pick-up at Bhira, or the long drive '
        'round will take up your evening.',
    'Streams that are ankle-deep in the morning can rise fast in a downpour. '
        'Wait rather than wade into fast water.',
    'Expect leeches through the monsoon, and butterflies everywhere once it '
        'eases.',
  ],
  bestMonths: <int>[7, 8, 9, 10, 11],
  highlights: <Highlight>[
    Highlight(
      id: 'andharban-pimpri',
      name: 'Pimpri',
      kind: HighlightKind.village,
      at: 0.0,
      blurb:
          'A small village on the Tamhini plateau where the trail leaves the '
          'road, with the forest waiting at the end of the fields.',
      scene: ScenicSpec(
        seed: 11082,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.birds},
      ),
      saves: 190,
    ),
    Highlight(
      id: 'andharban-valley-edge',
      name: 'Kundalika valley edge',
      kind: HighlightKind.viewpoint,
      at: 0.34,
      blurb:
          'Where the forest opens at the lip of the ghats and the Kundalika '
          'valley drops away below. In the monsoon waterfalls pour off every '
          'cliff around you.',
      scene: ScenicSpec(
        seed: 11083,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.mist},
      ),
      saves: 1270,
    ),
    Highlight(
      id: 'andharban-bhira',
      name: 'Bhira',
      kind: HighlightKind.village,
      at: 1.0,
      blurb:
          'The village at the foot of the walk, beside the Bhira dam and its '
          'power station on the Kundalika.',
      scene: ScenicSpec(
        seed: 11084,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 150,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.7,
    Surface.rocky: 0.2,
    Surface.forestRoad: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.mountainPath: 0.55,
    WayType.footpath: 0.3,
    WayType.forestTrack: 0.15,
  },
  rating: 4.7,
  ratingCount: 1180,
  authorId: 'gauri',
);

const Tour _rajmachiTrailRide = Tour(
  id: 'rajmachi-trail-ride',
  name: 'Lonavala to Rajmachi',
  sport: Sport.mtb,
  regionId: 'sahyadri',
  place: 'Tungarli, Lonavala',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1129,
      roughness: 0.55,
      forest: 0.5,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The plateau between Lonavala and Rajmachi.
        Landform(0.5, 0.5, radius: 0.28, height: 0.35),
        // Shrivardhan and Manaranjan, the twin forts, with Udhewadi in the
        // saddle between them.
        Landform(0.14, 0.17, radius: 0.035, height: 0.45),
        Landform(0.26, 0.1, radius: 0.035, height: 0.4),
        Landform(0.21, 0.22, radius: 0.05, height: -0.12),
        // Knolls the track winds between.
        Landform(0.66, 0.5, radius: 0.05, height: 0.18),
        Landform(0.46, 0.52, radius: 0.05, height: 0.16),
        Landform(0.44, 0.32, radius: 0.05, height: 0.16),
        // The ghats falling to the Konkan in the north-west.
        Landform(-0.16, -0.12, radius: 0.22, height: -0.8),
        Landform(-0.2, 0.42, radius: 0.18, height: -0.6),
        // Lonavala in its valley in the south-east.
        Landform(0.88, 0.92, radius: 0.14, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.84, 0.84),
      Offset(0.819, 0.75),
      Offset(0.791, 0.659),
      Offset(0.706, 0.643),
      Offset(0.613, 0.628),
      Offset(0.59, 0.543),
      Offset(0.551, 0.455),
      Offset(0.482, 0.423),
      Offset(0.385, 0.423),
      Offset(0.343, 0.354),
      Offset(0.298, 0.269),
      Offset(0.21, 0.23),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 30,
    minAlt: 600,
    maxAlt: 830,
  ),
  scene: ScenicSpec(
    seed: 11091,
    biome: ScenicBiome.sahyadri,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.fort,
      ScenicFeature.mist,
    },
  ),
  summary: 'A rough plateau track from Lonavala to the village under Rajmachi',
  description:
      'From the Tungarli dam above Lonavala a dirt track runs out across the '
      'plateau, past farmhouses at first and then nothing but grass, rock and '
      'the odd grove of trees. It rolls more than it climbs, but the stones, '
      'ruts and stream crossings keep you busy the whole way. It ends at '
      'Udhewadi, a hamlet under the twin forts of Shrivardhan and Manaranjan, '
      'where someone always has chai on the boil.',
  tips: <String>[
    'In August the track is more stream than road. Expect mud, and carry the '
        'bike over the worst of it.',
    'Homestays in Udhewadi cook simple meals if you call ahead, and the walk '
        'up to Shrivardhan from the village is short.',
    'The old Kaleshwar temple sits by a pond just below the village. Leave the '
        'bike and walk down.',
    'On warm nights just before the rains, fireflies light up the trees around '
        'Rajmachi.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'rajmachi-trail-ride-tungarli',
      name: 'Tungarli lake',
      kind: HighlightKind.lake,
      at: 0.0,
      blurb:
          'The small reservoir on the hill above Lonavala, where the tarmac '
          'gives out and the track begins.',
      scene: ScenicSpec(
        seed: 11092,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.cyclist},
      ),
      saves: 230,
    ),
    Highlight(
      id: 'rajmachi-trail-ride-udhewadi',
      name: 'Udhewadi',
      kind: HighlightKind.village,
      at: 0.5,
      blurb:
          'A hamlet in the saddle under Rajmachi’s twin forts, with homestays, '
          'a tea stall and the forts close enough to walk up after lunch.',
      scene: ScenicSpec(
        seed: 11093,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.birds},
      ),
      saves: 610,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.gravel: 0.4,
    Surface.rocky: 0.3,
    Surface.trail: 0.2,
    Surface.asphalt: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.forestTrack: 0.8,
    WayType.singletrack: 0.1,
    WayType.road: 0.1,
  },
  rating: 4.5,
  ratingCount: 640,
  authorId: 'omkar',
);

const Tour _panshetTrailRide = Tour(
  id: 'panshet-trail-ride',
  name: 'Panshet backwaters loop',
  sport: Sport.mtb,
  regionId: 'sahyadri',
  place: 'Panshet dam',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1110,
      roughness: 0.32,
      forest: 0.55,
      // Only the reservoirs dip below this height, so nothing else floods.
      waterLevel: 0.06,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Panshet lake: hollows along the drowned valley, widest and deepest at
        // the dam.
        Landform(0.82, 0.64, radius: 0.036, height: -0.62),
        Landform(0.746, 0.649, radius: 0.036, height: -0.61),
        Landform(0.672, 0.658, radius: 0.035, height: -0.6),
        Landform(0.6, 0.645, radius: 0.035, height: -0.59),
        Landform(0.528, 0.627, radius: 0.034, height: -0.59),
        Landform(0.455, 0.631, radius: 0.034, height: -0.58),
        Landform(0.383, 0.649, radius: 0.033, height: -0.57),
        Landform(0.311, 0.654, radius: 0.033, height: -0.56),
        Landform(0.237, 0.641, radius: 0.032, height: -0.55),
        Landform(0.164, 0.634, radius: 0.032, height: -0.54),
        Landform(0.092, 0.652, radius: 0.031, height: -0.54),
        Landform(0.02, 0.67, radius: 0.031, height: -0.53),
        // Arms of the lake reaching up side valleys.
        Landform(0.5, 0.63, radius: 0.025, height: -0.32),
        Landform(0.51, 0.68, radius: 0.025, height: -0.32),
        Landform(0.52, 0.73, radius: 0.025, height: -0.32),
        Landform(0.53, 0.78, radius: 0.025, height: -0.32),
        Landform(0.3, 0.65, radius: 0.022, height: -0.3),
        Landform(0.283, 0.697, radius: 0.022, height: -0.3),
        Landform(0.267, 0.743, radius: 0.022, height: -0.3),
        Landform(0.25, 0.79, radius: 0.022, height: -0.3),
        // Varasgaon lake over the ridge to the north.
        Landform(0.8, 0.22, radius: 0.032, height: -0.62),
        Landform(0.739, 0.209, radius: 0.032, height: -0.61),
        Landform(0.678, 0.197, radius: 0.031, height: -0.61),
        Landform(0.616, 0.193, radius: 0.031, height: -0.6),
        Landform(0.554, 0.201, radius: 0.031, height: -0.59),
        Landform(0.493, 0.208, radius: 0.03, height: -0.58),
        Landform(0.431, 0.201, radius: 0.03, height: -0.58),
        Landform(0.37, 0.189, radius: 0.029, height: -0.57),
        Landform(0.309, 0.181, radius: 0.029, height: -0.56),
        Landform(0.247, 0.188, radius: 0.029, height: -0.56),
        Landform(0.185, 0.195, radius: 0.028, height: -0.55),
        Landform(0.123, 0.198, radius: 0.028, height: -0.54),
        Landform(0.062, 0.189, radius: 0.028, height: -0.53),
        Landform(0.0, 0.18, radius: 0.027, height: -0.53),
        // An arm of Varasgaon reaching north.
        Landform(0.48, 0.21, radius: 0.022, height: -0.36),
        Landform(0.47, 0.163, radius: 0.022, height: -0.36),
        Landform(0.46, 0.117, radius: 0.022, height: -0.36),
        Landform(0.45, 0.07, radius: 0.022, height: -0.36),
        // The ridge between the two lakes.
        Landform(0.5, 0.43, radius: 0.14, height: 0.28),
        Landform(0.3, 0.42, radius: 0.06, height: 0.12),
        Landform(0.66, 0.42, radius: 0.06, height: 0.12),
      ],
    ),
    points: <Offset>[
      Offset(0.9, 0.5),
      Offset(0.764, 0.543),
      Offset(0.617, 0.573),
      Offset(0.462, 0.578),
      Offset(0.329, 0.593),
      Offset(0.203, 0.544),
      Offset(0.156, 0.416),
      Offset(0.267, 0.313),
      Offset(0.334, 0.227),
      Offset(0.482, 0.263),
      Offset(0.601, 0.243),
      Offset(0.736, 0.271),
      Offset(0.856, 0.356),
    ],
    kind: RouteKind.loop,
    distanceKm: 26,
    minAlt: 590,
    maxAlt: 760,
  ),
  scene: ScenicSpec(
    seed: 11101,
    biome: ScenicBiome.lakeside,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.lake,
      ScenicFeature.birds,
    },
  ),
  summary: 'Dirt roads round the ridge between the Panshet and Varasgaon lakes',
  description:
      'The loop leaves the Panshet dam and follows the backwaters west on dirt '
      'roads and bits of singletrack, never far from the water. Far up the '
      'lake it turns north over the ridge and comes back along the Varasgaon '
      'shore, through villages and past the odd farmhouse, before a last climb '
      'takes you back over to the dam. After the rains it is green and muddy; '
      'by March it is dust and loose gravel.',
  tips: <String>[
    'Shops are few and far apart once you leave the dam. Carry food, water and '
        'a spare tube.',
    'Small streams cross the track after the rains. Check the depth before you '
        'ride in.',
    'Weekends bring boats and traffic to the Panshet side, but the Varasgaon '
        'shore stays quiet.',
  ],
  bestMonths: <int>[1, 2, 3, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'panshet-trail-ride-dam',
      name: 'Panshet dam',
      kind: HighlightKind.lake,
      at: 0.0,
      blurb:
          'The earth dam on the Ambi that burst while its lake was first '
          'filling and sent a flood through Pune. Rebuilt, it now holds one of '
          'the city’s reservoirs.',
      scene: ScenicSpec(
        seed: 11102,
        biome: ScenicBiome.lakeside,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 340,
    ),
    Highlight(
      id: 'panshet-trail-ride-ridge',
      name: 'Ridge between the lakes',
      kind: HighlightKind.viewpoint,
      at: 0.59,
      blurb:
          'The top of the climb over from Panshet, where Varasgaon lake opens '
          'out below you.',
      scene: ScenicSpec(
        seed: 11103,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.lake},
      ),
      saves: 420,
    ),
    Highlight(
      id: 'panshet-trail-ride-varasgaon-dam',
      name: 'Varasgaon dam',
      kind: HighlightKind.lake,
      at: 0.88,
      blurb:
          'The dam across the Mose river, its long wall a good place to stop '
          'before the last climb back over the ridge.',
      scene: ScenicSpec(
        seed: 11104,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 180,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.gravel: 0.45,
    Surface.trail: 0.25,
    Surface.asphalt: 0.2,
    Surface.rocky: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.forestTrack: 0.55,
    WayType.road: 0.25,
    WayType.singletrack: 0.2,
  },
  rating: 4.4,
  ratingCount: 310,
  authorId: 'kabir',
);

const Tour _sinhagadClimb = Tour(
  id: 'sinhagad-climb',
  name: 'Sinhagad ghat climb',
  sport: Sport.ride,
  regionId: 'sahyadri',
  place: 'Khadakwasla dam',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1111,
      roughness: 0.45,
      forest: 0.5,
      // Only the reservoirs dip below this height, so nothing else floods.
      waterLevel: 0.04,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Khadakwasla lake along the top of the map, the dam at its east end.
        Landform(0.7, 0.15, radius: 0.032, height: -0.5),
        Landform(0.636, 0.162, radius: 0.031, height: -0.48),
        Landform(0.571, 0.174, radius: 0.03, height: -0.47),
        Landform(0.507, 0.173, radius: 0.029, height: -0.45),
        Landform(0.443, 0.159, radius: 0.028, height: -0.44),
        Landform(0.379, 0.156, radius: 0.027, height: -0.42),
        Landform(0.316, 0.174, radius: 0.026, height: -0.4),
        Landform(0.253, 0.188, radius: 0.025, height: -0.39),
        Landform(0.189, 0.175, radius: 0.024, height: -0.37),
        Landform(0.125, 0.161, radius: 0.023, height: -0.36),
        Landform(0.062, 0.179, radius: 0.022, height: -0.34),
        Landform(0.0, 0.2, radius: 0.021, height: -0.33),
        // A creek running in from the south.
        Landform(0.3, 0.18, radius: 0.025, height: -0.35),
        Landform(0.313, 0.22, radius: 0.025, height: -0.35),
        Landform(0.327, 0.26, radius: 0.025, height: -0.35),
        Landform(0.34, 0.3, radius: 0.025, height: -0.35),
        // Sinhagad on its massif in the south-west.
        Landform(0.3, 0.8, radius: 0.12, height: 1.0),
        Landform(0.38, 0.78, radius: 0.06, height: 0.3),
        // The spur the ghat road climbs from Donje.
        Landform(0.52, 0.6, radius: 0.08, height: 0.25),
      ],
    ),
    points: <Offset>[
      Offset(0.8, 0.19),
      Offset(0.778, 0.183),
      Offset(0.678, 0.238),
      Offset(0.523, 0.243),
      Offset(0.5, 0.27),
      Offset(0.523, 0.328),
      Offset(0.52, 0.44),
      Offset(0.62, 0.55),
      Offset(0.46, 0.6),
      Offset(0.56, 0.68),
      Offset(0.4, 0.73),
      Offset(0.318, 0.79),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 42,
    minAlt: 580,
    maxAlt: 1290,
  ),
  scene: ScenicSpec(
    seed: 11111,
    biome: ScenicBiome.sahyadri,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.fort,
      ScenicFeature.mist,
    },
  ),
  summary: 'Along the lake to Donje, then the hairpins up to Sinhagad',
  description:
      'Pune’s favourite test for the legs. You warm up beside Khadakwasla lake '
      'and through Donje, and then the ghat road starts climbing and keeps at '
      'it, bend after bend, until the walls of the fort appear above you. At '
      'the top there is curd, buttermilk and a view over the lake you rode '
      'along, and then the long, fast descent.',
  tips: <String>[
    'Go early, and on a weekday if you can. By mid-morning at weekends the '
        'ghat is full of cars and buses.',
    'The ghat road is narrow, with blind bends and grit on the corners. Keep '
        'your speed in check on the way down.',
    'Monkeys at the top go straight for anything in a jersey pocket.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'sinhagad-climb-khadakwasla',
      name: 'Khadakwasla dam',
      kind: HighlightKind.lake,
      at: 0.0,
      blurb:
          'The old stone dam that holds back Pune’s water, with a chowpatty of '
          'snack stalls along the road beside it.',
      scene: ScenicSpec(
        seed: 11112,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 640,
    ),
    Highlight(
      id: 'sinhagad-climb-donje',
      name: 'Donje',
      kind: HighlightKind.village,
      at: 0.13,
      blurb:
          'The last village before the climb starts in earnest, and the last '
          'shop for cold water.',
      scene: ScenicSpec(
        seed: 11113,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.fort},
      ),
      saves: 120,
    ),
    Highlight(
      id: 'sinhagad-climb-top',
      name: 'Sinhagad top',
      kind: HighlightKind.fort,
      at: 0.5,
      blurb:
          'The car park under the Pune Darwaza, where the climb ends at a row '
          'of stalls selling curd in clay pots, bhaji and lemon sherbet.',
      scene: ScenicSpec(
        seed: 11114,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.cyclist},
      ),
      saves: 1580,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 1.0},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.7,
  ratingCount: 2240,
  authorId: 'kabir',
);

const Tour _lavasaRide = Tour(
  id: 'lavasa-ride',
  name: 'Pune to Lavasa over Temghar',
  sport: Sport.ride,
  regionId: 'sahyadri',
  place: 'Chandani Chowk, Pune',
  difficulty: Difficulty.hard,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1112,
      roughness: 0.5,
      forest: 0.5,
      // Only the reservoirs dip below this height, so nothing else floods.
      waterLevel: 0.03,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The Mutha valley west of Pune.
        Landform(0.7, 0.36, radius: 0.13, height: -0.25),
        // Temghar lake, the dam at its north-east end.
        Landform(0.52, 0.36, radius: 0.03, height: -0.6),
        Landform(0.47, 0.397, radius: 0.029, height: -0.59),
        Landform(0.416, 0.427, radius: 0.029, height: -0.58),
        Landform(0.357, 0.445, radius: 0.028, height: -0.57),
        Landform(0.3, 0.47, radius: 0.028, height: -0.56),
        Landform(0.244, 0.498, radius: 0.027, height: -0.55),
        Landform(0.182, 0.495, radius: 0.027, height: -0.54),
        Landform(0.12, 0.49, radius: 0.026, height: -0.53),
        // The ridge between Temghar and the Lavasa valley.
        Landform(0.4, 0.61, radius: 0.1, height: 0.6),
        Landform(0.26, 0.63, radius: 0.08, height: 0.5),
        Landform(0.54, 0.6, radius: 0.07, height: 0.35),
        // Varasgaon lake, with Lavasa on its shore.
        Landform(0.8, 0.84, radius: 0.032, height: -0.52),
        Landform(0.74, 0.829, radius: 0.031, height: -0.5),
        Landform(0.679, 0.817, radius: 0.03, height: -0.49),
        Landform(0.619, 0.814, radius: 0.029, height: -0.47),
        Landform(0.558, 0.825, radius: 0.028, height: -0.46),
        Landform(0.498, 0.837, radius: 0.027, height: -0.44),
        Landform(0.438, 0.831, radius: 0.026, height: -0.43),
        Landform(0.378, 0.818, radius: 0.025, height: -0.41),
        Landform(0.318, 0.816, radius: 0.024, height: -0.4),
        Landform(0.259, 0.833, radius: 0.023, height: -0.38),
        Landform(0.2, 0.85, radius: 0.022, height: -0.36),
        // Arms of the lake reaching up side valleys.
        Landform(0.56, 0.83, radius: 0.022, height: -0.34),
        Landform(0.573, 0.87, radius: 0.022, height: -0.34),
        Landform(0.587, 0.91, radius: 0.022, height: -0.34),
        Landform(0.6, 0.95, radius: 0.022, height: -0.34),
        Landform(0.4, 0.82, radius: 0.018, height: -0.3),
        Landform(0.39, 0.78, radius: 0.018, height: -0.3),
        Landform(0.38, 0.74, radius: 0.018, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.9, 0.28),
      Offset(0.848, 0.308),
      Offset(0.793, 0.313),
      Offset(0.74, 0.32),
      Offset(0.608, 0.353),
      Offset(0.56, 0.31),
      Offset(0.578, 0.373),
      Offset(0.52, 0.46),
      Offset(0.44, 0.53),
      Offset(0.5, 0.58),
      Offset(0.4, 0.64),
      Offset(0.383, 0.748),
      Offset(0.31, 0.77),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 96,
    minAlt: 560,
    maxAlt: 1060,
  ),
  scene: ScenicSpec(
    seed: 11121,
    biome: ScenicBiome.lakeside,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.lake,
      ScenicFeature.mist,
    },
  ),
  summary: 'A long road day over the Temghar ghat to the lake town of Lavasa',
  description:
      'Leave the city at Chandani Chowk and roll west up the Mutha valley, '
      'past fields and new farmhouses, to the dam at Temghar. From there the '
      'road climbs in long loops to a windy ridge top, then drops in a string '
      'of hairpins to the pastel town of Lavasa on the Varasgaon lake. '
      'Everything you came down you climb again on the way home, so keep '
      'something back.',
  tips: <String>[
    'Leave at first light. Traffic out of the city builds quickly after '
        'breakfast.',
    'There are tea stalls at the top of the ghat and cafes on the Lavasa '
        'promenade, but little in between. Carry food.',
    'The drop to Lavasa is steep, with tight hairpins. Check your brakes '
        'before you start down and watch for gravel in the corners.',
    'In the monsoon the ghat is wrapped in cloud and streaming with '
        'waterfalls. Ride with lights.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'lavasa-ride-temghar',
      name: 'Temghar dam',
      kind: HighlightKind.lake,
      at: 0.175,
      blurb:
          'The dam on the Mutha where the valley road ends and the ghat '
          'begins. Its lake is one of the reservoirs that keep Pune’s taps '
          'running.',
      scene: ScenicSpec(
        seed: 11122,
        biome: ScenicBiome.lakeside,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.mist},
      ),
      saves: 260,
    ),
    Highlight(
      id: 'lavasa-ride-ghat-top',
      name: 'Temghar ghat top',
      kind: HighlightKind.pass,
      at: 0.39,
      blurb:
          'A windy shoulder at the top of the climb, with a tea stall, a view '
          'back down the valley and the whole descent to Lavasa still to come.',
      scene: ScenicSpec(
        seed: 11123,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.mist},
      ),
      saves: 540,
    ),
    Highlight(
      id: 'lavasa-ride-lakefront',
      name: 'Lavasa lakefront',
      kind: HighlightKind.lake,
      at: 0.5,
      blurb:
          'A promenade of pastel buildings on the shore of the Varasgaon lake, '
          'with cafes to refuel at before the climb back.',
      scene: ScenicSpec(
        seed: 11124,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 720,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 1.0},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.5,
  ratingCount: 870,
  authorId: 'kabir',
);

const Tour _tamhiniRide = Tour(
  id: 'tamhini-ride',
  name: 'Mulshi to Tamhini Ghat',
  sport: Sport.ride,
  regionId: 'sahyadri',
  place: 'Mulshi dam',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1113,
      roughness: 0.6,
      forest: 0.6,
      // Only the reservoirs dip below this height, so nothing else floods.
      waterLevel: 0.06,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Mulshi lake, the dam at its east end.
        Landform(0.82, 0.2, radius: 0.036, height: -0.6),
        Landform(0.751, 0.22, radius: 0.036, height: -0.59),
        Landform(0.682, 0.239, radius: 0.035, height: -0.59),
        Landform(0.612, 0.225, radius: 0.035, height: -0.58),
        Landform(0.542, 0.21, radius: 0.034, height: -0.57),
        Landform(0.478, 0.241, radius: 0.034, height: -0.56),
        Landform(0.413, 0.269, radius: 0.033, height: -0.56),
        Landform(0.342, 0.259, radius: 0.033, height: -0.55),
        Landform(0.272, 0.253, radius: 0.032, height: -0.54),
        Landform(0.206, 0.282, radius: 0.032, height: -0.53),
        Landform(0.14, 0.31, radius: 0.032, height: -0.53),
        Landform(0.07, 0.295, radius: 0.031, height: -0.52),
        Landform(0.0, 0.28, radius: 0.031, height: -0.51),
        // An arm of the lake reaching north.
        Landform(0.54, 0.22, radius: 0.025, height: -0.32),
        Landform(0.533, 0.17, radius: 0.025, height: -0.32),
        Landform(0.527, 0.12, radius: 0.025, height: -0.32),
        Landform(0.52, 0.07, radius: 0.025, height: -0.32),
        // The Tamhini plateau rising to the ghat edge.
        Landform(0.24, 0.74, radius: 0.2, height: 0.3),
        // The ghat falling away to the Konkan beyond it.
        Landform(-0.2, 1.0, radius: 0.2, height: -0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.86, 0.26),
      Offset(0.766, 0.267),
      Offset(0.673, 0.293),
      Offset(0.614, 0.305),
      Offset(0.529, 0.278),
      Offset(0.44, 0.315),
      Offset(0.411, 0.406),
      Offset(0.354, 0.486),
      Offset(0.303, 0.566),
      Offset(0.265, 0.655),
      Offset(0.268, 0.751),
      Offset(0.267, 0.85),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 54,
    minAlt: 560,
    maxAlt: 720,
  ),
  scene: ScenicSpec(
    seed: 11131,
    biome: ScenicBiome.sahyadri,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.waterfall,
      ScenicFeature.mist,
    },
  ),
  summary: 'Along the Mulshi lake and up to the waterfalls of Tamhini',
  description:
      'From the Mulshi dam the road follows the long, winding lake west, '
      'through villages and past bays that fill with mist on monsoon mornings. '
      'Beyond the head of the lake it climbs gently onto the Tamhini plateau, '
      'where waterfalls come down the cliffs on both sides of the road. The '
      'turnaround is the top of the ghat, just before the road plunges to the '
      'Konkan.',
  tips: <String>[
    'Monsoon weekends bring heavy traffic and crowds at every waterfall. A '
        'weekday morning is a different ride.',
    'The road breaks up in the rains, and potholes hide under the puddles.',
    'Stop for vada pav and tea at the stalls by the lake on the way back.',
  ],
  bestMonths: <int>[7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'tamhini-ride-mulshi-dam',
      name: 'Mulshi dam',
      kind: HighlightKind.lake,
      at: 0.0,
      blurb:
          'The dam that holds back the Mula, built to send its water down '
          'through the hills to the power station at Bhira.',
      scene: ScenicSpec(
        seed: 11132,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.mist},
      ),
      saves: 410,
    ),
    Highlight(
      id: 'tamhini-ride-waterfalls',
      name: 'Tamhini waterfalls',
      kind: HighlightKind.waterfall,
      at: 0.45,
      blurb:
          'All through the monsoon the cliffs above the road stream with '
          'waterfalls, some close enough to ride through the spray.',
      scene: ScenicSpec(
        seed: 11133,
        biome: ScenicBiome.sahyadri,
        features: <ScenicFeature>{
          ScenicFeature.waterfall,
          ScenicFeature.cyclist,
        },
      ),
      saves: 1360,
    ),
    Highlight(
      id: 'tamhini-ride-ghat',
      name: 'Tamhini ghat',
      kind: HighlightKind.pass,
      at: 0.5,
      blurb:
          'The edge of the plateau, where the road tips over towards Kolad and '
          'the Konkan.',
      scene: ScenicSpec(
        seed: 11134,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.birds},
      ),
      saves: 690,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 1.0},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.6,
  ratingCount: 1120,
  authorId: 'rohan',
);

const Tour _khadakwaslaSpin = Tour(
  id: 'khadakwasla-spin',
  name: 'Khadakwasla lakeside spin',
  sport: Sport.ride,
  regionId: 'sahyadri',
  place: 'Khadakwasla dam',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1114,
      // Gentle ground, so the shore road stays nearly level.
      roughness: 0.12,
      forest: 0.4,
      // Only the reservoirs dip below this height, so nothing else floods.
      waterLevel: 0.08,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // Khadakwasla lake: the drowned Mutha valley, the dam at its east end.
        Landform(0.84, 0.52, radius: 0.04, height: -0.48),
        Landform(0.764, 0.515, radius: 0.039, height: -0.46),
        Landform(0.687, 0.51, radius: 0.037, height: -0.45),
        Landform(0.611, 0.516, radius: 0.036, height: -0.43),
        Landform(0.535, 0.523, radius: 0.034, height: -0.41),
        Landform(0.458, 0.529, radius: 0.033, height: -0.39),
        Landform(0.382, 0.527, radius: 0.031, height: -0.38),
        Landform(0.305, 0.524, radius: 0.03, height: -0.36),
        Landform(0.229, 0.521, radius: 0.028, height: -0.34),
        Landform(0.152, 0.525, radius: 0.027, height: -0.32),
        Landform(0.076, 0.532, radius: 0.025, height: -0.31),
        Landform(0.0, 0.54, radius: 0.024, height: -0.29),
        // Creeks running in from the south.
        Landform(0.45, 0.53, radius: 0.025, height: -0.3),
        Landform(0.46, 0.577, radius: 0.025, height: -0.3),
        Landform(0.47, 0.623, radius: 0.025, height: -0.3),
        Landform(0.48, 0.67, radius: 0.025, height: -0.3),
        Landform(0.25, 0.53, radius: 0.022, height: -0.28),
        Landform(0.233, 0.573, radius: 0.022, height: -0.28),
        Landform(0.217, 0.617, radius: 0.022, height: -0.28),
        Landform(0.2, 0.66, radius: 0.022, height: -0.28),
        // Sinhagad on the southern skyline.
        Landform(0.5, 1.08, radius: 0.16, height: 1.4),
        // The long, even slope behind the north shore.
        Landform(0.5, 0.15, radius: 0.22, height: 0.3),
      ],
    ),
    points: <Offset>[
      Offset(0.844, 0.478),
      Offset(0.787, 0.474),
      Offset(0.73, 0.472),
      Offset(0.676, 0.486),
      Offset(0.621, 0.497),
      Offset(0.564, 0.495),
      Offset(0.507, 0.498),
      Offset(0.452, 0.482),
      Offset(0.394, 0.478),
      Offset(0.337, 0.484),
      Offset(0.28, 0.479),
      Offset(0.223, 0.479),
      Offset(0.14, 0.41),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 24,
    minAlt: 570,
    maxAlt: 640,
  ),
  scene: ScenicSpec(
    seed: 11141,
    biome: ScenicBiome.lakeside,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.cyclist,
      ScenicFeature.lake,
      ScenicFeature.birds,
    },
  ),
  summary: 'An easy morning roll along the north shore of Khadakwasla lake',
  description:
      'The flattest ride near Pune: out from the dam along the north shore of '
      'the lake, through Kudje and on between fields and the water, then back '
      'the same way. Sinhagad sits across the lake the whole time, and on '
      'still mornings its reflection lies on the water. Come back to the dam '
      'for roasted corn and chai at the chowpatty.',
  tips: <String>[
    'Early mornings are calm and cool; by mid-morning the road fills with cars '
        'heading out of town.',
    'When the dam gates are open in the monsoon, the spillway is worth a stop '
        'on the way back.',
    'Watch for cattle and tractors on the road through the villages.',
  ],
  bestMonths: <int>[1, 2, 6, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'khadakwasla-spin-chowpatty',
      name: 'Khadakwasla chowpatty',
      kind: HighlightKind.cafe,
      at: 0.0,
      blurb:
          'A string of stalls along the road by the dam, selling roasted corn, '
          'bhaji and chai to half of Pune on a weekend evening.',
      scene: ScenicSpec(
        seed: 11142,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 880,
    ),
    Highlight(
      id: 'khadakwasla-spin-kudje',
      name: 'Kudje',
      kind: HighlightKind.village,
      at: 0.24,
      blurb:
          'A village on the north shore where the road runs right along the '
          'water and herons work the shallows.',
      scene: ScenicSpec(
        seed: 11143,
        biome: ScenicBiome.lakeside,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.cyclist},
      ),
      saves: 140,
    ),
    Highlight(
      id: 'khadakwasla-spin-sinhagad-view',
      name: 'Sinhagad view',
      kind: HighlightKind.viewpoint,
      at: 0.5,
      blurb:
          'The turnaround, on a rise above the lake, with Sinhagad across the '
          'water and its ghat road zigzagging up the side.',
      scene: ScenicSpec(
        seed: 11144,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.fort},
      ),
      saves: 470,
    ),
  ],
  surfaces: <Surface, double>{Surface.asphalt: 1.0},
  wayTypes: <WayType, double>{WayType.road: 1.0},
  rating: 4.3,
  ratingCount: 760,
  authorId: 'kabir',
);

const Tour _vetalTekdiRun = Tour(
  id: 'vetal-tekdi-run',
  name: 'Vetal Tekdi trail loop',
  sport: Sport.run,
  regionId: 'sahyadri',
  place: 'Law College Road, Pune',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1115,
      roughness: 0.4,
      forest: 0.45,
      look: TerrainLook.dry,
      landforms: <Landform>[
        // The tekdi itself, a broad hill in the middle of the city.
        Landform(0.5, 0.5, radius: 0.22, height: 0.5),
        // Its highest knoll, where the temple is.
        Landform(0.42, 0.45, radius: 0.08, height: 0.15),
        // A lesser knoll in the east, so the loop rolls instead of making one
        // long climb.
        Landform(0.72, 0.32, radius: 0.06, height: 0.15),
      ],
    ),
    points: <Offset>[
      Offset(0.86, 0.26),
      Offset(0.706, 0.268),
      Offset(0.561, 0.313),
      Offset(0.456, 0.41),
      Offset(0.371, 0.536),
      Offset(0.314, 0.679),
      Offset(0.408, 0.708),
      Offset(0.559, 0.683),
      Offset(0.7, 0.68),
      Offset(0.791, 0.555),
      Offset(0.823, 0.407),
    ],
    kind: RouteKind.loop,
    distanceKm: 7.5,
    minAlt: 600,
    maxAlt: 800,
  ),
  scene: ScenicSpec(
    seed: 11151,
    biome: ScenicBiome.city,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.birds},
  ),
  summary: 'Dirt paths over the highest hill in the city, past the old quarry',
  description:
      'Vetal Tekdi is one of the last wild hills inside Pune, rough and rocky, '
      'with the city humming all round it. The loop climbs from the Law '
      'College Road side on dusty paths to the Vetal Baba temple on the top, '
      'drops past the old quarry lake and swings back through planted woods '
      'full of birds. At dawn it belongs to walkers, runners and peacocks; by '
      'full daylight it is hot and bare.',
  tips: <String>[
    'Go at first light. There is little shade on the top and it heats up '
        'quickly.',
    'Paths cross the hill in every direction and they all look alike. Follow '
        'the main dirt road if you lose the loop.',
    'People have fought for years to keep roads off this hill. Stay on the '
        'paths and leave no litter.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'vetal-tekdi-run-temple',
      name: 'Vetal Baba temple',
      kind: HighlightKind.temple,
      at: 0.36,
      blurb:
          'A small shrine on the highest point of the hill, with the whole '
          'city spread out around it.',
      scene: ScenicSpec(
        seed: 11152,
        biome: ScenicBiome.city,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.birds},
      ),
      saves: 560,
    ),
    Highlight(
      id: 'vetal-tekdi-run-quarry',
      name: 'Quarry lake',
      kind: HighlightKind.lake,
      at: 0.4,
      blurb:
          'An old stone quarry flooded into a small, deep lake under sheer '
          'walls. Peacocks call from the scrub around it in the mornings.',
      scene: ScenicSpec(
        seed: 11153,
        biome: ScenicBiome.city,
        features: <ScenicFeature>{ScenicFeature.lake, ScenicFeature.birds},
      ),
      saves: 730,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.55,
    Surface.gravel: 0.25,
    Surface.rocky: 0.2,
  },
  wayTypes: <WayType, double>{WayType.footpath: 0.6, WayType.forestTrack: 0.4},
  rating: 4.4,
  ratingCount: 1340,
  authorId: 'gauri',
);

const Tour _taljaiRun = Tour(
  id: 'taljai-run',
  name: 'Taljai forest loop',
  sport: Sport.run,
  regionId: 'sahyadri',
  place: 'Taljai, Pune',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 1116,
      roughness: 0.35,
      forest: 0.55,
      look: TerrainLook.dry,
      landforms: <Landform>[
        // The low plateau of Taljai; the loop runs round its flanks and over
        // the top.
        Landform(0.5, 0.48, radius: 0.25, height: 0.35),
      ],
    ),
    points: <Offset>[
      Offset(0.3, 0.78),
      Offset(0.308, 0.632),
      Offset(0.283, 0.488),
      Offset(0.351, 0.388),
      Offset(0.468, 0.297),
      Offset(0.575, 0.28),
      Offset(0.676, 0.391),
      Offset(0.756, 0.505),
      Offset(0.673, 0.627),
      Offset(0.576, 0.736),
      Offset(0.442, 0.803),
    ],
    kind: RouteKind.loop,
    distanceKm: 6,
    minAlt: 620,
    maxAlt: 700,
  ),
  scene: ScenicSpec(
    seed: 11161,
    biome: ScenicBiome.city,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{ScenicFeature.hiker, ScenicFeature.birds},
  ),
  summary: 'An easy forest loop over the Taljai plateau in south Pune',
  description:
      'Taljai is south Pune’s back garden, a low plateau of planted forest and '
      'open grassland between Sahakar Nagar and Dhankawadi. The loop starts by '
      'the Taljai temple, winds up through the trees onto the open pathar and '
      'comes back round on soft dirt paths under the canopy. It is gentle '
      'enough to run every day, and plenty of people do.',
  tips: <String>[
    'In the monsoon the paths fill with snails and frogs. Watch your feet.',
    'Carry water in summer; there is none along the loop.',
    'Mornings are busy with walkers until breakfast. Evenings are quieter, '
        'with bats out over the trees at dusk.',
  ],
  bestMonths: <int>[1, 2, 7, 8, 9, 10, 11, 12],
  highlights: <Highlight>[
    Highlight(
      id: 'taljai-run-temple',
      name: 'Taljai temple',
      kind: HighlightKind.temple,
      at: 0.0,
      blurb:
          'The temple of Taljai Mata at the foot of the hill, where most '
          'walkers park and start.',
      scene: ScenicSpec(
        seed: 11162,
        biome: ScenicBiome.city,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.birds},
      ),
      saves: 320,
    ),
    Highlight(
      id: 'taljai-run-pathar',
      name: 'Taljai pathar',
      kind: HighlightKind.meadow,
      at: 0.39,
      blurb:
          'The open, grassy top of the plateau, green in the rains and gold by '
          'winter, with Parvati and the city below.',
      scene: ScenicSpec(
        seed: 11163,
        biome: ScenicBiome.city,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.birds, ScenicFeature.hiker},
      ),
      saves: 450,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.6,
    Surface.gravel: 0.25,
    Surface.grass: 0.15,
  },
  wayTypes: <WayType, double>{WayType.footpath: 0.7, WayType.forestTrack: 0.3},
  rating: 4.3,
  ratingCount: 820,
  authorId: 'gauri',
);
