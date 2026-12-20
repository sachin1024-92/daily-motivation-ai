import 'package:pagdandi/core/models.dart';

/// One downloadable map per region, in the order of `kRegions`. Sizes grow
/// with how much country and how many routes a region covers.
final List<OfflineMap> kOfflineMaps = List<OfflineMap>.unmodifiable(
  const <OfflineMap>[
    OfflineMap(regionId: 'sahyadri', sizeMb: 148),
    OfflineMap(regionId: 'dhauladhar', sizeMb: 46),
    OfflineMap(regionId: 'garhwal', sizeMb: 92),
    OfflineMap(regionId: 'satpura', sizeMb: 58),
    OfflineMap(regionId: 'western-ghats', sizeMb: 116),
    OfflineMap(regionId: 'konkan', sizeMb: 64),
    OfflineMap(regionId: 'ladakh', sizeMb: 104),
  ],
);
