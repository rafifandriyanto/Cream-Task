/// Helpers for the month grid on the calendar screen.
///
/// The grid always starts on Monday so it lines up with [weekdayShort].
DateTime monthStart(DateTime value) => DateTime(value.year, value.month);

DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

/// Days of [month] padded with `null` cells so the first day sits under its
/// weekday column and the result always fills whole weeks.
List<DateTime?> monthGridCells(DateTime month) {
  final DateTime first = monthStart(month);
  final int leading = first.weekday - 1;
  final int daysInMonth = DateTime(first.year, first.month + 1, 0).day;
  final int total = ((leading + daysInMonth + 6) ~/ 7) * 7;

  return List<DateTime?>.generate(total, (int index) {
    final int day = index - leading + 1;
    if (day < 1 || day > daysInMonth) {
      return null;
    }
    return DateTime(first.year, first.month, day);
  });
}
