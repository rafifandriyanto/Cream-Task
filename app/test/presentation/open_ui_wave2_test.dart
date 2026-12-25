import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/domain/entities/task_priority.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/calendar/calendar_screen.dart';
import 'package:app/presentation/screens/habits/habits_screen.dart';
import 'package:app/presentation/screens/matrix/matrix_screen.dart';
import 'package:app/presentation/screens/review/review_screen.dart';
import 'package:app/presentation/screens/search/search_screen.dart';
import 'package:app/presentation/widgets/cream_bottom_nav.dart';
import 'package:app/presentation/widgets/cream_toast.dart';

class _FixedSelectedDate extends SelectedDateController {
  _FixedSelectedDate(this._date);
  final DateTime _date;

  @override
  DateTime build() => _date;
}

class _PriorityUpdateCall {
  const _PriorityUpdateCall(this.id, this.priority);
  final String id;
  final TaskPriority priority;
}

class _RecordingEditTaskRepository extends TaskRepository {
  _RecordingEditTaskRepository(super.db, super.stats);

  final List<_PriorityUpdateCall> priorityUpdates = <_PriorityUpdateCall>[];
  final List<String> toggledIds = <String>[];

  @override
  Future<void> editTask(
    String id, {
    required String title,
    required DateTime dueDate,
    String? description,
    TaskPriority priority = TaskPriority.medium,
    String? categoryId,
    dynamic recurrence,
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
    int? reminderOffsetMinutes,
    String? labels,
  }) async {
    priorityUpdates.add(_PriorityUpdateCall(id, priority));
  }

  @override
  Future<void> setTaskCompleted(String id, {required bool completed}) async {
    toggledIds.add(id);
  }
}

void main() {
  testWidgets('CreamBottomNav renders warm cream surface without glass', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: CreamBottomNav(
            activeIndex: 0,
            onTabSelected: (_) {},
            onAddTap: () {},
          ),
        ),
      ),
    );

    final DecoratedBox bar = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(CreamBottomNav),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final BoxDecoration decoration = bar.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
  });

  testWidgets('CalendarScreen switches between Month and Week scale and swipes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final DateTime selected = DateTime(2026, 12, 7);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          allSubtasksProvider.overrideWith(
            (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) =>
                Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          selectedDateProvider.overrideWith(() => _FixedSelectedDate(selected)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const CalendarScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('31'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    // Only the week containing Dec 7 (7..13) stays visible in week view.
    expect(find.text('7'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('31'), findsNothing);
  });

  testWidgets('MatrixScreen collapses quadrant accordion and opens Quick triage', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final _RecordingEditTaskRepository repo = _RecordingEditTaskRepository(
      db,
      StatsRepository(db),
    );
    final DateTime now = DateTime.now();
    final Task task = Task(
      id: 'mx-1',
      userId: 'local',
      title: 'Check invoices',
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
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[task]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const MatrixScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Check invoices'), findsOneWidget);

    // Open quick triage sheet and promote priority to High.
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    expect(find.text('Reschedule'), findsOneWidget);

    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();
    expect(repo.priorityUpdates.single.id, 'mx-1');
    expect(repo.priorityUpdates.single.priority, TaskPriority.high);

    hideCreamToast();
    await tester.pumpAndSettle();

    // Collapse the Delegate quadrant accordion cleanly.
    await tester.tap(find.text('Delegate'));
    await tester.pumpAndSettle();
    expect(find.text('Check invoices'), findsNothing);
  });

  testWidgets('HabitsScreen updates today progress banner and celebrates all done', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.into(db.habits).insert(
      HabitsCompanion.insert(
        id: 'h-1',
        name: 'Drink water',
        createdAt: DateTime(2026, 12, 1),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light, home: const HabitsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Today: 0 of 1 habits done'), findsOneWidget);

    final DateTime today = DateTime.now();
    await tester.tap(find.text('${today.day}'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('All habits checked today'), findsOneWidget);
    expect(find.text('All habits checked today!'), findsOneWidget);

    hideCreamToast();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('ReviewScreen opens Recap card sheet and copies summary', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final DateTime today = DateTime.now();
    final Task doneTask = Task(
      id: 'rev-1',
      userId: 'local',
      title: 'Review notes',
      dueDate: DateTime(today.year, today.month, today.day, 10),
      priority: 1,
      categoryId: 'study',
      isCompleted: true,
      xpAwarded: true,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: today,
      completedAt: today,
      sortIndex: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(totalCompleted: 5, streak: 4),
            ),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[doneTask]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[
              Category(id: 'study', name: 'Study', colorHex: '#FFE0B2'),
            ]),
          ),
          focusSessionsProvider.overrideWith(
            (Ref ref) =>
                Stream<List<FocusSession>>.value(const <FocusSession>[]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ReviewScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recap card'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly recap card'), findsOneWidget);
    expect(find.text('Top category: Study'), findsOneWidget);

    await tester.tap(find.text('Copy summary'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly summary copied'), findsOneWidget);

    hideCreamToast();
    await tester.pumpAndSettle();
  });

  testWidgets('SearchScreen filters by segmented status and swipes right to complete', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final _RecordingEditTaskRepository repo = _RecordingEditTaskRepository(
      db,
      StatsRepository(db),
    );
    final DateTime now = DateTime.now();
    final Task openTask = Task(
      id: 's-1',
      userId: 'local',
      title: 'Book train ticket',
      dueDate: DateTime(now.year, now.month, now.day, 14),
      priority: 1,
      isCompleted: false,
      xpAwarded: false,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: now,
      sortIndex: 0,
    );
    final Task doneTask = Task(
      id: 's-2',
      userId: 'local',
      title: 'Archived invoice',
      dueDate: DateTime(now.year, now.month, now.day, 10),
      priority: 0,
      isCompleted: true,
      xpAwarded: true,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: now,
      completedAt: now,
      sortIndex: 1,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(repo),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[openTask, doneTask]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) =>
                Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Book train ticket'), findsOneWidget);
    expect(find.text('Archived invoice'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Book train ticket'), findsNothing);
    expect(find.text('Archived invoice'), findsOneWidget);

    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(find.text('Book train ticket'), findsOneWidget);

    final TestGesture swipe = await tester.startGesture(
      tester.getCenter(find.text('Book train ticket')),
    );
    await swipe.moveBy(const Offset(30, 0));
    await tester.pump();
    await swipe.moveBy(const Offset(260, 0));
    await tester.pump();
    await swipe.up();
    await tester.pumpAndSettle();

    expect(repo.toggledIds, <String>['s-1']);
    hideCreamToast();
    await tester.pumpAndSettle();
  });
}
