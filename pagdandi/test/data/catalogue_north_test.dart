import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/tours/dhauladhar.dart';
import 'package:pagdandi/data/tours/garhwal.dart';
import 'package:pagdandi/data/tours/ladakh.dart';

import '../support/catalogue_harness.dart';

/// The mountain north of the catalogue: Dhauladhar, Garhwal and Ladakh.
final List<Tour> _north = <Tour>[
  ...kDhauladharTours,
  ...kGarhwalTours,
  ...kLadakhTours,
];

void main() {
  checkTours(_north, anchorsFor(<String>['dhauladhar', 'garhwal', 'ladakh']));
  printTourTable(_north);
}
