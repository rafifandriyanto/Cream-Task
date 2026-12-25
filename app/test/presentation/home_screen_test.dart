import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/screens/home/home_screen.dart';

const StatsSnapshot emptyStats = StatsSnapshot(totalCompleted: 0, streak: 0);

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
    recurrenceDays: 0,
    recurrenceMonthDay: 0,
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
  DateTime? selectedDate,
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
      allSubtasksProvider.overrideWith(
        (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
      ),
      subtasksProvider.overrideWith(
        (Ref ref, String id) => Stream<List<Subtask>>.value(const <Subtask>[]),
      ),
      authControllerProvider.overrideWith(_SignedOutAuthController.new),
      if (selectedDate != null)
        selectedDateProvider.overrideWith(
          () => _FixedSelectedDate(selectedDate),
        ),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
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
    final DateTime selected = DateTime(now.year, now.month, now.day);
    final Task task = buildTask(
      categoryId: study.id,
      dueDate: DateTime(selected.year, selected.month, selected.day, 12),
    );
    final Task futureTask = buildTask(
      id: 'task-2',
      title: 'Weekly design review',
      dueDate: selected.add(const Duration(days: 1, hours: 10)),
    );
    await tester.pumpWidget(
      buildHome(
        tasks: <Task>[task],
        allTasks: <Task>[task, futureTask],
        categories: <Category>[study],
        selectedDate: selected,
      ),
    );
    await tester.pump();

    expect(find.text('Finish the report'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Weekly design review'), findsOneWidget);
    expect(find.bySemanticsLabel('New task'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Matrix'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);
  });

  testWidgets('home shows the empty state when the day has no tasks', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildHome());
    await tester.pump();

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.bySemanticsLabel('New task'), findsOneWidget);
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

  testWidgets('home header tap targets meet 48dp', (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildHome());
    await tester.pump();

    final Finder tooltips = find.byTooltip('Open weekly review');
    expect(tooltips, findsAtLeastNWidgets(1));
    for (final Element element in tooltips.evaluate()) {
      final Size size = tester.getSize(
        find.byElementPredicate((Element e) => e == element),
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('home header does not overflow at 1.3 text scale', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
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
            (Ref ref) => Stream<StatsSnapshot>.value(emptyStats),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) =>
                Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          authControllerProvider.overrideWith(_SignedOutAuthController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

class _FixedSelectedDate extends SelectedDateController {
  _FixedSelectedDate(this._date);
  final DateTime _date;
  @override
  DateTime build() => _date;
}
