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

  test('completing a task awards 10 XP and records the day', () async {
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

    expect(snapshot.totalXp, StatsRepository.xpPerTask);
    expect(snapshot.level, 1);
    expect(day?.tasksCompleted, 1);
    expect(day?.xpEarned, StatsRepository.xpPerTask);
    expect((await repository.findTask(task.id))?.isCompleted, isTrue);
  });

  test('completing every task due today adds the 25 XP daily bonus', () async {
    final Task first = await repository.createTask(
      title: 'First',
      dueDate: DateTime(2026, 12, 2, 9),
    );
    final Task second = await repository.createTask(
      title: 'Second',
      dueDate: DateTime(2026, 12, 2, 10),
    );

    await repository.setTaskCompleted(first.id, completed: true);
    expect((await stats.load(now: now)).totalXp, StatsRepository.xpPerTask);

    await repository.setTaskCompleted(second.id, completed: true);

    final StatsSnapshot snapshot = await stats.load(now: now);
    expect(
      snapshot.totalXp,
      StatsRepository.xpPerTask * 2 + StatsRepository.dailyBonusXp,
    );
    expect((await db.statsDao.dailyStatFor(now))?.bonusAwarded, isTrue);
  });

  test('re-completing a task does not award XP twice', () async {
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

    expect((await stats.load(now: now)).totalXp, StatsRepository.xpPerTask);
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

  test('undoing and re-completing a daily task does not duplicate next occurrence', () async {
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
  });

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

  test('categories are seeded', () async {
    final List<Category> categories = await repository.allCategories();
    expect(
      categories.map((Category c) => c.name),
      containsAll(<String>['Design', 'Meeting', 'Errands', 'Personal', 'Development']),
    );
  });
}
