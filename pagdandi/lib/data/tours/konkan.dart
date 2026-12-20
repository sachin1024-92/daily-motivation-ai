import 'dart:ui' show Offset;

import 'package:pagdandi/core/models.dart';

/// Routes of the Konkan coast in Karnataka and Goa: the coves south of
/// Gokarna, the coast road of Canacona and the river island of Divar, in
/// catalogue order.
final List<Tour> kKonkanTours = List<Tour>.unmodifiable(<Tour>[
  _gokarnaBeaches,
  _caboDeRama,
  _divarIsland,
]);

const Tour _gokarnaBeaches = Tour(
  id: 'gokarna-beaches',
  name: 'Gokarna beach trail',
  sport: Sport.hike,
  regionId: 'konkan',
  place: 'Kudle Beach, Gokarna',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 6101,
      roughness: 0.35,
      waterLevel: 0.2,
      forest: 0.35,
      look: TerrainLook.coastal,
      landforms: <Landform>[
        // The Arabian Sea, shelving steeply off the coast to the west.
        Landform(0.02, -0.1, radius: 0.15, height: -1.6),
        Landform(0.02, 0.1, radius: 0.15, height: -1.6),
        Landform(0.02, 0.3, radius: 0.15, height: -1.6),
        Landform(0.02, 0.5, radius: 0.15, height: -1.6),
        Landform(0.02, 0.7, radius: 0.15, height: -1.6),
        Landform(0.02, 0.9, radius: 0.15, height: -1.6),
        Landform(0.02, 1.1, radius: 0.15, height: -1.6),
        // The wooded hills behind the coast.
        Landform(0.85, 0.5, radius: 0.3, height: 0.25),
        // Laterite headlands between the coves.
        Landform(0.33, 0.28, radius: 0.04, height: 0.4),
        Landform(0.41, 0.28, radius: 0.05, height: 0.25),
        Landform(0.32, 0.54, radius: 0.04, height: 0.4),
        Landform(0.4, 0.54, radius: 0.05, height: 0.25),
        Landform(0.33, 0.78, radius: 0.04, height: 0.4),
        Landform(0.41, 0.78, radius: 0.05, height: 0.25),
        // Kudle, Om, Half Moon and Paradise.
        Landform(0.37, 0.14, radius: 0.035, height: -0.25),
        Landform(0.36, 0.42, radius: 0.035, height: -0.25),
        Landform(0.36, 0.66, radius: 0.03, height: -0.25),
        Landform(0.37, 0.9, radius: 0.03, height: -0.25),
      ],
    ),
    points: <Offset>[
      Offset(0.395, 0.156),
      Offset(0.308, 0.258),
      Offset(0.323, 0.328),
      Offset(0.388, 0.378),
      Offset(0.391, 0.405),
      Offset(0.393, 0.453),
      Offset(0.303, 0.528),
      Offset(0.39, 0.649),
      Offset(0.398, 0.713),
      Offset(0.328, 0.788),
      Offset(0.403, 0.853),
      Offset(0.407, 0.887),
    ],
    kind: RouteKind.pointToPoint,
    distanceKm: 9,
    minAlt: 0,
    maxAlt: 90,
  ),
  scene: ScenicSpec(
    seed: 61011,
    biome: ScenicBiome.coast,
    time: ScenicTime.golden,
    features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.hiker},
  ),
  summary: 'Over laterite headlands from Kudle to Paradise Beach',
  description:
      'The walk starts on the sand at Kudle and climbs over a laterite '
      'headland to Om Beach, two curves of sand joined by a rocky spine. '
      'Beyond Om the path gets wilder, hugging the cliff edge above the surf '
      'and dipping through scrub to the small crescent of Half Moon. The last '
      'climb is the highest of the day, a rough scramble over the rocks to '
      'Paradise, a strip of sand with no road, from where boats carry tired '
      'walkers back.',
  tips: <String>[
    'Start early: there is little shade on the headlands, and the laterite '
        'holds the heat by noon.',
    'Om to Half Moon is the finest stretch and the most exposed. Do not try '
        'it after dark or in the monsoon.',
    'Boats run back from Half Moon and Paradise; agree on the fare before you '
        'climb in.',
    'Carry water. You can buy chai and lime soda at Kudle and Om, but not '
        'much beyond.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2, 3],
  highlights: <Highlight>[
    Highlight(
      id: 'gokarna-beaches-kudle',
      name: 'Kudle Beach',
      kind: HighlightKind.beach,
      at: 0.0,
      blurb:
          'A long, calm bay below the cliffs south of Gokarna town, lined with '
          'cafes and guesthouses. Swim here before setting off; the coves '
          'further south are rougher.',
      scene: ScenicSpec(
        seed: 61012,
        biome: ScenicBiome.coast,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.palms},
      ),
      saves: 1240,
    ),
    Highlight(
      id: 'gokarna-beaches-om',
      name: 'Om Beach',
      kind: HighlightKind.beach,
      at: 0.34,
      blurb:
          'Two linked coves whose outline is said to trace the sacred '
          'syllable Om. A road reaches it, so it is the busiest beach on the '
          'walk.',
      scene: ScenicSpec(
        seed: 61013,
        biome: ScenicBiome.coast,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.birds},
      ),
      saves: 2380,
    ),
    Highlight(
      id: 'gokarna-beaches-half-moon',
      name: 'Half Moon Beach',
      kind: HighlightKind.beach,
      at: 0.68,
      blurb:
          'A small crescent of sand under wooded slopes, reached only on foot '
          'or by boat. The path down to it from the headland is steep and '
          'loose.',
      scene: ScenicSpec(
        seed: 61014,
        biome: ScenicBiome.coast,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 1610,
    ),
    Highlight(
      id: 'gokarna-beaches-paradise',
      name: 'Paradise Beach',
      kind: HighlightKind.beach,
      at: 1.0,
      blurb:
          'The last cove, wild and rocky, with no road and often nobody else '
          'on it. Boats from Gokarna call here to take walkers back.',
      scene: ScenicSpec(
        seed: 61015,
        biome: ScenicBiome.coast,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.palms},
      ),
      saves: 1390,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.trail: 0.4,
    Surface.sand: 0.35,
    Surface.rocky: 0.25,
  },
  wayTypes: <WayType, double>{
    WayType.footpath: 0.85,
    WayType.road: 0.15,
  },
  rating: 4.7,
  ratingCount: 2640,
  authorId: 'ananya',
);

