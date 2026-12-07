import '../../core/utils/date_formatter.dart';

/// Consecutive completed days ending today.
///
/// A habit that is not done yet today still keeps its streak if yesterday was
/// completed, so the count does not reset before the day is over.
int habitStreak(Set<DateTime> doneDays, {required DateTime today}) {
  DateTime cursor = startOfDay(today);
  if (!doneDays.contains(cursor)) {
    cursor = addDays(cursor, -1);
  }

  int streak = 0;
  while (doneDays.contains(cursor)) {
    streak++;
    cursor = addDays(cursor, -1);
  }
  return streak;
}

/// Normalises entry days into a set of local midnights.
Set<DateTime> habitDays(Iterable<DateTime> days) {
  return days.map(startOfDay).toSet();
}
