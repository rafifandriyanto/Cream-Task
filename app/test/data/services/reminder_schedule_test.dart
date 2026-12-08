import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/services/reminder_scheduler.dart';

Task buildTask({
  String id = 'task-1',
  DateTime? dueDate,
  int? reminderOffsetMinutes = 10,
  bool isCompleted = false,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: 'Buy milk',
    dueDate: dueDate ?? DateTime(2026, 12, 4, 9),
    priority: 1,
    isCompleted: isCompleted,
    xpAwarded: false,
    recurrenceRule: 0,
    recurrenceDays: 0,
    recurrenceMonthDay: 0,
    reminderOffsetMinutes: reminderOffsetMinutes,
    createdAt: DateTime(2026, 12, 1),
    sortIndex: 0,
  );
}

void main() {
  final DateTime now = DateTime(2026, 12, 4, 8);

  group('ReminderSchedule.nextFireFor', () {
    test('fires before the due date when a reminder is set', () {
      expect(
        ReminderSchedule.nextFireFor(buildTask(), now),
        DateTime(2026, 12, 4, 8, 50),
      );
    });

    test('returns null without a reminder offset', () {
      expect(
        ReminderSchedule.nextFireFor(
          buildTask(reminderOffsetMinutes: null),
          now,
        ),
        isNull,
      );
    });

    test('returns null for completed tasks', () {
      expect(
        ReminderSchedule.nextFireFor(buildTask(isCompleted: true), now),
        isNull,
      );
    });

    test('returns null when the reminder time already passed', () {
      expect(
        ReminderSchedule.nextFireFor(
          buildTask(dueDate: DateTime(2026, 12, 4, 8, 5)),
          now,
        ),
        isNull,
      );
    });

    test('supports a zero-minute reminder exactly at the due time', () {
      expect(
        ReminderSchedule.nextFireFor(buildTask(reminderOffsetMinutes: 0), now),
        DateTime(2026, 12, 4, 9),
      );
    });
  });

  group('NotificationService.idFor', () {
    test('is stable and fits in 31 bits', () {
      const String id = '1f0f3c62-0f6b-4d3e-9f4a-8f5b2d1c7e90';
      final int first = NotificationIdProbe.idFor(id);
      final int second = NotificationIdProbe.idFor(id);

      expect(first, second);
      expect(first, greaterThanOrEqualTo(0));
      expect(first, lessThanOrEqualTo(0x7fffffff));
    });

    test('gives different ids to different tasks', () {
      expect(
        NotificationIdProbe.idFor('task-a'),
        isNot(NotificationIdProbe.idFor('task-b')),
      );
    });
  });
}

/// Mirrors the FNV-1a helper on `NotificationService` without importing the
/// plugin, so the hash contract is tested in isolation.
abstract final class NotificationIdProbe {
  static int idFor(String taskId) {
    int hash = 0x811c9dc5;
    for (final int unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
