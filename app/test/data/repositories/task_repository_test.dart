import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/domain/entities/recurrence_rule.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/domain/entities/task_priority.dart';

void main() {
  late AppDatabase db;
  late StatsRepository stats;
  late TaskRepository repository;
  final DateTime now = DateTime(2026, 12, 2, 12);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    stats = StatsRepository(db, clock: () => now);
    repository = TaskRepository(db, stats, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates, finds, updates and deletes a task', () async {
    final Task task = await repository.createTask(
      title: 'Buy milk',
      dueDate: DateTime(2026, 12, 2, 9),
    );

    expect(task.title, 'Buy milk');
    expect(task.priority, TaskPriority.medium.value);
    expect((await repository.findTask(task.id))?.id, task.id);

    await repository.editTask(
      task.id,
      title: 'Buy oat milk',
      dueDate: task.dueDate,
    );
    expect((await repository.findTask(task.id))?.title, 'Buy oat milk');

    await repository.deleteTask(task.id);
    expect(await repository.findTask(task.id), isNull);
  });

  test('watchTasksForDay only returns tasks due that day', () async {
    await repository.createTask(
      title: 'Today',
      dueDate: DateTime(2026, 12, 2, 9),
    );
    await repository.createTask(
      title: 'Tomorrow',
      dueDate: DateTime(2026, 12, 3, 9),
    );

    final List<Task> tasks = await repository
        .watchTasksForDay(DateTime(2026, 12, 2, 23))
        .first;

    expect(tasks.map((Task t) => t.title), <String>['Today']);
  });

  test('completing a task records the day', () async {
    await repository.createTask(
      title: 'Still open today',
      dueDate: DateTime(2026, 12, 2, 11),
    );
    final Task task = await repository.createTask(
      title: 'Finish report',
      dueDate: DateTime(2026, 12, 2, 9),
    );

    await repository.setTaskCompleted(task.id, completed: true);

    final StatsSnapshot snapshot = await stats.load(now: now);
    final DailyStat? day = await db.statsDao.dailyStatFor(now);

    expect(snapshot.totalCompleted, 1);
    expect(day?.tasksCompleted, 1);
    expect((await repository.findTask(task.id))?.isCompleted, isTrue);
  });

  test('completing every task due today records both completions', () async {
    final Task first = await repository.createTask(
      title: 'First',
      dueDate: DateTime(2026, 12, 2, 9),
    );
    final Task second = await repository.createTask(
      title: 'Second',
      dueDate: DateTime(2026, 12, 2, 10),
    );

    await repository.setTaskCompleted(first.id, completed: true);
    expect((await stats.load(now: now)).totalCompleted, 1);

    await repository.setTaskCompleted(second.id, completed: true);

    final StatsSnapshot snapshot = await stats.load(now: now);
    expect(snapshot.totalCompleted, 2);
    expect((await db.statsDao.dailyStatFor(now))?.tasksCompleted, 2);
  });

  test('re-completing a task does not record completion twice', () async {
    await repository.createTask(
      title: 'Still open today',
      dueDate: DateTime(2026, 12, 2, 11),
    );
    final Task task = await repository.createTask(
      title: 'One task',
      dueDate: DateTime(2026, 12, 2, 9),
    );

    await repository.setTaskCompleted(task.id, completed: true);
    await repository.setTaskCompleted(task.id, completed: false);
    await repository.setTaskCompleted(task.id, completed: true);

    expect((await stats.load(now: now)).totalCompleted, 1);
    expect((await db.statsDao.dailyStatFor(now))?.tasksCompleted, 1);
  });

  test('completing a daily task clones the next occurrence', () async {
    final Task task = await repository.createTask(
      title: 'Daily standup',
      dueDate: DateTime(2026, 12, 2, 9),
      recurrence: RecurrenceRule.daily,
    );

    await repository.setTaskCompleted(task.id, completed: true);

    final List<Task> all = await repository.watchAllTasks().first;
    expect(all.length, 2);

    final Task clone = all.firstWhere((Task t) => t.id != task.id);
    expect(clone.title, 'Daily standup');
    expect(clone.isCompleted, isFalse);
    expect(clone.dueDate, DateTime(2026, 12, 3, 9));
  });

  test('cloning preserves selected weekdays', () async {
    final Task task = await repository.createTask(
      title: 'Gym',
      dueDate: DateTime(2026, 12, 2, 9),
      recurrence: RecurrenceRule.weeklyDays,
      recurrenceDays: 2 | 8,
    );

    await repository.setTaskCompleted(task.id, completed: true);

    final List<Task> all = await repository.watchAllTasks().first;
    final Task clone = all.firstWhere((Task t) => t.id != task.id);
    expect(clone.dueDate, DateTime(2026, 12, 3, 9));
    expect(clone.recurrenceRule, RecurrenceRule.weeklyDays.value);
    expect(clone.recurrenceDays, 2 | 8);
  });

  test('cloning preserves the monthly day', () async {
    final Task task = await repository.createTask(
      title: 'Pay rent',
      dueDate: DateTime(2026, 12, 2, 9),
      recurrence: RecurrenceRule.monthly,
      recurrenceMonthDay: 5,
    );

    await repository.setTaskCompleted(task.id, completed: true);

    final List<Task> all = await repository.watchAllTasks().first;
    final Task clone = all.firstWhere((Task t) => t.id != task.id);
    expect(clone.dueDate, DateTime(2027, 1, 5, 9));
    expect(clone.recurrenceRule, RecurrenceRule.monthly.value);
    expect(clone.recurrenceMonthDay, 5);
  });

  test(
    'undoing and re-completing a daily task does not duplicate next occurrence',
    () async {
      final Task task = await repository.createTask(
        title: 'Daily standup',
        dueDate: DateTime(2026, 12, 2, 9),
        recurrence: RecurrenceRule.daily,
      );

      await repository.setTaskCompleted(task.id, completed: true);
      await repository.setTaskCompleted(task.id, completed: false);
      await repository.setTaskCompleted(task.id, completed: true);

      final List<Task> all = await repository.watchAllTasks().first;
      expect(all.length, 2);
    },
  );

  test('subtasks can be added, checked and cascade with the task', () async {
    final Task task = await repository.createTask(
      title: 'Pack bag',
      dueDate: DateTime(2026, 12, 2, 9),
    );
    final Subtask passport = await repository.addSubtask(
      taskId: task.id,
      title: 'Passport',
    );
    await repository.addSubtask(taskId: task.id, title: 'Charger');

    await repository.setSubtaskCompleted(passport.id, completed: true);

    final List<Subtask> subtasks = await repository
        .watchSubtasks(task.id)
        .first;
    expect(subtasks.length, 2);
    expect(TaskRepository.progressFor(subtasks), 0.5);

    await repository.deleteTask(task.id);
    expect(await db.taskDao.subtasksFor(task.id), isEmpty);
  });

  test(
    'rescheduleOverdue moves open overdue tasks and preserves metadata',
    () async {
      final Task overdue = await repository.createTask(
        title: 'Overdue task',
        dueDate: DateTime(2026, 11, 30, 9, 30),
        priority: TaskPriority.high,
        categoryId: (await repository.allCategories()).first.id,
        recurrence: RecurrenceRule.weekly,
        reminderOffsetMinutes: 15,
      );
      await repository.createTask(
        title: 'Future task',
        dueDate: DateTime(2026, 12, 5, 9),
      );
      await repository
          .createTask(title: 'Done task', dueDate: DateTime(2026, 11, 29, 9))
          .then(
            (Task task) =>
                repository.setTaskCompleted(task.id, completed: true),
          );

      final int moved = await repository.rescheduleOverdue(
        targetDay: DateTime(2026, 12, 2),
      );

      expect(moved, 1);
      final Task updated = (await repository.findTask(overdue.id))!;
      expect(updated.dueDate, DateTime(2026, 12, 2, 9, 30));
      expect(updated.priority, TaskPriority.high.value);
      expect(updated.categoryId, overdue.categoryId);
      expect(updated.recurrenceRule, RecurrenceRule.weekly.value);
      expect(updated.reminderOffsetMinutes, 15);
      expect(updated.isCompleted, isFalse);

      final List<Task> all = await repository.watchAllTasks().first;
      expect(
        all.where((Task task) => task.title == 'Future task').single.dueDate,
        DateTime(2026, 12, 5, 9),
      );
    },
  );

  test('persists labels on create and edit', () async {
    final Task task = await repository.createTask(
      title: 'Review deck',
      dueDate: DateTime(2026, 12, 2, 9),
      labels: 'Kerja,Design',
    );

    expect((await repository.findTask(task.id))?.labels, 'Kerja,Design');

    await repository.editTask(
      task.id,
      title: 'Review deck v2',
      dueDate: task.dueDate,
      labels: 'Kerja',
    );

    expect((await repository.findTask(task.id))?.labels, 'Kerja');
  });

  test('categories are seeded', () async {
    final List<Category> categories = await repository.allCategories();
    expect(
      categories.map((Category c) => c.name),
      containsAll(<String>[
        'Design',
        'Meeting',
        'Errands',
        'Personal',
        'Development',
      ]),
    );
  });
}
