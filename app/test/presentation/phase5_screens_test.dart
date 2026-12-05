import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/services/app_settings_service.dart';
import 'package:app/data/services/notification_service.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/screens/goals/success_screen.dart';
import 'package:app/presentation/screens/settings/heads_up_preview_screen.dart';
import 'package:app/presentation/screens/settings/notification_settings_screen.dart';
import 'package:app/presentation/screens/settings/settings_screen.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';

class _SignedOutAuth extends AuthController {
  @override
  AuthState build() => const AuthState();
}

class _DeniedNotifications extends NotificationService {
  int requests = 0;

  @override
  Future<bool> notificationsAllowed() async => false;

  @override
  Future<bool> requestPermissions() async {
    requests++;
    return true;
  }
}

void main() {
  testWidgets('SuccessScreen renders real stats, pomodoro and share', (
    WidgetTester tester,
  ) async {
    final DateTime today = DateTime.now();
    final Task doneTask = Task(
      id: 't1',
      userId: 'local',
      title: 'Finish UI',
      dueDate: DateTime(today.year, today.month, today.day, 10),
      priority: 2,
      isCompleted: true,
      xpAwarded: true,
      recurrenceRule: 0,
      createdAt: today,
      completedAt: today,
      sortIndex: 0,
    );
    String? sharedText;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(
                totalXp: 150,
                level: 1,
                xpIntoLevel: 150,
                streak: 3,
              ),
            ),
          ),
          todayStatProvider.overrideWith(
            (Ref ref) => Stream<DailyStat?>.value(
              DailyStat(
                date: DateTime(today.year, today.month, today.day),
                tasksCompleted: 2,
                xpEarned: 45,
                bonusAwarded: true,
              ),
            ),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[doneTask]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: SuccessScreen(
            onShareSummary: (String summary) async {
              sharedText = summary;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('3 Day Streak'), findsOneWidget);
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.text('2 Tasks Done'), findsOneWidget);
    expect(find.text('45 XP Earned'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(sharedText, contains('3 Day Streak'));
    expect(sharedText, contains('2 Tasks Done'));
  });

  testWidgets('SettingsScreen toggles dark mode and shows V2 sync note', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedOutAuth.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();

    // The heading plus the bottom-navigation label.
    expect(find.text('Settings'), findsNWidgets(2));
    expect(find.text('Coming in V2'), findsOneWidget);
    expect(find.text('JSON'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    expect(
      container.read(appSettingsProvider).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('NotificationSettingsScreen surfaces denied permission and updates snooze', (
    WidgetTester tester,
  ) async {
    final _DeniedNotifications notifications = _DeniedNotifications();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NotificationSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Notifications are currently blocked by your device.'),
      findsOneWidget,
    );
    expect(find.text('Allow'), findsOneWidget);

    await tester.tap(find.text('10 minutes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 minutes').last);
    await tester.pumpAndSettle();

    expect(container.read(appSettingsProvider).snoozeMinutes, 15);
  });

  testWidgets('HeadsUpPreviewScreen simulates Mark Done and Snooze actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
          ),
          initialAppSettingsProvider.overrideWithValue(
            const AppSettings(snoozeMinutes: 15),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HeadsUpPreviewScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('CreamTask • now'), findsOneWidget);
    expect(find.text('Due in 5 minutes'), findsOneWidget);

    await tester.tap(find.text('Snooze'));
    await tester.pump();
    expect(find.text('Snoozed for 15 minutes'), findsOneWidget);

    await tester.tap(find.text('Mark Done'));
    await tester.pump();
    expect(find.text('Marked as done'), findsOneWidget);
  });

  testWidgets('SuccessScreen Pomodoro timer counts down on play', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(
                totalXp: 0,
                level: 1,
                xpIntoLevel: 0,
                streak: 0,
              ),
            ),
          ),
          todayStatProvider.overrideWith(
            (Ref ref) => Stream<DailyStat?>.value(null),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SuccessScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('25:00'), findsOneWidget);
    final Finder playButton = find.byIcon(Symbols.play_arrow).first;
    await tester.ensureVisible(playButton);
    await tester.pump();
    await tester.tap(playButton);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('24:58'), findsOneWidget);
  });

  testWidgets('AddTaskScreen displays offline badge when fallback answered', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AddTaskScreen(usedOfflineFallback: true),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('offline'), findsOneWidget);
  });

  testWidgets('SettingsScreen saves Gemini API key and local display name', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedOutAuth.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('AI Assistant (Gemini)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'AIza-sample-key');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(container.read(appSettingsProvider).geminiApiKey, 'AIza-sample-key');
    expect(find.text('Gemini API Key active'), findsOneWidget);

    await tester.tap(find.text('CreamTask User'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Aisyah');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(container.read(appSettingsProvider).localDisplayName, 'Aisyah');
    expect(find.text('Aisyah'), findsOneWidget);
  });

  testWidgets(
    'NotificationSettingsScreen shows master-off banner and re-enables reminders',
    (WidgetTester tester) async {
      final _DeniedNotifications notifications = _DeniedNotifications();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(notifications),
          initialAppSettingsProvider.overrideWithValue(
            const AppSettings(notificationsEnabled: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const NotificationSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('All task reminders are paused in Settings.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();

      expect(container.read(appSettingsProvider).notificationsEnabled, isTrue);
      expect(
        find.text('All task reminders are paused in Settings.'),
        findsNothing,
      );
    },
  );
}
