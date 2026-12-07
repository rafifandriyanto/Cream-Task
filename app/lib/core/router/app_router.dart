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
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (BuildContext context, GoRouterState state) =>
            const SearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.calendar,
        builder: (BuildContext context, GoRouterState state) =>
            const CalendarScreen(),
      ),
      GoRoute(
        path: AppRoutes.habits,
        builder: (BuildContext context, GoRouterState state) =>
            const HabitsScreen(),
      ),
      GoRoute(
        path: AppRoutes.matrix,
        builder: (BuildContext context, GoRouterState state) =>
            const MatrixScreen(),
      ),
      GoRoute(
        path: AppRoutes.review,
        builder: (BuildContext context, GoRouterState state) =>
            const ReviewScreen(),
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
        builder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          if (extra is Task) {
            return AddTaskScreen(editing: extra);
          }
          if (extra is ParsedTask) {
            return AddTaskScreen(initial: extra);
          }
          return const AddTaskScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.taskDetail,
        builder: (BuildContext context, GoRouterState state) {
          return TaskDetailScreen(
            taskId: state.pathParameters['id'] ?? '',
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
