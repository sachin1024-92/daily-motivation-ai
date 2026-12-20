import 'package:flutter/material.dart';

import 'core/nav.dart';
import 'features/explore/collection_screen.dart';
import 'features/explore/region_screen.dart';
import 'features/explore/search_screen.dart';
import 'features/home/notifications_screen.dart';
import 'features/profile/about_screen.dart';
import 'features/profile/offline_maps_screen.dart';
import 'features/profile/people_screen.dart';
import 'features/profile/person_screen.dart';
import 'features/profile/settings_screen.dart';
import 'features/profile/stats_screen.dart';
import 'features/recap/recap_screen.dart';
import 'features/record/navigate_screen.dart';
import 'features/record/record_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/tour/activity_screen.dart';
import 'features/tour/tour_map_screen.dart';
import 'features/tour/tour_screen.dart';

/// Maps the route names in [Routes] to screens.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? Routes.shell;
    final page = _pageFor(name);
    if (page.fullscreen) {
      return _FullscreenRoute<void>(settings: settings, child: page.child);
    }
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => page.child,
    );
  }

  /// The screen for [name]. Unknown names fall back to the shell, so a stale
  /// link can never strand the user on an error page.
  static Widget screenFor(String name) => _pageFor(name).child;

  static _Page _pageFor(String name) {
    switch (name) {
      case Routes.shell:
        return const _Page(AppShell());
      case Routes.record:
        return const _Page(RecordScreen(), fullscreen: true);
      case Routes.recap:
        return const _Page(RecapScreen(), fullscreen: true);
      case Routes.search:
        return const _Page(SearchScreen());
      case Routes.notifications:
        return const _Page(NotificationsScreen());
      case Routes.stats:
        return const _Page(StatsScreen());
      case Routes.settings:
        return const _Page(SettingsScreen());
      case Routes.people:
        return const _Page(PeopleScreen());
      case Routes.offlineMaps:
        return const _Page(OfflineMapsScreen());
      case Routes.about:
        return const _Page(AboutScreen());
    }
    final segments = Uri.parse(name).pathSegments;
    if (segments.length == 2) {
      final id = segments[1];
      switch (segments[0]) {
        case 'tour':
          return _Page(TourScreen(tourId: id));
        case 'tour-map':
          return _Page(TourMapScreen(tourId: id));
        case 'navigate':
          return _Page(NavigateScreen(tourId: id), fullscreen: true);
        case 'activity':
          return _Page(ActivityScreen(activityId: id));
        case 'collection':
          return _Page(CollectionScreen(collectionId: id));
        case 'region':
          return _Page(RegionScreen(regionId: id));
        case 'person':
          return _Page(PersonScreen(personId: id));
      }
    }
    return const _Page(AppShell());
  }
}

class _Page {
  const _Page(this.child, {this.fullscreen = false});
  final Widget child;

  /// Immersive pages (recording, navigation, the recap) rise from the bottom
  /// instead of sliding in like ordinary pages.
  final bool fullscreen;
}

class _FullscreenRoute<T> extends PageRouteBuilder<T> {
  _FullscreenRoute({required super.settings, required Widget child})
    : super(
        fullscreenDialog: true,
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
            ) => child,
        transitionsBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              return FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.06),
                    end: Offset.zero,
                  ).animate(curved),
                  child: child,
                ),
              );
            },
      );
}
