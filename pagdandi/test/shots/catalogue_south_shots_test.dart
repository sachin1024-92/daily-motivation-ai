import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/tours/konkan.dart';
import 'package:pagdandi/data/tours/satpura.dart';
import 'package:pagdandi/data/tours/western_ghats.dart';

import '../support/catalogue_harness.dart';

/// Contact sheets of the centre and south of the catalogue, written to
/// `build/shots/catalogue_south_*.png` with `PG_SHOTS=1`.
void main() => tourSheets('south', <Tour>[
  ...kSatpuraTours,
  ...kWesternGhatsTours,
  ...kKonkanTours,
]);
