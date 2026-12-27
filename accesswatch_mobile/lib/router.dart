import 'package:go_router/go_router.dart';

import 'screens/care_screen.dart';
import 'screens/about_pages.dart';
import 'screens/about_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/map_screen.dart';
import 'screens/area_details_screen.dart';
import 'screens/area_screen.dart';
import 'screens/help_first_screen.dart';
import 'screens/watch_screen.dart';
import 'screens/welcome_screen.dart';
import 'widgets/ui/look.dart';
import 'widgets/wide/wide.dart';
import 'widgets/wide/wide_area_list.dart';
import 'widgets/wide/wide_area_panel.dart';

class AppRoutes {
  static const map = '/map';
  static const help = '/help';
  static const care = '/care';
  static const watch = '/watch';
  static const about = '/about';
  static const welcome = '/welcome';
  static const aboutFloodMap = '/about/flood-map';
  static const aboutMatch = '/about/match';
  static const aboutLimits = '/about/limits';
  static const aboutSources = '/about/sources';
  static const aboutAge = '/about/age';
  static const aboutAdvanced = '/about/advanced';

  static String area(String pocketId) => '$help/$pocketId';

  /// The area whose page (or a page under it) [uri] opens, or null.
  static String? areaIn(Uri uri) {
    final parts = uri.pathSegments;
    return parts.length > 1 && '/${parts.first}' == help ? parts[1] : null;
  }

  static String areaChecks(String pocketId) => '$help/$pocketId/checks';
  static String areaSure(String pocketId) => '$help/$pocketId/sure';
}

/// [safetyAccepted] is read on every navigation, so accepting opens the app at once.
GoRouter createRouter({required bool Function() safetyAccepted}) => GoRouter(
  initialLocation: AppRoutes.map,
  redirect: (context, state) =>
      !safetyAccepted() && state.matchedLocation != AppRoutes.welcome ? AppRoutes.welcome : null,
  routes: [
    GoRoute(
      path: AppRoutes.welcome,
      builder: (context, state) => const GradientPage(child: WelcomeScreen()),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => MainNavigationScreen(shell: shell, areaId: AppRoutes.areaIn(state.uri)),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.map,
              builder: (context, state) =>
                  const AdaptivePage(wide: WideAreaList(tourTarget: true), narrow: MapScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.help,
              builder: (context, state) => const AdaptivePage(
                wide: WideAreaList(),
                narrow: GradientPage(child: HelpFirstScreen()),
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return AdaptivePage(
                      wide: WideAreaPanel(pocketId: id),
                      narrow: GradientPage(child: AreaScreen(pocketId: id)),
                    );
                  },
                  routes: [
                    GoRoute(
                      path: 'checks',
                      builder: (context, state) =>
                          GradientPage(child: AreaChecksScreen(pocketId: state.pathParameters['id']!)),
                    ),
                    GoRoute(
                      path: 'sure',
                      builder: (context, state) =>
                          GradientPage(child: AreaSureScreen(pocketId: state.pathParameters['id']!)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.watch,
              builder: (context, state) => const GradientPage(child: WatchScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.care,
              builder: (context, state) => const GradientPage(child: CareScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.about,
              builder: (context, state) => const GradientPage(child: AboutScreen()),
              routes: [
                GoRoute(
                  path: 'flood-map',
                  builder: (context, state) => const GradientPage(child: AboutFloodMapPage()),
                ),
                GoRoute(
                  path: 'match',
                  builder: (context, state) => const GradientPage(child: AboutMatchPage()),
                ),
                GoRoute(
                  path: 'limits',
                  builder: (context, state) => const GradientPage(child: AboutLimitsPage()),
                ),
                GoRoute(
                  path: 'sources',
                  builder: (context, state) => const GradientPage(child: AboutSourcesPage()),
                ),
                GoRoute(
                  path: 'age',
                  builder: (context, state) => const GradientPage(child: AboutAgePage()),
                ),
                GoRoute(
                  path: 'advanced',
                  builder: (context, state) => const GradientPage(child: AboutAdvancedPage()),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
