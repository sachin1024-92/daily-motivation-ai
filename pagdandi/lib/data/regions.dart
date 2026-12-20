import 'package:pagdandi/core/models.dart';

/// The seven parts of the country the catalogue is grouped by, the home
/// Sahyadri first and then in the order of `kTours`.
final List<Region> kRegions = List<Region>.unmodifiable(const <Region>[
  Region(
    id: 'sahyadri',
    name: 'Sahyadri',
    area: 'Maharashtra',
    blurb:
        'Flat-topped basalt hills, Maratha forts and deep green valleys on '
        'the doorstep of Pune and Mumbai. Go in the monsoon for waterfalls '
        'and cloud, or in winter for clear, cool mornings.',
    scene: ScenicSpec(
      seed: 71001,
      biome: ScenicBiome.sahyadri,
      time: ScenicTime.day,
      features: <ScenicFeature>{
        ScenicFeature.fort,
        ScenicFeature.waterfall,
        ScenicFeature.mist,
      },
    ),
  ),
  Region(
    id: 'dhauladhar',
    name: 'Dhauladhar',
    area: 'Himachal Pradesh',
    blurb:
        'A granite wall that rises straight out of the Kangra valley above '
        'Dharamshala and Bir, with oak and rhododendron on its flanks. Spring '
        'and autumn bring the clearest days; the monsoon here is long and '
        'very wet.',
    scene: ScenicSpec(
      seed: 71002,
      biome: ScenicBiome.himalaya,
      time: ScenicTime.golden,
      features: <ScenicFeature>{
        ScenicFeature.pines,
        ScenicFeature.prayerFlags,
        ScenicFeature.birds,
      },
    ),
  ),
  Region(
    id: 'garhwal',
    name: 'Garhwal',
    area: 'Uttarakhand',
    blurb:
        'Deep river valleys, oak forest and high meadows called bugyals under '
        'the snow peaks of western Uttarakhand. Spring and autumn for the '
        'views, winter for snow treks, the monsoon for the flowers.',
    scene: ScenicSpec(
      seed: 71003,
      biome: ScenicBiome.himalaya,
      time: ScenicTime.dawn,
      features: <ScenicFeature>{
        ScenicFeature.temple,
        ScenicFeature.pines,
        ScenicFeature.mist,
      },
    ),
  ),
  Region(
    id: 'satpura',
    name: 'Satpura',
    area: 'Madhya Pradesh',
    blurb:
        'Sal forest, red sandstone cliffs and cool plateau tops around '
        'Pachmarhi, and the marble gorge of the Narmada near Jabalpur. Best '
        'from October to March, when the days are mild and the falls still '
        'run.',
    scene: ScenicSpec(
      seed: 71004,
      biome: ScenicBiome.satpura,
      time: ScenicTime.golden,
      features: <ScenicFeature>{ScenicFeature.waterfall, ScenicFeature.birds},
    ),
  ),
  Region(
    id: 'western-ghats',
    name: 'Western Ghats',
    area: 'Karnataka, Kerala and Tamil Nadu',
    blurb:
        'Rolling shola grassland, rain forest and tea estates along the high '
        'spine of the south. Go between October and February, after the '
        'monsoon has turned everything green and before the grass dries.',
    scene: ScenicSpec(
      seed: 71005,
      biome: ScenicBiome.ghats,
      time: ScenicTime.dawn,
      features: <ScenicFeature>{ScenicFeature.mist, ScenicFeature.birds},
    ),
  ),
  Region(
    id: 'konkan',
    name: 'Konkan coast',
    area: 'Goa and Karnataka',
    blurb:
        'Laterite headlands, coconut groves and quiet coves between the Ghats '
        'and the Arabian Sea. November to February is dry and breezy; the '
        'monsoon is spectacular but the sea is rough.',
    scene: ScenicSpec(
      seed: 71006,
      biome: ScenicBiome.coast,
      time: ScenicTime.golden,
      features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.birds},
    ),
  ),
  Region(
    id: 'ladakh',
    name: 'Ladakh',
    area: 'Ladakh',
    blurb:
        'A high, dry desert of bare mountains, white monasteries and green '
        'oases along the Indus. Go in summer, when the high roads are open, '
        'and give the thin air a few slow days before anything strenuous.',
    scene: ScenicSpec(
      seed: 71007,
      biome: ScenicBiome.desert,
      time: ScenicTime.day,
      features: <ScenicFeature>{ScenicFeature.stupa, ScenicFeature.prayerFlags},
    ),
  ),
]);