const Tour _caboDeRama = Tour(
  id: 'cabo-de-rama-ride',
  name: 'Palolem to Cabo de Rama',
  sport: Sport.ride,
  regionId: 'konkan',
  place: 'Palolem',
  difficulty: Difficulty.moderate,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 6154,
      roughness: 0.4,
      waterLevel: 0.2,
      forest: 0.4,
      look: TerrainLook.coastal,
      landforms: <Landform>[
        // The Arabian Sea.
        Landform(-0.25, 0.0, radius: 0.3, height: -2.0),
        Landform(-0.25, 0.5, radius: 0.3, height: -2.0),
        Landform(-0.2, 1.0, radius: 0.3, height: -2.0),
        // The headland of Cabo de Rama and the neck that joins it to the
        // coast.
        Landform(0.2, 0.16, radius: 0.07, height: 1.0),
        Landform(0.28, 0.17, radius: 0.06, height: 0.5),
        // The bays of Agonda and Palolem.
        Landform(0.32, 0.55, radius: 0.06, height: -0.3),
        Landform(0.36, 0.86, radius: 0.06, height: -0.3),
        // Laterite hills and plateaus inland, rising towards the Ghats.
        Landform(0.6, 0.72, radius: 0.12, height: 0.3),
        Landform(0.55, 0.36, radius: 0.12, height: 0.35),
        Landform(1.0, 0.45, radius: 0.18, height: 0.6),
        Landform(1.05, 0.85, radius: 0.15, height: 0.5),
      ],
    ),
    points: <Offset>[
      Offset(0.434, 0.827),
      Offset(0.52, 0.72),
      Offset(0.418, 0.553),
      Offset(0.404, 0.547),
      Offset(0.428, 0.513),
      Offset(0.443, 0.448),
      Offset(0.48, 0.36),
      Offset(0.398, 0.253),
      Offset(0.248, 0.178),
      Offset(0.239, 0.162),
    ],
    kind: RouteKind.outAndBack,
    distanceKm: 50,
    minAlt: 5,
    maxAlt: 130,
  ),
  scene: ScenicSpec(
    seed: 61021,
    biome: ScenicBiome.coast,
    time: ScenicTime.golden,
    features: <ScenicFeature>{
      ScenicFeature.fort,
      ScenicFeature.cyclist,
      ScenicFeature.palms,
    },
  ),
  summary: 'Coast road over laterite hills from Palolem to a cliff-top fort',
  description:
      'The ride leaves the palm-fringed bay of Palolem and climbs into the '
      'hills of Canacona, where the road threads through cashew orchards and '
      'villages with whitewashed chapels. It drops to the long, quiet sweep '
      'of Agonda, then climbs again over open red-earth plateaus where '
      'buffaloes graze among the rocks. At the end the walls of Cabo de Rama '
      'stand on a headland above the sea, with the small church of Saint '
      'Anthony just inside the gate.',
  tips: <String>[
    'Ride north early, while the road is shaded and cool; the plateaus are '
        'hot and exposed by noon.',
    'Fill your bottles in Palolem and again in Agonda. Shops are few on the '
        'hill stretches.',
    'Cows and dogs sleep on the warm tarmac, often just round a blind bend. '
        'Take the descents gently.',
    'Walk the ramparts to the seaward side of the fort for the view, but '
        'keep back from the crumbling edge.',
  ],
  bestMonths: <int>[11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'cabo-de-rama-ride-palolem',
      name: 'Palolem Beach',
      kind: HighlightKind.beach,
      at: 0.0,
      blurb:
          'A crescent bay ringed by coconut palms, busy with fishing boats and '
          'beach huts in season. Get going before the cafes open.',
      scene: ScenicSpec(
        seed: 61022,
        biome: ScenicBiome.coast,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.palms},
      ),
      saves: 1480,
    ),
    Highlight(
      id: 'cabo-de-rama-ride-agonda',
      name: 'Agonda Beach',
      kind: HighlightKind.beach,
      at: 0.2,
      blurb:
          'A long, quiet beach where olive ridley turtles come ashore to nest '
          'in winter. The village behind it has good tea stops.',
      scene: ScenicSpec(
        seed: 61023,
        biome: ScenicBiome.coast,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.birds},
      ),
      saves: 960,
    ),
    Highlight(
      id: 'cabo-de-rama-ride-fort',
      name: 'Cabo de Rama Fort',
      kind: HighlightKind.fort,
      at: 0.5,
      blurb:
          'Laterite walls and old cannon on a headland high above the sea, '
          'with the small church of Saint Anthony inside the gate. Legend '
          'says Rama stayed here during his exile.',
      scene: ScenicSpec(
        seed: 61024,
        biome: ScenicBiome.coast,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.fort},
      ),
      saves: 1120,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 0.95,
    Surface.gravel: 0.05,
  },
  wayTypes: <WayType, double>{
    WayType.road: 1.0,
  },
  rating: 4.5,
  ratingCount: 340,
  authorId: 'joel',
);

