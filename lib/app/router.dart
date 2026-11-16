import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../features/alert/alert_screen.dart';
import '../features/alert/alert_thread_screen.dart';
import '../features/alert/my_alerts_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/comics/comic_reader_screen.dart';
import '../features/comics/comics_screen.dart';
import '../features/education/education_detail_screen.dart';
import '../features/education/education_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/feed/post_detail_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/user_profile_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/blocked_screen.dart';
import '../features/settings/delete_account_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';

/// Efface les messages temporaires (SnackBar) quand on change d'écran :
/// « Alerte préparée… » ne traîne pas d'un écran à l'autre.
class _ClearSnackBars extends NavigatorObserver {
  void _clear() {
    final ctx = navigator?.context;
    if (ctx != null) ScaffoldMessenger.maybeOf(ctx)?.clearSnackBars();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _clear();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _clear();
}

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Notifie go_router quand l'authentification ou le choix « invité » change.
class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

const _tabPaths = ['/feed', '/education', '/comics', '/alert', '/profile'];

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(authProvider, (_, _) => refresh.ping());
  ref.listen(guestChoiceProvider, (_, _) => refresh.ping());
  ref.onDispose(refresh.dispose);

  String? redirect(BuildContext context, GoRouterState st) {
    final auth = ref.read(authProvider);
    final guest = ref.read(guestChoiceProvider);
    final prefs = ref.read(prefsProvider);
    final loc = st.matchedLocation;

    if (auth.status == AuthStatus.loading) {
      return loc == '/splash' ? null : '/splash';
    }
    if (loc == '/splash') return null; // l'écran décide quand continuer
    if (!prefs.onboardingDone && !auth.isAuthenticated) {
      return loc == '/onboarding' ? null : '/onboarding';
    }
    if (auth.isAuthenticated) {
      return (loc == '/login' || loc == '/onboarding') ? '/feed' : null;
    }
    // Pas de compte et pas de choix « invité » : écran de connexion.
    if (!guest && loc != '/login' && loc != '/onboarding') return '/login';
    // Pages réservées aux membres.
    if (loc == '/notifications' ||
        loc == '/search' ||
        loc.startsWith('/post/') ||
        loc.startsWith('/user/') ||
        loc == '/settings/blocked' ||
        loc == '/settings/delete') {
      return '/login';
    }
    return null;
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    observers: [_ClearSnackBars()],
    redirect: redirect,
    debugLogDiagnostics: kDebugMode && false,
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/feed', builder: (_, _) => const FeedScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/education',
                builder: (_, _) => const EducationScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/comics', builder: (_, _) => const ComicsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/alert', builder: (_, _) => const AlertScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/post/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, s) => PostDetailScreen(
          postId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/education/:slug',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, s) =>
            EducationDetailScreen(slug: s.pathParameters['slug'] ?? ''),
      ),
      GoRoute(
        path: '/comics/:slug',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, s) =>
            ComicReaderScreen(slug: s.pathParameters['slug'] ?? ''),
      ),
      GoRoute(
        path: '/user/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, s) => UserProfileScreen(
          userId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'blocked',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const BlockedScreen(),
          ),
          GoRoute(
            path: 'delete',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const DeleteAccountScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/alerts',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MyAlertsScreen(),
      ),
      GoRoute(
        path: '/alerts/:ticket',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, s) =>
            AlertThreadScreen(ticket: s.pathParameters['ticket'] ?? ''),
      ),
    ],
  );
});

/// Index de l'onglet pour un chemin (utilisé par les tests).
int tabIndexFor(String path) => _tabPaths.indexOf(path);
