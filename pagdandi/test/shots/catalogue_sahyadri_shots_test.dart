import 'package:pagdandi/data/network.dart';
import 'package:pagdandi/data/tours/sahyadri.dart';

import '../support/catalogue_harness.dart';

/// Contact sheets of the Sahyadri routes and a large picture of the planner
/// network, written to `build/shots/catalogue_sahyadri_*.png` with
/// `PG_SHOTS=1`.
void main() {
  tourSheets('sahyadri', kSahyadriTours);
  networkSheet('sahyadri', kPlannerNetwork);
}