const Tour _divarIsland = Tour(
  id: 'divar-island',
  name: 'Divar Island loop',
  sport: Sport.ride,
  regionId: 'konkan',
  place: 'Ribandar ferry',
  difficulty: Difficulty.easy,
  route: RouteSpec(
    terrain: TerrainSpec(
      seed: 6186,
      roughness: 0.25,
      waterLevel: 0.3,
      forest: 0.35,
      look: TerrainLook.lush,
      landforms: <Landform>[
        // The Mandovi and its creeks, all around the island.
        Landform(0.5, 0.5, radius: 0.55, height: -0.6),
        // Divar, long and low.
        Landform(0.3, 0.5, radius: 0.13, height: 0.6),
        Landform(0.5, 0.48, radius: 0.14, height: 0.6),
        Landform(0.7, 0.5, radius: 0.13, height: 0.6),
        // The hill at Piedade.
        Landform(0.62, 0.58, radius: 0.04, height: 0.8),
        // The mainland across the river, to the north and to the south.
        Landform(0.5, -0.15, radius: 0.18, height: 0.9),
        Landform(0.5, 1.15, radius: 0.18, height: 0.9),
      ],
    ),
    points: <Offset>[
      Offset(0.326, 0.641),
      Offset(0.358, 0.683),
      Offset(0.5, 0.63),
      Offset(0.623, 0.568),
      Offset(0.78, 0.48),
      Offset(0.55, 0.36),
      Offset(0.32, 0.38),
      Offset(0.163, 0.383),
      Offset(0.143, 0.493),
      Offset(0.158, 0.623),
    ],
    kind: RouteKind.loop,
    distanceKm: 18,
    minAlt: 2,
    maxAlt: 60,
  ),
  scene: ScenicSpec(
    seed: 61031,
    biome: ScenicBiome.coast,
    time: ScenicTime.dawn,
    features: <ScenicFeature>{
      ScenicFeature.palms,
      ScenicFeature.cyclist,
      ScenicFeature.birds,
    },
  ),
  summary: 'A quiet island loop of paddy, mangroves and old Goan houses',
  description:
      'The ferry from Ribandar chugs across the Mandovi to an island of '
      'narrow lanes and very little traffic. The loop follows those lanes '
      'past paddy fields, mangrove creeks and Portuguese-era houses with deep '
      'verandas and tiled roofs, and egrets lift off the fields as you pass. '
      'The only real climb comes early, a short ramp to the hilltop church at '
      'Piedade, which looks across the river to the towers of Old Goa.',
  tips: <String>[
    'Ferries run through the day but not late into the night; check the last '
        'crossing back to Ribandar before you set off.',
    'On the fourth Saturday of August the island holds Bonderam, a festival '
        'of flags and parades, and the ferries are packed.',
    'Shops are few once you leave Piedade, so carry water and a snack.',
    'Mosquitoes rise from the mangroves at dusk. Finish the loop before '
        'sunset or carry repellent.',
  ],
  bestMonths: <int>[10, 11, 12, 1, 2],
  highlights: <Highlight>[
    Highlight(
      id: 'divar-island-piedade',
      name: 'Piedade church hill',
      kind: HighlightKind.viewpoint,
      at: 0.21,
      blurb:
          'The Church of Our Lady of Compassion crowns the hill at Piedade. '
          'From its churchyard the view runs over the Mandovi to the domes '
          'and towers of Old Goa.',
      scene: ScenicSpec(
        seed: 61032,
        biome: ScenicBiome.coast,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.birds},
      ),
      saves: 640,
    ),
    Highlight(
      id: 'divar-island-naroa',
      name: 'Naroa',
      kind: HighlightKind.village,
      at: 0.33,
      blurb:
          'A quiet village at the eastern end of the island, with its own '
          'ferry jetty and lanes of old houses half hidden by trees.',
      scene: ScenicSpec(
        seed: 61033,
        biome: ScenicBiome.coast,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.palms},
      ),
      saves: 150,
    ),
    Highlight(
      id: 'divar-island-sao-mathias',
      name: 'Sao Mathias',
      kind: HighlightKind.village,
      at: 0.64,
      blurb:
          'A village of old houses and paddy fields at the western end of the '
          'island, gathered around its church.',
      scene: ScenicSpec(
        seed: 61034,
        biome: ScenicBiome.coast,
        time: ScenicTime.day,
        features: <ScenicFeature>{ScenicFeature.palms},
      ),
      saves: 210,
    ),
  ],
  surfaces: <Surface, double>{
    Surface.asphalt: 0.9,
    Surface.gravel: 0.1,
  },
  wayTypes: <WayType, double>{
    WayType.road: 1.0,
  },
  rating: 4.6,
  ratingCount: 420,
  authorId: 'joel',
);
