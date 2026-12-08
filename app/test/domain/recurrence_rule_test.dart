import 'package:flutter_test/flutter_test.dart';

import 'package:app/domain/entities/recurrence_rule.dart';

void main() {
  test('daily and weekly keep their existing offsets', () {
    final DateTime date = DateTime(2026, 12, 8, 9);
    expect(RecurrenceRule.daily.nextAfter(date), DateTime(2026, 12, 9, 9));
    expect(RecurrenceRule.weekly.nextAfter(date), DateTime(2026, 12, 15, 9));
  });

  test('custom weekdays pick the next selected day', () {
    // Monday 2026-12-07, selected Tuesday (2) and Thursday (8).
    final DateTime next = RecurrenceRule.weeklyDays.nextAfter(
      DateTime(2026, 12, 7, 9),
      recurrenceDays: 2 | 8,
    );
    expect(next, DateTime(2026, 12, 8, 9));
  });

  test('custom weekdays skip the current day when reference is later', () {
    // Tuesday 2026-12-08 10:00, selected Tuesday and Thursday.
    final DateTime next = RecurrenceRule.weeklyDays.nextAfterReference(
      DateTime(2026, 12, 8, 9),
      DateTime(2026, 12, 8, 10),
      recurrenceDays: 2 | 8,
    );
    expect(next, DateTime(2026, 12, 10, 9));
  });

  test('monthly keeps the day of month', () {
    final DateTime next = RecurrenceRule.monthly.nextAfter(
      DateTime(2026, 1, 5, 8, 30),
      recurrenceMonthDay: 5,
    );
    expect(next, DateTime(2026, 2, 5, 8, 30));
  });

  test('monthly clamps day 31 to the last day of February', () {
    final DateTime next = RecurrenceRule.monthly.nextAfter(
      DateTime(2026, 1, 31, 9),
      recurrenceMonthDay: 31,
    );
    expect(next, DateTime(2026, 2, 28, 9));
  });

  test('monthly clamps day 31 to leap February 29', () {
    final DateTime next = RecurrenceRule.monthly.nextAfter(
      DateTime(2028, 1, 31, 9),
      recurrenceMonthDay: 31,
    );
    expect(next, DateTime(2028, 2, 29, 9));
  });

  test('monthly recovers day 31 after a short month', () {
    final DateTime next = RecurrenceRule.monthly.nextAfterReference(
      DateTime(2026, 1, 31, 9),
      DateTime(2026, 3, 1),
      recurrenceMonthDay: 31,
    );
    expect(next, DateTime(2026, 3, 31, 9));
  });
}
