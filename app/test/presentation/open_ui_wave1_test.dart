import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/providers/focus_timer_provider.dart';
import 'package:app/presentation/screens/home/home_screen.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';
import 'package:app/presentation/widgets/ai_input_bar.dart';
import 'package:app/presentation/widgets/cream_toast.dart';
import 'package:app/presentation/widgets/interactive_focus_ring.dart';
import 'package:app/presentation/widgets/tap_ripple.dart';

class _SignedOutAuth extends AuthController {
  @override
  AuthState build() => const AuthState();
}

class _RecordingTaskRepository extends TaskRepository {
  _RecordingTaskRepository(super.db, super.stats);

  final List<String> completedIds = <String>[];

  @override
  Future<void> setTaskCompleted(String id, {required bool completed}) async {
    if (completed) {
      completedIds.add(id);
    }
  }
}

void main() {
  testWidgets('showCreamToast displays top pill toast and handles action', (
    WidgetTester tester,
  ) async {
    bool actionTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return Center(
                child: FilledButton(
                  onPressed: () => showCreamToast(
                    context,
                    message: 'Completed task',
                    actionLabel: 'Undo',
                    onAction: () => actionTapped = true,
                  ),
                  child: const Text('Trigger'),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();

    expect(find.text('Completed task'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(actionTapped, isTrue);
    expect(find.text('Completed task'), findsNothing);
  });

  testWidgets('AiInputBar respects reduced motion and submits prompt', (
    WidgetTester tester,
  ) async {
    String? submitted;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: AiInputBar(
              onSubmit: (String value) => submitted = value,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Pay bills tomorrow 9am');
    await tester.tap(find.byIcon(Symbols.arrow_upward));
    await tester.pump();

    expect(submitted, 'Pay bills tomorrow 9am');
  });

  testWidgets('HomeScreen swipe-right marks task done and triggers celebration', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final _RecordingTaskRepository repo = _RecordingTaskRepository(
      db,
      StatsRepository(db),
    );
    final DateTime now = DateTime.now();
    final Task openTask = Task(
      id: 't-swipe-1',
      userId: 'local',
      title: 'Polish UI',
      dueDate: DateTime(now.year, now.month, now.day, 15),
      priority: 1,
      isCompleted: false,
      xpAwarded: false,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: now,
      sortIndex: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(repo),
          tasksForSelectedDayProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[openTask]),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[openTask]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(totalCompleted: 1, streak: 2),
            ),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          authControllerProvider.overrideWith(_SignedOutAuth.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Polish UI'));
    await tester.pumpAndSettle();
    final TestGesture swipe = await tester.startGesture(
      tester.getCenter(find.text('Polish UI')),
    );
    await swipe.moveBy(const Offset(30, 0));
    await tester.pump();
    await swipe.moveBy(const Offset(260, 0));
    await tester.pump();
    expect(find.text('Done'), findsOneWidget);
    await swipe.up();
    await tester.pumpAndSettle();

    expect(repo.completedIds, <String>['t-swipe-1']);
    hideCreamToast();
    await tester.pumpAndSettle();
  });

  testWidgets('HomeScreen shows All-Done celebration card when tasks cleared', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final Task doneTask = Task(
      id: 't-done-1',
      userId: 'local',
      title: 'Morning standup',
      dueDate: DateTime(now.year, now.month, now.day, 9),
      priority: 1,
      isCompleted: true,
      xpAwarded: true,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: now,
      completedAt: now,
      sortIndex: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tasksForSelectedDayProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[doneTask]),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[doneTask]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(totalCompleted: 1, streak: 3),
            ),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          authControllerProvider.overrideWith(_SignedOutAuth.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1/1 cleared'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
  });

  testWidgets('AddTaskScreen opens Custom circular reminder dial and sets value', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AddTaskScreen()),
      ),
    );
    await tester.pump();

    await tester.ensureVisible(find.text('Custom...'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(of: find.text('Custom...'), matching: find.byType(TapRipple)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Custom reminder'), findsOneWidget);
    await tester.tap(find.text('45 min'));
    await tester.pump();
    await tester.tap(find.text('Set reminder'));
    await tester.pumpAndSettle();

    expect(find.text('45 min'), findsOneWidget);
  });

  testWidgets('InteractiveFocusDial HoldToStop requires full hold and Finish button works', (
    WidgetTester tester,
  ) async {
    int stopped = 0;
    int finished = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: InteractiveFocusDial(
              focus: const FocusTimerState(
                remainingSeconds: 1200,
                running: true,
                activeTaskId: 'task-1',
              ),
              onToggle: () {},
              onStop: () => stopped++,
              onFinishEarly: () => finished++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Releasing before 800 ms cancels hold safely.
    final TestGesture shortHold = await tester.startGesture(
      tester.getCenter(find.text('Hold to stop')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Keep holding...'), findsOneWidget);
    await shortHold.up();
    await tester.pump();
    expect(stopped, 0);

    // Holding past 800 ms commits stop.
    final TestGesture fullHold = await tester.startGesture(
      tester.getCenter(find.text('Hold to stop')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 850));
    await fullHold.up();
    await tester.pump();
    expect(stopped, 1);

    // Accessible finish button triggers completion.
    await tester.tap(find.byIcon(Symbols.check));
    await tester.pump();
    expect(finished, 1);
  });
}
