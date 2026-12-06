import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/widgets/progress_ring.dart';
import 'package:app/presentation/widgets/task_card.dart';

Task buildTask({
  String id = 'task-1',
  String title = 'Finish the report',
  String? description,
  DateTime? dueDate,
  int priority = 1,
  String? categoryId,
  bool isCompleted = false,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: title,
    description: description,
    dueDate: dueDate ?? DateTime(2026, 12, 4, 9, 30),
    priority: priority,
    categoryId: categoryId,
    isCompleted: isCompleted,
    xpAwarded: false,
    recurrenceRule: 0,
    createdAt: DateTime(2026, 12, 1),
    sortIndex: 0,
  );
}

const Category study = Category(
  id: 'cat-study',
  name: 'Study',
  colorHex: '#FFE0B2',
);

Widget wrap(
  Widget child, {
  String taskId = 'task-1',
  List<Subtask> subtasks = const <Subtask>[],
}) {
  return ProviderScope(
    overrides: [
      // Replace the Drift-backed stream with a static one: no real async work
      // means widget tests stay inside fake_async and never hang.
      allSubtasksProvider.overrideWith(
        (Ref ref) => Stream<List<Subtask>>.value(subtasks),
      ),
      subtasksProvider.overrideWith(
        (Ref ref, String id) => Stream<List<Subtask>>.value(subtasks),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('task card shows title, time and category', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        TaskCard(
          task: buildTask(
            description: 'Include the Q4 numbers',
            categoryId: study.id,
          ),
          category: study,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Finish the report'), findsOneWidget);
    expect(find.text('Include the Q4 numbers'), findsOneWidget);
    expect(find.text('09:30'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);
  });

  testWidgets('task card strikes through a completed task', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(TaskCard(task: buildTask(isCompleted: true))),
    );
    await tester.pump();

    final Text title = tester.widget<Text>(
      find.text('Finish the report'),
    );
    expect(title.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('task card shows a progress ring when subtasks exist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        TaskCard(task: buildTask()),
        subtasks: const <Subtask>[
          Subtask(
            id: 's1',
            taskId: 'task-1',
            title: 'Draft',
            isCompleted: true,
            sortIndex: 0,
          ),
          Subtask(
            id: 's2',
            taskId: 'task-1',
            title: 'Review',
            isCompleted: false,
            sortIndex: 1,
          ),
        ],
      ),
    );
    await tester.pump();

    expect(find.byType(ProgressRing), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
  });

  testWidgets('tapping the card fires onTap', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      wrap(
        TaskCard(
          task: buildTask(title: 'Tap me'),
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Tap me'));
    await tester.pump();

    expect(taps, 1);
  });
}
