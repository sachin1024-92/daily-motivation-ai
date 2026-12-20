import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'app_router.dart';
import 'core/app_state.dart';
import 'core/nav.dart';
import 'core/theme/app_theme.dart';

/// The root widget: provides the [AppState], the themes and the routes.
class PagdandiApp extends StatelessWidget {
  const PagdandiApp({
    super.key,
    required this.state,
    this.initialRoute = Routes.shell,
  });

  final AppState state;

  /// The page to open first. Tests and screenshots start on other pages.
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            title: 'Pagdandi',
            debugShowCheckedModeBanner: false,
            theme: PgTheme.light(),
            darkTheme: PgTheme.dark(),
            themeMode: state.themeMode,
            scrollBehavior: const _PgScrollBehavior(),
            initialRoute: initialRoute,
            onGenerateRoute: AppRouter.onGenerateRoute,
            // Flutter would split a deep link such as /tour/x into /, /tour
            // and /tour/x. Open the shell with just the requested page on
            // top instead, so Back always leads home.
            onGenerateInitialRoutes: (String name) => <Route<dynamic>>[
              if (name != Routes.shell)
                AppRouter.onGenerateRoute(
                  const RouteSettings(name: Routes.shell),
                ),
              AppRouter.onGenerateRoute(RouteSettings(name: name)),
            ],
          );
        },
      ),
    );
  }
}

/// Lets lists and carousels be dragged with a mouse too. On a phone this
/// changes nothing; in the web preview it makes horizontal carousels usable
/// without a touch screen.
class _PgScrollBehavior extends MaterialScrollBehavior {
  const _PgScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };
}
