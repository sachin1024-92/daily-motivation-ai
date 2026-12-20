import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/tours/dhauladhar.dart';
import 'package:pagdandi/data/tours/garhwal.dart';
import 'package:pagdandi/data/tours/konkan.dart';
import 'package:pagdandi/data/tours/ladakh.dart';
import 'package:pagdandi/data/tours/sahyadri.dart';
import 'package:pagdandi/data/tours/satpura.dart';
import 'package:pagdandi/data/tours/western_ghats.dart';

/// Every route of the hardcoded catalogue, region by region in the order the
/// regions are listed in `kRegions`: the home Sahyadri first, then north to
/// the Himalaya, through the middle of the country, down the Western Ghats
/// and the coast, and up to Ladakh last.
final List<Tour> kTours = List<Tour>.unmodifiable(<Tour>[
  ...kSahyadriTours,
  ...kDhauladharTours,
  ...kGarhwalTours,
  ...kSatpuraTours,
  ...kWesternGhatsTours,
  ...kKonkanTours,
  ...kLadakhTours,
]);
