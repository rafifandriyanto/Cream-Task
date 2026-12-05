import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/data/services/reminder_scheduler.dart';
import 'package:app/domain/entities/recurrence_rule.dart';

class RecordingReminderScheduler implements ReminderScheduler {
  final List<Task> scheduled = <Task>[];
  final List<String> cancelled = <String>[];

  @override
  Future<void> scheduleTask(Task task) async => scheduled.add(task);

  @override
  Future<void> cancelTask(String taskId) async => cancelled.add(taskId);
}

void main() {
  late AppDatabase db;
  late RecordingReminderScheduler reminders;
  late TaskRepository repository;
  final DateTime now = DateTime(2026, 12, 4, 10);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    reminders = RecordingReminderScheduler();
    repository = TaskRepository(
      db,
      StatsRepository(db, clock: () => now),
      reminders: reminders,
      clock: () => now,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('create schedules a reminder', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    expect(reminders.scheduled.single.id, task.id);
    expect(reminders.scheduled.single.reminderOffsetMinutes, 15);
  });

  test('edit reschedules with the new due date', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );
    reminders.scheduled.clear();

    await repository.editTask(
      task.id,
      title: 'Standup (moved)',
      dueDate: DateTime(2026, 12, 4, 15),
      reminderOffsetMinutes: 30,
    );

    expect(reminders.scheduled.single.id, task.id);
    expect(reminders.scheduled.single.dueDate, DateTime(2026, 12, 4, 15));
    expect(reminders.scheduled.single.reminderOffsetMinutes, 30);
  });

  test('completing a task cancels its reminder', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    await repository.setTaskCompleted(task.id, completed: true);

    expect(reminders.cancelled, contains(task.id));
  });

  test('undoing completion schedules the reminder again', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );
    await repository.setTaskCompleted(task.id, completed: true);
    reminders.scheduled.clear();

    await repository.setTaskCompleted(task.id, completed: false);

    expect(reminders.scheduled.single.id, task.id);
    expect(reminders.scheduled.single.isCompleted, isFalse);
  });

  test('deleting a task cancels its reminder', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    await repository.deleteTask(task.id);

    expect(reminders.cancelled, contains(task.id));
  });

  test('completing a repeating task schedules the next occurrence', () async {
    final Task task = await repository.createTask(
      title: 'Daily review',
      dueDate: DateTime(2026, 12, 4, 9),
      reminderOffsetMinutes: 5,
      recurrence: RecurrenceRule.daily,
    );
    reminders.scheduled.clear();
    reminders.cancelled.clear();

    await repository.setTaskCompleted(task.id, completed: true);

    expect(reminders.cancelled, contains(task.id));
    expect(reminders.scheduled, hasLength(1));
    expect(reminders.scheduled.single.id, isNot(task.id));
    expect(reminders.scheduled.single.dueDate, DateTime(2026, 12, 5, 9));
    expect(reminders.scheduled.single.reminderOffsetMinutes, 5);
  });
}
