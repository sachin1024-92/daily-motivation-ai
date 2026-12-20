import 'package:flutter/foundation.dart';

/// Hardcoded description of a landscape illustration.
///
/// Pagdandi ships no photos. Every cover image in the app (route covers,
/// highlight thumbnails, the year-in-review backdrops) is a small vector
/// landscape painted on the fly from one of these specs by
/// `widgets/scenic.dart`. Same spec, same picture.

/// The kind of country being drawn. Each has its own ridge shapes and palette.
enum ScenicBiome {
  /// Jagged high peaks with snow, deodar forest below: Himachal, Uttarakhand.
  himalaya,

  /// Flat-topped basalt mesas, pinnacles and cliffs, very green: Sahyadri.
  sahyadri,

  /// Rounded sal-forest hills with red sandstone cliffs: Satpura, Pachmarhi.
  satpura,

  /// Rolling hills striped with tea rows and shola woods: Nilgiris, Wayanad,
  /// Kudremukh.
  ghats,

  /// Sea horizon, sand and headlands: Konkan and Goa.
  coast,

  /// High cold desert, bare ochre and purple mountains: Ladakh, Spiti.
  desert,

  /// Still water with hills mirrored in it: lakes and reservoirs.
  lakeside,

  /// Low city skyline behind park trees: urban runs and rides.
  city,
}

/// Time of day, which sets the sky and the light.
enum ScenicTime { dawn, day, golden, dusk, night }

/// Optional details painted into the scene.
enum ScenicFeature {
  /// A hill fort wall and bastion on a ridge.
  fort,

  /// A temple spire with a flag.
  temple,

  /// A string of prayer flags across the foreground.
  prayerFlags,

  /// A white Buddhist stupa.
  stupa,

  /// One or more thin waterfalls down a cliff.
  waterfall,

  /// A tarn or lake in the middle ground.
  lake,

  /// Conifers along the near ridges.
  pines,

  /// Palm trees in the foreground.
  palms,

  /// A few birds in the sky.
  birds,

  /// Low mist between the ridges.
  mist,

  /// Tents pitched in the foreground.
  tents,

  /// A small hiker silhouette on the near ridge.
  hiker,

  /// A small cyclist silhouette on the near ridge.
  cyclist,
}

@immutable
class ScenicSpec {
  const ScenicSpec({
    required this.seed,
    required this.biome,
    this.time = ScenicTime.day,
    this.features = const <ScenicFeature>{},
  });

  /// Seeds the ridge shapes. Same seed, same skyline.
  final int seed;
  final ScenicBiome biome;
  final ScenicTime time;
  final Set<ScenicFeature> features;

  ScenicSpec copyWith({
    int? seed,
    ScenicBiome? biome,
    ScenicTime? time,
    Set<ScenicFeature>? features,
  }) {
    return ScenicSpec(
      seed: seed ?? this.seed,
      biome: biome ?? this.biome,
      time: time ?? this.time,
      features: features ?? this.features,
    );
  }
}
