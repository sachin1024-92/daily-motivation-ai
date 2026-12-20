import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/tours/konkan.dart';
import 'package:pagdandi/data/tours/satpura.dart';
import 'package:pagdandi/data/tours/western_ghats.dart';

import '../support/catalogue_harness.dart';

/// The centre and south of the catalogue: Satpura, the Western Ghats and the
/// Konkan coast.
final List<Tour> _south = <Tour>[
  ...kSatpuraTours,
  ...kWesternGhatsTours,
  ...kKonkanTours,
];

void main() {
  checkTours(
    _south,
    anchorsFor(<String>['satpura', 'western-ghats', 'konkan']),
  );
  printTourTable(_south);
}
