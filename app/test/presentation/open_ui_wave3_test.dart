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
import 'package:app/presentation/screens/task/task_detail_screen.dart';
import 'package:app/presentation/widgets/cream_toast.dart';
import 'package:app/presentation/widgets/tap_ripple.dart';

class _SignedOutAuth extends AuthController {
  @override
  AuthState build() => const AuthState();
}

void main() {
  test('TaskRepository creates and deletes custom categories', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));

    final Category created = await repo.createCategory(
      name: 'Mindfulness',
      colorHex: '#FFE0B2',
    );
    expect(created.name, 'Mindfulness');
    expect(created.colorHex, '#FFE0B2');

    final Category duplicate = await repo.createCategory(
      name: 'mindfulness',
      colorHex: '#FFF0C2',
    );
    expect(duplicate.id, created.id);

    final Task task = await repo.createTask(
      title: 'Buy milk',
      dueDate: DateTime(2026, 12, 25, 10),
      categoryId: created.id,
    );
    expect(task.categoryId, created.id);

    await repo.deleteCategory(created.id);
    final Task? refreshed = await repo.findTask(task.id);
    expect(refreshed?.categoryId, isNull);
  });

  test('FocusTimerNotifier switches focus and break presets cleanly', () {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(focusTimerProvider).formatted, '25:00');
    container.read(focusTimerProvider.notifier).setPreset(15);
    expect(container.read(focusTimerProvider).formatted, '15:00');
    expect(container.read(focusTimerProvider).isBreak, isFalse);

    container.read(focusTimerProvider.notifier).setPreset(5, isBreak: true);
    expect(container.read(focusTimerProvider).formatted, '05:00');
    expect(container.read(focusTimerProvider).isBreak, isTrue);
  });

  testWidgets('HomeScreen quick workspace strip tracks daily energy check-in', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tasksForSelectedDayProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(totalCompleted: 0, streak: 0),
            ),
          ),
          allSubtasksProvider.overrideWith(
            (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          authControllerProvider.overrideWith(_SignedOutAuth.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Matrix'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Check energy'), findsOneWidget);

    await tester.ensureVisible(find.text('Check energy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check energy'));
    await tester.pumpAndSettle();
    expect(find.text('How is your energy today?'), findsOneWidget);

    await tester.tap(find.text('High · Ready to roll'));
    await tester.pumpAndSettle();
    expect(find.text('High energy'), findsOneWidget);
  });

  testWidgets('AddTaskScreen New opens custom category sheet and saves', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          taskRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AddTaskScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final Finder newButton = find.byKey(
      const ValueKey<String>('category-new-button'),
    );
    await tester.scrollUntilVisible(
      newButton,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(newButton).height, greaterThanOrEqualTo(48));
    await tester.tap(newButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('New category'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Fitness');
    await tester.ensureVisible(find.text('Save category'));
    await tester.tap(find.text('Save category'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Added category "Fitness"'), findsOneWidget);
    expect(find.text('Fitness'), findsOneWidget);

    hideCreamToast();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('AddTaskScreen category picker selects, clears and offers new', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          taskRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AddTaskScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final Finder selector = find.byKey(
      const ValueKey<String>('category-selector'),
    );
    await tester.scrollUntilVisible(
      selector,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(selector).height, greaterThanOrEqualTo(48));
    expect(
      find.descendant(of: selector, matching: find.text('No category')),
      findsOneWidget,
    );

    await tester.tap(selector);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Choose category'), findsOneWidget);
    expect(find.text('New category'), findsOneWidget);
    await tester.tap(
      find.ancestor(of: find.text('Design'), matching: find.byType(TapRipple)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      find.descendant(of: selector, matching: find.text('Design')),
      findsOneWidget,
    );

    await tester.tap(selector);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(
      find.ancestor(
        of: find.text('No category'),
        matching: find.byType(TapRipple),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      find.descendant(of: selector, matching: find.text('No category')),
      findsOneWidget,
    );

    await tester.tap(selector);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.text('New category'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Category name'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('AddTaskScreen category row fits compact screens and big text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          taskRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (BuildContext context, Widget? child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(1.45),
              ),
              child: child!,
            );
          },
          home: const AddTaskScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final Finder selector = find.byKey(
      const ValueKey<String>('category-selector'),
    );
    final Finder newButton = find.byKey(
      const ValueKey<String>('category-new-button'),
    );
    await tester.scrollUntilVisible(
      selector,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(selector).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(newButton).height, greaterThanOrEqualTo(48));
    expect(tester.getTopLeft(selector).dx, greaterThanOrEqualTo(0));
    expect(tester.getTopRight(newButton).dx, lessThanOrEqualTo(320));

    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(find.text('Choose category'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('TaskDetailScreen focus mode renders inline Start focus timer', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final Task task = Task(
      id: 'td-1',
      userId: 'local',
      title: 'Deep architecture spec',
      dueDate: DateTime(now.year, now.month, now.day, 14),
      priority: 2,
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
          taskProvider('td-1').overrideWith((Ref ref) => Stream<Task?>.value(task)),
          subtasksProvider('td-1').overrideWith(
            (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TaskDetailScreen(taskId: 'td-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Symbols.center_focus_strong));
    await tester.pumpAndSettle();

    expect(find.text('Start focus'), findsOneWidget);
    await tester.tap(find.text('Start focus'));
    await tester.pump(const Duration(seconds: 2));

    expect(find.textContaining('Pause · 24:5'), findsOneWidget);
  });
}
