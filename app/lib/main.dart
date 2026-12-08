import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/l10n/app_language.dart';
import 'domain/entities/parsed_task.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/services/app_settings_service.dart';
import 'data/services/home_widget_service.dart';
import 'data/services/notification_actions.dart';
import 'data/services/notification_service.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/focus_timer_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase init and settings read are independent; run them in parallel to
  // avoid serialising two awaits before the first frame.
  final Future<AppSettings> initialSettingsFuture =
      AppSettingsStore.readCurrent();
  await _initializeFirebase();
  final AppSettings initialSettings = await initialSettingsFuture;

  final ProviderContainer container = ProviderContainer(
    overrides: [initialAppSettingsProvider.overrideWithValue(initialSettings)],
  );
  final NotificationService notifications = container.read(
    notificationServiceProvider,
  );
  final GoRouter router = container.read(appRouterProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CreamTaskApp(),
    ),
  );

  // Defer all notification work (init, reminder re-arming, and deep-link read)
  // until after the first frame so it cannot block startup. Init is guarded so
  // a stripped drawable or plugin failure degrades gracefully.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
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

    _rescheduleReminders(container, notifications);

    try {
      final String? launchTaskId = await notifications.launchTaskId();
      if (launchTaskId != null) {
        router.push(AppRoutes.task(launchTaskId));
      }
    } catch (error, stackTrace) {
      developer.log(
        'Could not read the notification launch task.',
        name: 'CreamTask',
        error: error,
        stackTrace: stackTrace,
      );
    }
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

  // Home-screen widget "+" button: open Add Task once after a cold start.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final String? action = await container
        .read(homeWidgetServiceProvider)
        .consumeLaunchAction();
    if (action == HomeWidgetService.addTaskAction) {
      router.push(AppRoutes.taskNew);
    }
  });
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
  ProviderSubscription<AsyncValue<List<Task>>>? _tasksSubscription;
  ProviderSubscription<AsyncValue<List<FocusSession>>>? _focusSubscription;
  ProviderSubscription<FocusTimerState>? _focusTimerSubscription;
  List<FocusSession> _focusSessions = const <FocusSession>[];
  bool _focusSessionsLoaded = false;
  String? _lastFocusKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tasksSubscription = ref.listenManual<AsyncValue<List<Task>>>(
      allTasksProvider,
      (AsyncValue<List<Task>>? previous, AsyncValue<List<Task>> next) {
        final List<Task>? tasks = next.value;
        if (tasks != null) {
          ref.read(homeWidgetServiceProvider).sync(tasks);
        }
      },
      fireImmediately: true,
    );
    _focusSubscription = ref.listenManual<AsyncValue<List<FocusSession>>>(
      focusSessionsProvider,
      (
        AsyncValue<List<FocusSession>>? previous,
        AsyncValue<List<FocusSession>> next,
      ) {
        final List<FocusSession>? sessions = next.value;
        if (sessions != null) {
          _focusSessions = sessions;
          _focusSessionsLoaded = true;
          _syncFocusWidget(force: true);
        }
      },
      fireImmediately: true,
    );
    // Tick the widget while a Pomodoro runs. Writing every second would be
    // wasteful, so _syncFocusWidget compares the displayed minute totals.
    _focusTimerSubscription = ref.listenManual<FocusTimerState>(
      focusTimerProvider,
      (FocusTimerState? previous, FocusTimerState next) {
        _syncFocusWidget();
      },
    );
    ref.read(homeWidgetServiceProvider).listenForAddTask(() {
      if (mounted) {
        ref.read(appRouterProvider).push(AppRoutes.taskNew);
      }
    });
  }

  @override
  void dispose() {
    _tasksSubscription?.close();
    _focusSubscription?.close();
    _focusTimerSubscription?.close();
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDatabaseViews();
      _handleWidgetLaunchAction();
      // Countdown/focus labels age while the app is in the background.
      _syncFocusWidget(force: true);
    }
  }

  /// Publishes focus totals, including the elapsed part of a running session.
  /// Only writes when the displayed minute values change (or when forced), so
  /// a 1-second Pomodoro timer does not hammer SharedPreferences.
  void _syncFocusWidget({bool force = false}) {
    if (!_focusSessionsLoaded) {
      return;
    }
    final FocusTimerState timer = ref.read(focusTimerProvider);
    final String key = HomeWidgetService.focusMinuteKey(
      _focusSessions,
      activeSeconds: timer.inProgressSeconds,
    );
    if (!force && key == _lastFocusKey) {
      return;
    }
    _lastFocusKey = key;
    ref
        .read(homeWidgetServiceProvider)
        .syncFocusStats(_focusSessions, activeSeconds: timer.inProgressSeconds);
  }

  /// The launcher "+" button may arrive while the app is paused, so consume it
  /// on resume as well as on cold start.
  Future<void> _handleWidgetLaunchAction() async {
    final String? action = await ref
        .read(homeWidgetServiceProvider)
        .consumeLaunchAction();
    if (!mounted || action != HomeWidgetService.addTaskAction) {
      return;
    }
    ref.read(appRouterProvider).push(AppRoutes.taskNew);
  }

  /// Notification actions (Mark done / Snooze) run in a background isolate.
  /// Drift streams in the UI isolate do not see those writes, so re-query when
  /// the app comes back to the foreground. The short delay covers the case
  /// where the app is reopened while the background action is still committing.
  void _refreshDatabaseViews() {
    _invalidateDataProviders();
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(seconds: 2), _invalidateDataProviders);
  }

  void _invalidateDataProviders() {
    ref.invalidate(tasksForSelectedDayProvider);
    ref.invalidate(allTasksProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(statsProvider);
    ref.invalidate(todayStatProvider);
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(appRouterProvider);
    final ThemeMode themeMode = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.themeMode),
    );
    final String languageCode = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.languageCode),
    );
    AppLanguage.code = languageCode;

    return MaterialApp.router(
      title: 'CreamTask',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: Locale(languageCode),
      supportedLocales: const <Locale>[Locale('id'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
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
        // No in-app splash overlay: go straight to the router's first screen.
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
