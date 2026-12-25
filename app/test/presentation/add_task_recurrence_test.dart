import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/domain/entities/recurrence_rule.dart';
import 'package:app/domain/entities/task_priority.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';

class _CaptureRepository extends TaskRepository {
  _CaptureRepository(this._database)
    : super(_database, StatsRepository(_database));

  final AppDatabase _database;
  RecurrenceRule? capturedRule;
  int? capturedDays;
  int? capturedMonthDay;

  @override
  Future<Task> createTask({
    required String title,
    required DateTime dueDate,
    String? description,
    TaskPriority priority = TaskPriority.medium,
    String? categoryId,
    RecurrenceRule recurrence = RecurrenceRule.none,
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
    int? reminderOffsetMinutes,
    String? labels,
    String userId = StatsRepository.localUserId,
    int sortIndex = 0,
  }) async {
    capturedRule = recurrence;
    capturedDays = recurrenceDays;
    capturedMonthDay = recurrenceMonthDay;
    return Task(
      id: 'saved',
      userId: userId,
      title: title,
      dueDate: dueDate,
      priority: priority.value,
      isCompleted: false,
      xpAwarded: false,
      recurrenceRule: recurrence.value,
      recurrenceDays: recurrenceDays,
      recurrenceMonthDay: recurrenceMonthDay,
      createdAt: DateTime.now(),
      sortIndex: sortIndex,
    );
  }

  Future<void> close() => _database.close();
}

AppDatabase _database() => AppDatabase.forTesting(NativeDatabase.memory());

Widget _app(TaskRepository repository, GoRouter router) {
  return ProviderScope(
    overrides: [
      taskRepositoryProvider.overrideWithValue(repository),
      categoriesProvider.overrideWith(
        (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

GoRouter _router({DateTime? initialDueDate}) {
  return GoRouter(
    initialLocation: '/',
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
      ),
      GoRoute(
        path: '/add',
        builder: (_, _) => AddTaskScreen(initialDueDate: initialDueDate),
      ),
    ],
  );
}

void main() {
  testWidgets('custom weekdays are saved as a Monday-first bitmask', (
    WidgetTester tester,
  ) async {
    final _CaptureRepository repository = _CaptureRepository(_database());
    addTearDown(repository.close);
    // Pinned to a Tuesday so the "Custom days" first-selected weekday (the due
    // date's weekday) is deterministic instead of following the wall clock.
    final GoRouter router = _router(initialDueDate: DateTime(2026, 12, 8, 9));
    tester.view.physicalSize = const Size(500, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(repository, router));
    await tester.pump();
    router.push('/add');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Gym');
    await tester.ensureVisible(find.text('Custom days'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom days'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tue'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tue'));
    await tester.tap(find.text('Thu'));
    await tester.pump();
    await tester.ensureVisible(find.text('Create task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    expect(repository.capturedRule, RecurrenceRule.weeklyDays);
    expect(repository.capturedDays, 2 | 8);
    expect(repository.capturedMonthDay, 0);
  });

  testWidgets('monthly mode exposes a day-of-month picker', (
    WidgetTester tester,
  ) async {
    final _CaptureRepository repository = _CaptureRepository(_database());
    addTearDown(repository.close);
    final GoRouter router = _router();
    tester.view.physicalSize = const Size(500, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(repository, router));
    await tester.pump();
    router.push('/add');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    expect(find.text('Day of month'), findsOneWidget);
    expect(find.byType(DropdownButton<int>), findsOneWidget);
  });
}
