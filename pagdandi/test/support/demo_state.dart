import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/data/demo.dart';

/// A fresh copy of the state the app starts with: Tara's saves, cheers,
/// follows and downloads as the demo seeds them.
AppState newDemoState() => Demo.seedState();
