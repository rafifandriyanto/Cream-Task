import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database/app_database.dart';
import '../../domain/entities/parsed_task.dart';
import '../../presentation/providers/auth_provider.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/profile_screen.dart';
import '../../presentation/screens/calendar/calendar_screen.dart';
import '../../presentation/screens/review/review_screen.dart';
import '../../presentation/screens/habits/habits_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/matrix/matrix_screen.dart';
import '../../presentation/screens/search/search_screen.dart';
import '../../presentation/screens/settings/heads_up_preview_screen.dart';
import '../../presentation/screens/settings/notification_settings_screen.dart';
import '../../presentation/screens/settings/settings_screen.dart';
import '../../presentation/screens/task/add_task_screen.dart';
import '../../presentation/screens/task/task_detail_screen.dart';

/// Named locations used by [GoRouter].
abstract final class AppRoutes {
  const AppRoutes._();

  static const String login = '/login';
  static const String home = '/home';
  static const String search = '/search';
  static const String calendar = '/calendar';
  static const String matrix = '/matrix';
  static const String habits = '/habits';
  static const String profile = '/profile';
  static const String review = '/review';
  static const String settings = '/settings';
  static const String notificationSettings = '/settings/notifications';
  static const String previewNotification = '/preview/notification';
  static const String taskNew = '/task/new';
  static const String taskDetail = '/task/:id';

  static String task(String id) => '/task/$id';
}

Page<void> _tabTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 160),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    child: child,
    transitionsBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      );
    },
  );
}

/// Router with an auth guard.
///
/// When Firebase is not configured the app opens straight into Home so the
/// offline-first features stay usable. Once Firebase is configured, only
/// signed-in users reach the task screens.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final ValueNotifier<AuthState> authListenable = ValueNotifier<AuthState>(
    ref.read(authControllerProvider),
  );
  ref.listen<AuthState>(authControllerProvider, (
    AuthState? previous,
    AuthState next,
  ) {
    authListenable.value = next;
  });

  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: authListenable,
    redirect: (BuildContext context, GoRouterState state) {
      final bool firebaseConfigured = ref.read(firebaseConfiguredProvider);
      final bool signedIn =
          ref.read(authControllerProvider).isSignedIn || !firebaseConfigured;
      final bool atLogin = state.matchedLocation == AppRoutes.login;

      if (!signedIn) {
        return atLogin ? null : AppRoutes.login;
      }
      return atLogin ? AppRoutes.home : null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _tabTransitionPage(state: state, child: const HomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.search,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            transitionDuration: const Duration(milliseconds: 220),
            reverseTransitionDuration: const Duration(milliseconds: 170),
            child: const SearchScreen(),
            transitionsBuilder: (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              if (MediaQuery.disableAnimationsOf(context)) {
                return child;
              }
              final Animation<double> curved = CurvedAnimation(
                parent: animation,
                curve: const Cubic(0.16, 1, 0.3, 1),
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
        },
      ),
      GoRoute(
        path: AppRoutes.calendar,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _tabTransitionPage(state: state, child: const CalendarScreen()),
      ),
      GoRoute(
        path: AppRoutes.habits,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _tabTransitionPage(state: state, child: const HabitsScreen()),
      ),
      GoRoute(
        path: AppRoutes.matrix,
        builder: (BuildContext context, GoRouterState state) =>
            const MatrixScreen(),
      ),
      GoRoute(
        path: AppRoutes.review,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _tabTransitionPage(state: state, child: const ReviewScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (BuildContext context, GoRouterState state) =>
            const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.previewNotification,
        builder: (BuildContext context, GoRouterState state) =>
            const HeadsUpPreviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.taskNew,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          final Widget child;
          if (extra is Task) {
            child = AddTaskScreen(editing: extra);
          } else if (extra is ParsedTask) {
            child = AddTaskScreen(initial: extra);
          } else {
            child = const AddTaskScreen();
          }
          return CustomTransitionPage<void>(
            key: state.pageKey,
            opaque: false,
            transitionDuration: const Duration(milliseconds: 260),
            reverseTransitionDuration: const Duration(milliseconds: 190),
            child: child,
            transitionsBuilder: (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              if (MediaQuery.disableAnimationsOf(context)) {
                return child;
              }
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                ),
                child: child,
              );
            },
          );
        },
      ),
      GoRoute(
        path: AppRoutes.taskDetail,
        builder: (BuildContext context, GoRouterState state) {
          return TaskDetailScreen(
            taskId: state.pathParameters['id'] ?? '',
            heroTag: state.extra is String ? state.extra as String : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (BuildContext context, GoRouterState state) =>
            const ProfileScreen(),
      ),
    ],
  );

  ref.onDispose(() {
    authListenable.dispose();
    router.dispose();
  });

  return router;
});
