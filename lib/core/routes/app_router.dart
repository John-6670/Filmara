import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/media/cast.dart';
import '../../data/models/media/media.dart';
import '../../presentation/screens/browse/browse_screen.dart';
import '../../presentation/screens/details/movie_detail_screen.dart';
import '../../presentation/screens/downloads/downloads_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/person/person_detail_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/search/search_screen.dart';
import '../../presentation/screens/settings/settings_screen.dart';
import '../../presentation/widgets/navigation/main_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  debugLogDiagnostics: true,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MainShell(
        navigationShell: navigationShell,
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              name: 'home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              name: 'profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/search',
      name: 'search',
      builder: (context, state) => const SearchScreen(),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/downloads',
      name: 'downloads',
      builder: (context, state) => const DownloadsScreen(),
    ),
    GoRoute(
      path: '/browse',
      name: 'browse',
      builder: (context, state) {
        final q = state.uri.queryParameters;
        return BrowseScreen(
          title: q['title'] ?? 'مرور عناوین',
          type: q['type'],
          sort: q['sort'],
          dubbed: q['dubbed'] == '1' || q['dubbed'] == 'true',
          genre: q['genre'],
          minYear: q['minYear'],
          maxYear: q['maxYear'],
        );
      },
    ),
    GoRoute(
      path: '/detail',
      name: 'movie-detail',
      builder: (context, state) {
        final url = state.uri.queryParameters['url'] ?? '';
        final title = state.uri.queryParameters['title'] ?? 'Movie';
        final postId = int.tryParse(state.uri.queryParameters['id'] ?? '');
        final type = state.uri.queryParameters['type'];
        final autoOpenDownload =
            state.uri.queryParameters['autoOpenDownload'] == 'true' ||
                state.uri.queryParameters['autoOpenDownload'] == '1';
        final targetSeason = state.uri.queryParameters['targetSeason'];
        final seedMedia = state.extra is Media ? state.extra as Media : null;
        return MovieDetailScreen(
          movieUrl: url,
          title: title,
          postId: postId,
          type: type,
          seedMedia: seedMedia,
          autoOpenDownload: autoOpenDownload,
          targetSeason: targetSeason,
        );
      },
    ),
    GoRoute(
      path: '/person',
      name: 'person-detail',
      builder: (context, state) {
        final url = state.uri.queryParameters['url'] ?? '';
        final name = state.uri.queryParameters['name'] ?? '';
        final image = state.uri.queryParameters['image'];
        final seedCast = state.extra is Cast ? state.extra as Cast : null;
        return PersonDetailScreen(
          personUrl: url,
          name: seedCast?.name ?? name,
          imageUrl: seedCast?.imageUrl ??
              ((image != null && image.isNotEmpty) ? image : null),
        );
      },
    ),
  ],
);
