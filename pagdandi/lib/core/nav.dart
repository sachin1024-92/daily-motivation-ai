import 'package:flutter/widgets.dart';

import 'app_state.dart';
import 'kinds.dart';

/// Names of every page in the app. `app_router.dart` maps them to screens.
///
/// Navigate with `context.open(Routes.tour(id))`. Because pages are named,
/// each one can also be opened directly, which the screenshot tests and the
/// web build rely on.
abstract final class Routes {
  /// The shell with the bottom bar and the four tabs.
  static const String shell = '/';
  static const String record = '/record';
  static const String recap = '/recap';
  static const String search = '/search';
  static const String notifications = '/notifications';
  static const String stats = '/stats';
  static const String settings = '/settings';
  static const String people = '/people';
  static const String offlineMaps = '/offline-maps';
  static const String about = '/about';

  static String tour(String id) => '/tour/$id';
  static String tourMap(String id) => '/tour-map/$id';
  static String navigate(String id) => '/navigate/$id';
  static String activity(String id) => '/activity/$id';
  static String collection(String id) => '/collection/$id';
  static String region(String id) => '/region/$id';
  static String person(String id) => '/person/$id';
}

/// Navigation shorthands.
extension PgNavContext on BuildContext {
  /// Pushes the page named [route].
  Future<T?> open<T extends Object?>(String route) =>
      Navigator.of(this).pushNamed<T>(route);

  /// Closes every page above the shell and shows [tab].
  void goToTab(AppTab tab) {
    AppScope.read(this).tab = tab;
    Navigator.of(this).popUntil((Route<dynamic> route) => route.isFirst);
  }
}
