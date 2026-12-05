import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../database/app_database.dart';
import '../repositories/stats_repository.dart';
import '../repositories/task_repository.dart';
import 'app_settings_service.dart';
import 'notification_service.dart';

/// Applies a notification action (Mark done / Snooze) to the database.
///
/// Separated from the plugin callback so it can be unit-tested with an
/// in-memory database.
class NotificationActions {
  NotificationActions({
    required this.repository,
    required this.notifications,
    int Function()? snoozeMinutesReader,
  }) : _snoozeMinutesReader = snoozeMinutesReader ?? _defaultSnoozeMinutes;

  static int _defaultSnoozeMinutes() =>
      NotificationService.defaultSnoozeMinutes;

  final TaskRepository repository;
  final NotificationService notifications;
  final int Function() _snoozeMinutesReader;

  Future<void> handle(NotificationResponse response) async {
    final String? taskId = response.payload;
    if (taskId == null || taskId.isEmpty) {
      return;
    }

    switch (response.actionId) {
      case NotificationService.markDoneActionId:
        await repository.setTaskCompleted(taskId, completed: true);
      case NotificationService.snoozeActionId:
        final Task? task = await repository.findTask(taskId);
        if (task != null && !task.isCompleted) {
          await notifications.snoozeTask(
            task,
            minutes: _snoozeMinutesReader(),
          );
        }
      default:
        // A plain tap is handled by the UI / deep link, not here.
        break;
    }
  }
}

/// Entry point invoked by `flutter_local_notifications` in a background
/// isolate when the user taps an action on a notification.
@pragma('vm:entry-point')
Future<void> notificationActionCallback(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();

  final AppSettings settings = await AppSettingsStore.readCurrent();
  final AppDatabase database = AppDatabase();
  final NotificationService notifications = NotificationService(
    settingsReader: () => settings,
  );
  try {
    await notifications.init();
    await NotificationActions(
      repository: TaskRepository(
        database,
        StatsRepository(database),
        reminders: notifications,
      ),
      notifications: notifications,
      snoozeMinutesReader: () => settings.snoozeMinutes,
    ).handle(response);
  } finally {
    await database.close();
  }
}
