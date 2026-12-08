import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/domain/entities/eisenhower_quadrant.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/matrix/matrix_screen.dart';

Task buildTask({
  required String id,
  required String title,
  required DateTime dueDate,
  int priority = 1,
  bool isCompleted = false,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: title,
    dueDate: dueDate,
    priority: priority,
    isCompleted: isCompleted,
    xpAwarded: false,
    recurrenceRule: 0,
    recurrenceDays: 0,
    recurrenceMonthDay: 0,
    createdAt: DateTime(2026, 12, 1),
    sortIndex: 0,
  );
}

Widget buildMatrix(List<Task> tasks) {
  return ProviderScope(
    overrides: [
      allTasksProvider.overrideWith(
        (Ref ref) => Stream<List<Task>>.value(tasks),
      ),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const MatrixScreen()),
  );
}

void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1290, 2850);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  final DateTime now = DateTime(2026, 12, 7, 10);

  test('classifies tasks by importance and urgency', () {
    expect(
      quadrantFor(
        buildTask(
          id: '1',
          title: 'Done today',
          dueDate: DateTime(2026, 12, 7, 9),
          priority: 2,
        ),
        now: now,
      ),
      EisenhowerQuadrant.doFirst,
    );
    expect(
      quadrantFor(
        buildTask(
          id: '2',
          title: 'Next week',
          dueDate: DateTime(2026, 12, 20, 9),
          priority: 2,
        ),
        now: now,
      ),
      EisenhowerQuadrant.schedule,
    );
    expect(
      quadrantFor(
        buildTask(id: '3', title: 'Overdue', dueDate: DateTime(2026, 12, 1, 9)),
        now: now,
      ),
      EisenhowerQuadrant.delegate,
    );
    expect(
      quadrantFor(
        buildTask(id: '4', title: 'Someday', dueDate: DateTime(2027, 1, 10, 9)),
        now: now,
      ),
      EisenhowerQuadrant.eliminate,
    );
  });

  test(
    'grouping skips completed tasks and sorts each quadrant by due date',
    () {
      final Map<EisenhowerQuadrant, List<Task>> grouped = groupByQuadrant(
        <Task>[
          buildTask(
            id: 'a',
            title: 'Later',
            dueDate: DateTime(2026, 12, 7, 18),
            priority: 2,
          ),
          buildTask(
            id: 'b',
            title: 'Now',
            dueDate: DateTime(2026, 12, 7, 8),
            priority: 2,
          ),
          buildTask(
            id: 'c',
            title: 'Already done',
            dueDate: DateTime(2026, 12, 7, 8),
            priority: 2,
            isCompleted: true,
          ),
        ],
        now: now,
      );

      expect(
        grouped[EisenhowerQuadrant.doFirst]!.map((Task t) => t.title),
        <String>['Now', 'Later'],
      );
      expect(
        grouped.values.fold<int>(0, (int sum, List<Task> t) => sum + t.length),
        2,
      );
    },
  );

  testWidgets('matrix renders every quadrant and its open tasks', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(
      buildMatrix(<Task>[
        buildTask(
          id: 'a',
          title: 'Submit report',
          dueDate: DateTime.now(),
          priority: 2,
        ),
      ]),
    );
    await tester.pump();

    for (final String title in <String>[
      'Do first',
      'Schedule',
      'Delegate',
      'Eliminate',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('Submit report'), findsOneWidget);
    expect(find.text('Nothing here'), findsNWidgets(3));
    expect(find.textContaining('1 open task'), findsOneWidget);
  });

  testWidgets('matrix shows the empty summary when everything is done', (
    WidgetTester tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(buildMatrix(const <Task>[]));
    await tester.pump();

    expect(find.text('No open tasks to sort.'), findsOneWidget);
    expect(find.text('Nothing here'), findsNWidgets(4));
  });
}
