import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/data/services/notification_actions.dart';
import 'package:app/data/services/notification_service.dart';
import 'package:app/data/services/reminder_scheduler.dart';

class RecordingReminderScheduler implements ReminderScheduler {
  final List<Task> scheduled = <Task>[];
  final List<String> cancelled = <String>[];

  @override
  Future<void> scheduleTask(Task task) async => scheduled.add(task);

  @override
  Future<void> cancelTask(String taskId) async => cancelled.add(taskId);
}

class RecordingNotificationService extends NotificationService {
  final List<String> snoozed = <String>[];
  final List<int> snoozeMinutesUsed = <int>[];

  @override
  Future<void> snoozeTask(
    Task task, {
    int minutes = NotificationService.defaultSnoozeMinutes,
  }) async {
    snoozed.add(task.id);
    snoozeMinutesUsed.add(minutes);
  }
}

NotificationResponse actionResponse(String taskId, String actionId) {
  return NotificationResponse(
    notificationResponseType:
        NotificationResponseType.selectedNotificationAction,
    actionId: actionId,
    payload: taskId,
  );
}

void main() {
  late AppDatabase db;
  late TaskRepository repository;
  late RecordingNotificationService notifications;
  late NotificationActions actions;
  final DateTime now = DateTime(2026, 12, 4, 10);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notifications = RecordingNotificationService();
    repository = TaskRepository(
      db,
      StatsRepository(db, clock: () => now),
      reminders: RecordingReminderScheduler(),
      clock: () => now,
    );
    actions = NotificationActions(
      repository: repository,
      notifications: notifications,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Mark done completes the task', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    await actions.handle(
      actionResponse(task.id, NotificationService.markDoneActionId),
    );

    final Task? updated = await repository.findTask(task.id);
    expect(updated?.isCompleted, isTrue);
    expect(updated?.completedAt, isNotNull);
  });

  test('Snooze asks the notification service to re-arm the reminder', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    await actions.handle(
      actionResponse(task.id, NotificationService.snoozeActionId),
    );

    expect(notifications.snoozed, <String>[task.id]);
  });

  test('Snooze ignores completed tasks', () async {
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );
    await repository.setTaskCompleted(task.id, completed: true);

    await actions.handle(
      actionResponse(task.id, NotificationService.snoozeActionId),
    );

    expect(notifications.snoozed, isEmpty);
  });

  test('unknown payloads and plain taps are ignored', () async {
    await actions.handle(
      actionResponse('missing', NotificationService.markDoneActionId),
    );
    await actions.handle(
      const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: 'missing',
      ),
    );

    expect(notifications.snoozed, isEmpty);
  });

  test('Snooze uses configured snoozeMinutesReader value', () async {
    final NotificationActions customActions = NotificationActions(
      repository: repository,
      notifications: notifications,
      snoozeMinutesReader: () => 30,
    );
    final Task task = await repository.createTask(
      title: 'Standup',
      dueDate: DateTime(2026, 12, 4, 11),
      reminderOffsetMinutes: 15,
    );

    await customActions.handle(
      actionResponse(task.id, NotificationService.snoozeActionId),
    );

    expect(notifications.snoozeMinutesUsed, <int>[30]);
  });
}
