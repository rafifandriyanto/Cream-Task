import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'domain/entities/parsed_task.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/services/app_settings_service.dart';
import 'data/services/notification_actions.dart';
import 'data/services/notification_service.dart';
import 'presentation/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebase();
  final AppSettings initialSettings = await AppSettingsStore.readCurrent();

  final ProviderContainer container = ProviderContainer(
    overrides: [
      initialAppSettingsProvider.overrideWithValue(initialSettings),
    ],
  );
  final NotificationService notifications = container.read(
    notificationServiceProvider,
  );
  final GoRouter router = container.read(appRouterProvider);

  // Notification setup must never block the first frame. A release build can
  // strip a drawable that is referenced only from Dart; keep the icon via
  // android/app/src/main/res/raw/keep.xml and degrade gracefully if init fails.
  try {
    await notifications.init(
      onTaskTap: (String taskId) => router.push(AppRoutes.task(taskId)),
      onAction: (NotificationResponse response) {
        return NotificationActions(
          repository: container.read(taskRepositoryProvider),
          notifications: notifications,
          snoozeMinutesReader: () =>
              container.read(appSettingsProvider).snoozeMinutes,
        ).handle(response);
      },
    );
  } catch (error, stackTrace) {
    developer.log(
      'Notifications unavailable at startup; continuing without them.',
      name: 'CreamTask',
      error: error,
      stackTrace: stackTrace,
    );
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CreamTaskApp(),
    ),
  );

  // Reminder re-arming opens the database and talks to the notification
  // plugin; doing it before the first frame added seconds to cold start.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _rescheduleReminders(container, notifications);
  });

  // Android share-sheet quick add: open Add Task with the shared text.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      const MethodChannel channel = MethodChannel('creamtask/share');
      final String? sharedText = await channel.invokeMethod<String>(
        'getSharedText',
      );
      if (sharedText != null && sharedText.trim().isNotEmpty) {
        router.push(
          AppRoutes.taskNew,
          extra: ParsedTask(title: sharedText.trim()),
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Could not read the shared task text.',
        name: 'CreamTask',
        error: error,
        stackTrace: stackTrace,
      );
    }
  });

  String? launchTaskId;
  try {
    launchTaskId = await notifications.launchTaskId();
  } catch (error, stackTrace) {
    developer.log(
      'Could not read the notification launch task.',
      name: 'CreamTask',
      error: error,
      stackTrace: stackTrace,
    );
  }
  if (launchTaskId != null) {
    final String taskId = launchTaskId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      router.push(AppRoutes.task(taskId));
    });
  }
}

/// Re-arms reminders after a restart and drops ones whose task is gone.
Future<void> _rescheduleReminders(
  ProviderContainer container,
  NotificationService notifications,
) async {
  try {
    final List<Task> tasks = await container
        .read(taskRepositoryProvider)
        .allTasks();
    await notifications.rescheduleAll(tasks);
  } catch (error, stackTrace) {
    developer.log(
      'Could not reschedule reminders.',
      name: 'CreamTask',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Firebase is optional at this stage: the app stays usable offline while the
/// project config files (`google-services.json` / `GoogleService-Info.plist`)
/// are missing. The login screen surfaces the missing configuration.
Future<void> _initializeFirebase() async {
  try {
    await Firebase.initializeApp();
  } catch (error, stackTrace) {
    developer.log(
      'Firebase is not configured; continuing in offline mode.',
      name: 'CreamTask',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

class CreamTaskApp extends ConsumerStatefulWidget {
  const CreamTaskApp({super.key});

  @override
  ConsumerState<CreamTaskApp> createState() => _CreamTaskAppState();
}

class _CreamTaskAppState extends ConsumerState<CreamTaskApp>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDatabaseViews();
    }
  }

  /// Notification actions (Mark done / Snooze) run in a background isolate.
  /// Drift streams in the UI isolate do not see those writes, so re-query when
  /// the app comes back to the foreground. The short delay covers the case
  /// where the app is reopened while the background action is still committing.
  void _refreshDatabaseViews() {
    _invalidateDataProviders();
    _refreshTimer?.cancel();
    _refreshTimer = Timer(
      const Duration(seconds: 2),
      _invalidateDataProviders,
    );
  }

  void _invalidateDataProviders() {
    ref.invalidate(tasksForSelectedDayProvider);
    ref.invalidate(allTasksProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(statsProvider);
    ref.invalidate(todayStatProvider);
    ref.invalidate(taskProvider);
    ref.invalidate(subtasksProvider);
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(appRouterProvider);
    final ThemeMode themeMode = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.themeMode),
    );

    return MaterialApp.router(
      title: 'CreamTask',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      // A phone layout stretched across a tablet or a landscape window reads as
      // a zoomed-up phone. Cap the content width and centre it; on phones the
      // available width is already below the cap, so nothing moves.
      builder: (BuildContext context, Widget? child) {
        // `builder` sits above the themed subtree, so resolve the palette here
        // instead of relying on `Theme.of(context)`.
        final bool isDark = switch (themeMode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final AppPalette palette = isDark ? AppPalette.dark : AppPalette.light;
        return ColoredBox(
          color: palette.surface,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}
