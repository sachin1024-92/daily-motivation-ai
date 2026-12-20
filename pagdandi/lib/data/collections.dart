import 'package:pagdandi/core/models.dart';

/// Hand-picked sets of catalogue routes, shown on Explore and between posts
/// in the feed. Every id in `tourIds` is a route of `kTours`.
final List<Collection> kCollections = List<Collection>.unmodifiable(
  const <Collection>[
    Collection(
      id: 'sahyadri-monsoon',
      title: 'Monsoon classics of the Sahyadri',
      subtitle: 'Waterfalls, cloud and a lot of mud',
      blurb:
          'When the rain arrives in June the hills behind Pune turn green '
          'overnight and every cliff grows a waterfall. These are the walks '
          'and rides people wait all year for; go with friends, start early '
          'and expect to get soaked.',
      tourIds: <String>[
        'andharban',
        'lohagad',
        'harishchandragad',
        'kalsubai',
        'rajmachi-trail-ride',
        'tamhini-ride',
      ],
      scene: ScenicSpec(
        seed: 72001,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.day,
        features: <ScenicFeature>{
          ScenicFeature.waterfall,
          ScenicFeature.mist,
          ScenicFeature.hiker,
        },
      ),
    ),
    Collection(
      id: 'pune-hill-forts',
      title: 'Hill forts above Pune',
      subtitle: 'Maratha strongholds, a day trip each',
      blurb:
          'Shivaji and his captains fought over these forts for decades, and '
          'their gates, cisterns and bastions still crown the hills around '
          'the city. Each is an easy morning from Pune, and most have a stall '
          'selling pitla bhakri somewhere along the way.',
      tourIds: <String>[
        'sinhagad-trail',
        'torna',
        'rajgad',
        'lohagad',
        'katraj-sinhagad',
      ],
      scene: ScenicSpec(
        seed: 72002,
        biome: ScenicBiome.sahyadri,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.fort, ScenicFeature.birds},
      ),
    ),
    Collection(
      id: 'first-himalayan-summits',
      title: 'First Himalayan summits',
      subtitle: 'Big views, no ropes needed',
      blurb:
          'Each of these tops is a walk, not a climb, yet each looks straight '
          'at the snow peaks. Start with Triund over a long weekend and save '
          'Kedarkantha for a winter week with a good sleeping bag.',
      tourIds: <String>[
        'triund',
        'nag-tibba',
        'tungnath-chandrashila',
        'kedarkantha',
      ],
      scene: ScenicSpec(
        seed: 72003,
        biome: ScenicBiome.himalaya,
        time: ScenicTime.dawn,
        features: <ScenicFeature>{
          ScenicFeature.tents,
          ScenicFeature.hiker,
          ScenicFeature.pines,
        },
      ),
    ),
    Collection(
      id: 'easy-weekend-spins',
      title: 'Easy weekend spins',
      subtitle: 'Flat roads and a chai at the end',
      blurb:
          'Short, gentle rides for a slow Sunday, a new bike or a friend who '
          'has not ridden in years. Lakes, rivers and shady forest, and hardly '
          'a hill worth the name.',
      tourIds: <String>['khadakwasla-spin', 'pachmarhi-loop', 'divar-island'],
      scene: ScenicSpec(
        seed: 72004,
        biome: ScenicBiome.lakeside,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.cyclist, ScenicFeature.birds},
      ),
    ),
    Collection(
      id: 'pachmarhi-three-days',
      title: 'Pachmarhi in three days',
      subtitle: 'A sunset, a temple climb and a loop by bike',
      blurb:
          'Spend the first evening on Dhoopgarh for the sunset, climb the '
          'steps to Chauragarh on the second morning and tour the viewpoints '
          'by bicycle on the third. The town is small and quiet, and every '
          'start is a short drive from the bazaar.',
      tourIds: <String>['dhoopgarh', 'chauragarh', 'pachmarhi-loop'],
      scene: ScenicSpec(
        seed: 72005,
        biome: ScenicBiome.satpura,
        time: ScenicTime.dusk,
        features: <ScenicFeature>{ScenicFeature.temple, ScenicFeature.birds},
      ),
    ),
    Collection(
      id: 'coast-pedal-and-foot',
      title: 'The coast by pedal and foot',
      subtitle: 'Coves, headlands and a river ferry',
      blurb:
          'Walk the headlands between the coves of Gokarna, ride through south '
          'Goa to an old fort on a sea cliff and roll around a quiet island in '
          'the Mandovi. Go in winter, start early and finish in the sea.',
      tourIds: <String>['gokarna-beaches', 'cabo-de-rama-ride', 'divar-island'],
      scene: ScenicSpec(
        seed: 72006,
        biome: ScenicBiome.coast,
        time: ScenicTime.golden,
        features: <ScenicFeature>{ScenicFeature.palms, ScenicFeature.cyclist},
      ),
    ),
  ],
);
