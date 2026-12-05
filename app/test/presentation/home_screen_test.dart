import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/screens/home/home_screen.dart';

const StatsSnapshot emptyStats = StatsSnapshot(
  totalXp: 0,
  level: 1,
  xpIntoLevel: 0,
  streak: 0,
);

const Category study = Category(
  id: 'cat-study',
  name: 'Study',
  colorHex: '#FFE0B2',
);

Task buildTask({
  String id = 'task-1',
  String title = 'Finish the report',
  DateTime? dueDate,
  String? categoryId,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: title,
    dueDate: dueDate ?? DateTime.now().add(const Duration(hours: 1)),
    priority: 1,
    categoryId: categoryId,
    isCompleted: false,
    xpAwarded: false,
    recurrenceRule: 0,
    createdAt: DateTime.now(),
    sortIndex: 0,
  );
}

/// Home backed by static streams instead of Drift. Real database streams never
/// emit inside `fake_async`, which is what made the earlier test hang.
Widget buildHome({
  List<Task> tasks = const <Task>[],
  List<Task> allTasks = const <Task>[],
  List<Category> categories = const <Category>[],
  StatsSnapshot stats = emptyStats,
}) {
  return ProviderScope(
    overrides: [
      tasksForSelectedDayProvider.overrideWith(
        (Ref ref) => Stream<List<Task>>.value(tasks),
      ),
      allTasksProvider.overrideWith(
        (Ref ref) => Stream<List<Task>>.value(allTasks),
      ),
      categoriesProvider.overrideWith(
        (Ref ref) => Stream<List<Category>>.value(categories),
      ),
      statsProvider.overrideWith(
        (Ref ref) => Stream<StatsSnapshot>.value(stats),
      ),
      subtasksProvider.overrideWith(
        (Ref ref, String id) => Stream<List<Subtask>>.value(const <Subtask>[]),
      ),
      authControllerProvider.overrideWith(_SignedOutAuthController.new),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const HomeScreen(),
    ),
  );
}

class _SignedOutAuthController extends AuthController {
  @override
  AuthState build() => const AuthState();
}

/// Phone-sized surface so lazily built list sections (e.g. Up next) render.
void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1290, 2850);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('home renders tasks for the selected day and future Up next', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    final DateTime now = DateTime.now();
    final Task task = buildTask(categoryId: study.id);
    final Task futureTask = buildTask(
      id: 'task-2',
      title: 'Weekly design review',
      dueDate: DateTime(now.year, now.month, now.day + 1, 10),
    );
    await tester.pumpWidget(
      buildHome(
        tasks: <Task>[task],
        allTasks: <Task>[task, futureTask],
        categories: <Category>[study],
      ),
    );
    await tester.pump();

    expect(find.text('Finish the report'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Weekly design review'), findsOneWidget);
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Study'), findsWidgets);
  });

  testWidgets('home shows the empty state when the day has no tasks', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildHome());
    await tester.pump();

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('week navigation arrows meet the 48dp touch target', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildHome());
    await tester.pump();

    for (final String tooltip in <String>['Previous week', 'Next week']) {
      final Size size = tester.getSize(find.byTooltip(tooltip));
      expect(size.width, greaterThanOrEqualTo(48), reason: tooltip);
      expect(size.height, greaterThanOrEqualTo(48), reason: tooltip);
    }
  });
}
