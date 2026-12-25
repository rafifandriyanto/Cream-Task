import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/date_formatter.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/domain/entities/task_priority.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/screens/home/home_screen.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';
import 'package:app/presentation/widgets/animated_checkmark.dart';
import 'package:app/presentation/widgets/cream_bottom_nav.dart';
import 'package:app/presentation/widgets/cream_toast.dart';
import 'package:app/presentation/widgets/sliding_segmented_control.dart';
import 'package:app/presentation/widgets/tap_ripple.dart';
import 'package:app/presentation/widgets/task_card.dart';

class _SignedOutAuth extends AuthController {
  @override
  AuthState build() => const AuthState();
}

class _FixedDateController extends SelectedDateController {
  _FixedDateController(this._date);
  final DateTime _date;

  @override
  DateTime build() => _date;
}

void main() {
  testWidgets('AnimatedCheckmark honors toggle and Reduced Motion without hang', (
    WidgetTester tester,
  ) async {
    bool checked = false;
    late StateSetter setLocalState;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                setLocalState = setState;
                return CheckmarkToggleBadge(
                  checked: checked,
                  semanticLabel: 'Complete',
                  onToggle: () => setState(() => checked = !checked),
                );
              },
            ),
          ),
        ),
      ),
    );

    final Size badgeTarget = tester.getSize(find.byType(CheckmarkToggleBadge));
    expect(badgeTarget.width, greaterThanOrEqualTo(48));
    expect(badgeTarget.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byType(CheckmarkToggleBadge));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(checked, isTrue);

    setLocalState(() => checked = false);
    await tester.pumpAndSettle();
    expect(checked, isFalse);

    // Reduced Motion snaps cleanly.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: AnimatedCheckmark(
              checked: true,
              color: AppTheme.light.colorScheme.onSecondary,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SlidingSegmentedControl settles smoothly after mid-flight reversal', (
    WidgetTester tester,
  ) async {
    String selected = 'all';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SlidingSegmentedControl<String>(
                  value: selected,
                  segments: const <SlidingSegment<String>>[
                    SlidingSegment<String>(value: 'all', label: 'All'),
                    SlidingSegment<String>(value: 'active', label: 'Active'),
                    SlidingSegment<String>(value: 'done', label: 'Done'),
                  ],
                  onChanged: (String next) => setState(() => selected = next),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();

    expect(selected, 'active');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hero routes transition smoothly from Home to TaskDetail and AddTask', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final DateTime today = startOfDay(DateTime.now());
    final Task task = Task(
      id: 'hero-t1',
      userId: 'local',
      title: 'Polish micro-interactions',
      description: 'Verify smooth Hero card transition without overflow',
      dueDate: DateTime(today.year, today.month, today.day, 11),
      priority: 1,
      isCompleted: false,
      xpAwarded: false,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: today,
      sortIndex: 0,
    );

    final ProviderContainer container = ProviderContainer(
      overrides: [
        firebaseConfiguredProvider.overrideWithValue(false),
        authControllerProvider.overrideWith(_SignedOutAuth.new),
        selectedDateProvider.overrideWith(() => _FixedDateController(today)),
        tasksForSelectedDayProvider.overrideWith(
          (Ref ref) => Stream<List<Task>>.value(<Task>[task]),
        ),
        allTasksProvider.overrideWith(
          (Ref ref) => Stream<List<Task>>.value(<Task>[task]),
        ),
        categoriesProvider.overrideWith(
          (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
        ),
        statsProvider.overrideWith(
          (Ref ref) => Stream<StatsSnapshot>.value(
            const StatsSnapshot(totalCompleted: 1, streak: 1),
          ),
        ),
        allSubtasksProvider.overrideWith(
          (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
        ),
        taskProvider('hero-t1').overrideWith(
          (Ref ref) => Stream<Task?>.value(task),
        ),
        subtasksProvider('hero-t1').overrideWith(
          (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final GoRouter router = container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // TaskCard -> TaskDetailScreen Hero morph (inspect intermediate frame too).
    await tester.tap(find.text('Polish micro-interactions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('Task Detail'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // CreamBottomNav Split-Dock `+` -> AddTaskScreen Hero morph.
    await tester.tap(find.bySemanticsLabel('New task'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('Create task'), findsOneWidget);
  });

  testWidgets('Center Dock supports scroll-compact mode and centered quick bar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final ValueNotifier<bool> compact = ValueNotifier<bool>(false);
    addTearDown(compact.dispose);
    int lastSelectedTab = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: CreamBottomNav(
            activeIndex: 0,
            compactListenable: compact,
            onTabSelected: (int idx) => lastSelectedTab = idx,
            onAddTap: () {},
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    expect(lastSelectedTab, 2);

    // Compact scroll mode hides labels cleanly while preserving icons.
    compact.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsNothing);

    compact.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);

    // Long-press `+` opens quick create dock (Task · Habit · Focus).
    await tester.longPress(find.bySemanticsLabel('New task'));
    await tester.pumpAndSettle();
    expect(find.text('Task'), findsOneWidget);
    expect(find.text('Habit'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);

    // The quick-create pill floats centered above the centered `+` button and
    // stays inside the screen bounds.
    final Rect dockRect = tester.getRect(find.byKey(const Key('quick-create-dock')));
    expect(dockRect.center.dx, closeTo(412 / 2, 0.5));
    expect(dockRect.left, greaterThanOrEqualTo(AppSpacing.lg));
    expect(dockRect.right, lessThanOrEqualTo(412 - AppSpacing.lg));
    final Rect addRect = tester.getRect(find.bySemanticsLabel('New task'));
    expect(dockRect.bottom, lessThan(addRect.top));
  });

  testWidgets('Home collapses milestones by default and animates task completion', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));
    final Category dev = await repo.createCategory(
      name: 'Development',
      colorHex: '#FFE0B2',
    );
    final DateTime today = startOfDay(DateTime.now());
    await repo.createTask(
      title: 'Write tests',
      dueDate: DateTime(today.year, today.month, today.day, 10),
      categoryId: dev.id,
    );
    await repo.createTask(
      title: 'Ship release',
      dueDate: DateTime(today.year, today.month, today.day, 14),
      categoryId: dev.id,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          taskRepositoryProvider.overrideWithValue(repo),
          firebaseConfiguredProvider.overrideWithValue(false),
          authControllerProvider.overrideWith(_SignedOutAuth.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Milestones stay collapsed into 1 summary row by default inside a
    // Material surface so InkWell ripples clip cleanly to rounded corners.
    expect(find.text('Milestones'), findsOneWidget);
    expect(find.text('Development'), findsNWidgets(2)); // Only in 2 task cards.
    final Material milestoneMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Milestones'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(milestoneMaterial.clipBehavior, Clip.antiAlias);
    expect(milestoneMaterial.shape, isA<RoundedRectangleBorder>());

    // Tapping Milestones expands details cleanly.
    await tester.ensureVisible(find.text('Milestones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Milestones'));
    await tester.pumpAndSettle();
    expect(find.text('Development'), findsNWidgets(3));

    // Completing top task animates Clear-style reorder smoothly.
    await tester.ensureVisible(find.text('Write tests'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Mark as done').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);

    hideCreamToast();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('AddTaskScreen renders 7 weekdays in one row without orphan pill', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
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

    await tester.ensureVisible(find.text('Custom days'));
    await tester.tap(
      find.ancestor(
        of: find.text('Custom days'),
        matching: find.byType(TapRipple),
      ),
    );
    await tester.pumpAndSettle();

    final double monY = tester.getCenter(find.text('Mon')).dy;
    final double sunY = tester.getCenter(find.text('Sun')).dy;
    expect((monY - sunY).abs(), lessThan(2.0));
  });

  testWidgets('TaskCard long-press opens anchored quick menu and mutates task', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final TaskRepository repo = TaskRepository(db, StatsRepository(db));
    final DateTime today = startOfDay(DateTime.now());
    final Task created = await repo.createTask(
      title: 'Send release notes',
      dueDate: DateTime(today.year, today.month, today.day, 15),
      priority: TaskPriority.medium,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          taskRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: TaskCard(task: created),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Send release notes'));
    await tester.pumpAndSettle();

    expect(find.text('High prio'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('High prio'));
    await tester.pumpAndSettle();

    final Task? promoted = await repo.findTask(created.id);
    expect(promoted?.priority, TaskPriority.high.value);
    expect(find.text('Priority set to High'), findsOneWidget);

    hideCreamToast();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
