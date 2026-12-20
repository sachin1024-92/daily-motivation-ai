import 'package:flutter/material.dart';

import 'package:pagdandi/core/app_state.dart';
import 'package:pagdandi/core/kinds.dart';
import 'package:pagdandi/core/nav.dart';
import 'package:pagdandi/features/explore/explore_screen.dart';
import 'package:pagdandi/features/home/home_screen.dart';
import 'package:pagdandi/features/plan/plan_screen.dart';
import 'package:pagdandi/features/profile/profile_screen.dart';

/// The frame of the app: the four tabs and the bottom bar with the Record
/// button in the middle.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: IndexedStack(
        index: state.tab.index,
        children: const <Widget>[
          HomeScreen(),
          ExploreScreen(),
          PlanScreen(),
          ProfileScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Record',
        onPressed: () => context.open(Routes.record),
        child: const Icon(Icons.fiber_manual_record_rounded),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.tab.index,
        onDestinationSelected: (int index) => state.tab = AppTab.values[index],
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.explore_rounded), label: 'Explore'),
          NavigationDestination(icon: Icon(Icons.route_rounded), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'You'),
        ],
      ),
    );
  }
}
