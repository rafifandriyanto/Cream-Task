import '../database/app_database.dart';

/// Keeps OS-level reminders in sync with task changes.
///
/// Kept behind an interface so the repository does not depend on the
/// notification plugin and so tests can record scheduling calls.
abstract interface class ReminderScheduler {
  /// Schedules the reminder for [task], replacing any existing one.
  ///
  /// Implementations decide whether the task actually needs a reminder
  /// (no offset, completed, or already due).
  Future<void> scheduleTask(Task task);

  /// Removes the reminder for [taskId], if any.
  Future<void> cancelTask(String taskId);
}

/// Used when reminders are unavailable (tests, unsupported platforms).
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> scheduleTask(Task task) async {}

  @override
  Future<void> cancelTask(String taskId) async {}
}

/// Pure decision logic for when a task reminder should fire.
abstract final class ReminderSchedule {
  const ReminderSchedule._();

  /// The instant a reminder should fire, or `null` when the task needs none.
  static DateTime? nextFireFor(Task task, DateTime now) {
    if (task.isCompleted) {
      return null;
    }
    final int? offset = task.reminderOffsetMinutes;
    if (offset == null) {
      return null;
    }
    final DateTime fireAt = task.dueDate.subtract(Duration(minutes: offset));
    return fireAt.isAfter(now) ? fireAt : null;
  }
}
