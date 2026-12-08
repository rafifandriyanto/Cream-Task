import 'dart:math' as math;

/// How a task repeats after it is completed.
///
/// `SCHEMA.md` stores the base value as 0 = none, 1 = daily, 2 = weekly,
/// 3 = selected weekdays, 4 = monthly on a day.
enum RecurrenceRule {
  none(0),
  daily(1),
  weekly(2),
  weeklyDays(3),
  monthly(4);

  const RecurrenceRule(this.value);

  final int value;

  static RecurrenceRule fromValue(int value) {
    return switch (value) {
      1 => RecurrenceRule.daily,
      2 => RecurrenceRule.weekly,
      3 => RecurrenceRule.weeklyDays,
      4 => RecurrenceRule.monthly,
      _ => RecurrenceRule.none,
    };
  }

  /// The next occurrence after [date], keeping the same time of day.
  ///
  /// [recurrenceDays] is a Monday-first bitmask (Mon = 1, Sun = 64) used by
  /// [weeklyDays]. [recurrenceMonthDay] is the day of month used by [monthly].
  DateTime nextAfter(
    DateTime date, {
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
  }) {
    return switch (this) {
      RecurrenceRule.none => date,
      RecurrenceRule.daily => _sameTime(date, date.day + 1),
      RecurrenceRule.weekly => _sameTime(date, date.day + 7),
      RecurrenceRule.weeklyDays => _nextSelectedWeekday(date, recurrenceDays),
      RecurrenceRule.monthly => _nextMonthDay(date, recurrenceMonthDay),
    };
  }

  /// First occurrence strictly after [reference], starting from [date].
  DateTime nextAfterReference(
    DateTime date,
    DateTime reference, {
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
  }) {
    if (this == RecurrenceRule.none) {
      return date;
    }
    DateTime next = nextAfter(
      date,
      recurrenceDays: recurrenceDays,
      recurrenceMonthDay: recurrenceMonthDay,
    );
    // Bounded guard: malformed rules must not hang the clone transaction.
    for (int guard = 0; guard < 1000 && !next.isAfter(reference); guard++) {
      next = nextAfter(
        next,
        recurrenceDays: recurrenceDays,
        recurrenceMonthDay: recurrenceMonthDay,
      );
    }
    return next;
  }

  static DateTime _sameTime(DateTime date, int day) {
    return DateTime(
      date.year,
      date.month,
      day,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
    );
  }

  static DateTime _nextSelectedWeekday(DateTime date, int recurrenceDays) {
    if (recurrenceDays == 0) {
      return _sameTime(date, date.day + 7);
    }
    for (int offset = 1; offset <= 7; offset++) {
      final DateTime candidate = _sameTime(date, date.day + offset);
      final int bit = 1 << (candidate.weekday - 1);
      if ((recurrenceDays & bit) != 0) {
        return candidate;
      }
    }
    return _sameTime(date, date.day + 7);
  }

  static DateTime _nextMonthDay(DateTime date, int recurrenceMonthDay) {
    final int day = math.max(1, math.min(31, recurrenceMonthDay));
    final int nextYear = date.month == 12 ? date.year + 1 : date.year;
    final int nextMonth = date.month == 12 ? 1 : date.month + 1;
    final int lastDay = DateTime(nextYear, nextMonth + 1, 0).day;
    return DateTime(
      nextYear,
      nextMonth,
      math.min(day, lastDay),
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
    );
  }
}
