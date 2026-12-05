/// How a task repeats after it is completed.
///
/// `SCHEMA.md` stores this as 0 = none, 1 = daily, 2 = weekly.
enum RecurrenceRule {
  none(0),
  daily(1),
  weekly(2);

  const RecurrenceRule(this.value);

  final int value;

  static RecurrenceRule fromValue(int value) {
    return switch (value) {
      1 => RecurrenceRule.daily,
      2 => RecurrenceRule.weekly,
      _ => RecurrenceRule.none,
    };
  }

  /// The next occurrence after [date], keeping the same time of day.
  DateTime nextAfter(DateTime date) {
    return switch (this) {
      RecurrenceRule.none => date,
      RecurrenceRule.daily => DateTime(
        date.year,
        date.month,
        date.day + 1,
        date.hour,
        date.minute,
        date.second,
      ),
      RecurrenceRule.weekly => DateTime(
        date.year,
        date.month,
        date.day + 7,
        date.hour,
        date.minute,
        date.second,
      ),
    };
  }

  /// First occurrence strictly after [reference], starting from [date].
  DateTime nextAfterReference(DateTime date, DateTime reference) {
    if (this == RecurrenceRule.none) {
      return date;
    }
    DateTime next = nextAfter(date);
    while (!next.isAfter(reference)) {
      next = nextAfter(next);
    }
    return next;
  }
}
