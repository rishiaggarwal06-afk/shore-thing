import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'services/beach_repository.dart';
import 'screens/beach_detail_screen.dart';
import 'screens/beach_not_found_screen.dart';
import 'screens/home_map_screen.dart';
import 'screens/home_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/app_shell.dart';

/// Web addresses:
///   /                     → Home (beaches of the week, activities, regions)
///   /map                  → the map
///   /search               → search beaches by name
///   /quiz                 → "Find your beach" quiz (on top of the tabs)
///   /settings             → Settings: Light / Dark / Automatic, About (gear icon on Home)
///   /beach/asbury-park    → that beach's page
///   /beach/(anything else) → fuzzy search, or the "not one of ours (yet)" page
///
/// Home, Map and Search are tabs inside [AppShell]. Beach pages open on top of the
/// tabs (full screen, with a Back button), so going back returns to the same spot.
GoRouter buildRouter(BeachRepository repo) => GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', pageBuilder: (_, _) => const NoTransitionPage(child: HomeScreen())),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/map', pageBuilder: (_, _) => const NoTransitionPage(child: HomeMapScreen())),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/search', pageBuilder: (_, _) => const NoTransitionPage(child: SearchScreen())),
        ]),
      ],
    ),
    GoRoute(path: '/settings', pageBuilder: (_, _) => const NoTransitionPage(child: SettingsScreen())),
    GoRoute(path: '/quiz', pageBuilder: (_, _) => const NoTransitionPage(child: QuizScreen())),
    GoRoute(
      path: '/beach/:q',
      pageBuilder: (_, state) {
        final q = state.pathParameters['q']!.trim();
        final beach = repo.bySlug(q) ?? repo.find(q);
        return NoTransitionPage(
          key: state.pageKey,
          child: beach != null ? BeachDetailScreen(beach: beach) : BeachNotFoundScreen(query: q),
        );
      },
    ),
  ],
  // An address we don't know goes Home.
  redirect: (_, state) {
    final p = state.uri.path;
    const known = ['/', '/map', '/search', '/quiz', '/settings'];
    if (known.contains(p) || p.startsWith('/beach/')) return null;
    return '/';
  },
  errorBuilder: (_, _) => const SizedBox.shrink(),
);
