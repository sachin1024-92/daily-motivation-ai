import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/tours/dhauladhar.dart';
import 'package:pagdandi/data/tours/garhwal.dart';
import 'package:pagdandi/data/tours/ladakh.dart';

import '../support/catalogue_harness.dart';

/// Contact sheets of the mountain north of the catalogue, written to
/// `build/shots/catalogue_north_*.png` with `PG_SHOTS=1`.
void main() => tourSheets('north', <Tour>[
  ...kDhauladharTours,
  ...kGarhwalTours,
  ...kLadakhTours,
]);
