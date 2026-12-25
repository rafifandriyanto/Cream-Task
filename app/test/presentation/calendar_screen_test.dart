import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/calendar_grid.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/calendar/calendar_screen.dart';

const Category study = Category(
  id: 'cat-study',
  name: 'Study',
  colorHex: '#FFE0B2',
);

Task buildTask({
  required String id,
  required String title,
  required DateTime dueDate,
  bool isCompleted = false,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: title,
    dueDate: dueDate,
    priority: 1,
    isCompleted: isCompleted,
    xpAwarded: false,
    recurrenceRule: 0,
    recurrenceDays: 0,
    recurrenceMonthDay: 0,
    createdAt: DateTime(2026, 12, 1),
    sortIndex: 0,
  );
}

Widget buildCalendar({
  List<Task> tasks = const <Task>[],
  List<Category> categories = const <Category>[study],
  DateTime? selectedDate,
}) {
  return ProviderScope(
    overrides: [
      allTasksProvider.overrideWith(
        (Ref ref) => Stream<List<Task>>.value(tasks),
      ),
      categoriesProvider.overrideWith(
        (Ref ref) => Stream<List<Category>>.value(categories),
      ),
      allSubtasksProvider.overrideWith(
        (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
      ),
      subtasksProvider.overrideWith(
        (Ref ref, String id) => Stream<List<Subtask>>.value(const <Subtask>[]),
      ),
      if (selectedDate != null)
        selectedDateProvider.overrideWith(
          () => _FixedSelectedDate(selectedDate),
        ),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const CalendarScreen()),
  );
}

void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1290, 2850);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('monthGridCells', () {
    test('pads the first day into its Monday-first weekday column', () {
      // 1 February 2026 is a Sunday, so it needs six leading blanks.
      final List<DateTime?> cells = monthGridCells(DateTime(2026, 2, 17));

      expect(cells.length % 7, 0);
      expect(cells.first, isNull);
      expect(cells[6], DateTime(2026, 2, 1));
      expect(cells.whereType<DateTime>().length, 28);
      expect(cells.whereType<DateTime>().last, DateTime(2026, 2, 28));
    });

    test('starts on Monday when the month begins on a Monday', () {
      // 1 June 2026 is a Monday.
      final List<DateTime?> cells = monthGridCells(DateTime(2026, 6));

      expect(cells.first, DateTime(2026, 6, 1));
      expect(cells.whereType<DateTime>().length, 30);
    });

    test('addMonths rolls across year boundaries', () {
      expect(addMonths(DateTime(2026, 12), 1), DateTime(2027, 1));
      expect(addMonths(DateTime(2026, 1), -1), DateTime(2025, 12));
    });
  });

  testWidgets('calendar lists the selected day and switches day on tap', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    final DateTime selected = DateTime(2026, 12, 7);
    final Task todayTask = buildTask(
      id: 'task-1',
      title: 'Team sync',
      dueDate: DateTime(2026, 12, 7, 9),
    );
    final Task otherDayTask = buildTask(
      id: 'task-2',
      title: 'Design review',
      dueDate: DateTime(2026, 12, 9, 14),
    );

    await tester.pumpWidget(
      buildCalendar(
        tasks: <Task>[todayTask, otherDayTask],
        selectedDate: selected,
      ),
    );
    await tester.pump();

    expect(find.text('Calendar'), findsNWidgets(2));
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Team sync'), findsOneWidget);
    expect(find.text('0 / 1 done'), findsOneWidget);
    expect(find.text('Design review'), findsNothing);

    await tester.tap(find.text('9'));
    await tester.pump();

    expect(find.text('Design review'), findsOneWidget);
    expect(find.text('Team sync'), findsNothing);
    expect(find.text('0 / 1 done'), findsOneWidget);
  });

  testWidgets('calendar shows the empty day card and day dots', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildCalendar(selectedDate: DateTime(2026, 12, 7)));
    await tester.pump();

    expect(find.text('Nothing scheduled'), findsOneWidget);
    expect(find.text('Add task'), findsOneWidget);
  });

  testWidgets('month arrows move to the next month', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildCalendar(selectedDate: DateTime(2026, 12, 7)));
    await tester.pump();

    expect(
      tester.getSize(find.byTooltip('Next month')).width,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.byTooltip('Next month'));
    await tester.pump();

    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text('December 2026'), findsNothing);
  });

  testWidgets('calendar does not overflow at 1.3 text scale', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[
              buildTask(
                id: 'task-1',
                title: 'Team sync',
                dueDate: DateTime(2026, 12, 7, 9),
              ),
            ]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[study]),
          ),
          allSubtasksProvider.overrideWith(
            (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) =>
                Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          selectedDateProvider.overrideWith(
            () => _FixedSelectedDate(DateTime(2026, 12, 7)),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const CalendarScreen(),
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
