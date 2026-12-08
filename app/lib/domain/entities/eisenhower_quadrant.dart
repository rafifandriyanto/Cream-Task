import '../../core/l10n/app_language.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/database/app_database.dart';

/// Eisenhower quadrants: importance from [Task.priority], urgency from the due
/// date. "Urgent" means due today or already overdue.
enum EisenhowerQuadrant {
  doFirst,
  schedule,
  delegate,
  eliminate;

  String get title => switch (this) {
    EisenhowerQuadrant.doFirst => AppLanguage.tr('Do first', 'Kerjakan dulu'),
    EisenhowerQuadrant.schedule => AppLanguage.tr('Schedule', 'Jadwalkan'),
    EisenhowerQuadrant.delegate => AppLanguage.tr('Delegate', 'Delegasikan'),
    EisenhowerQuadrant.eliminate => AppLanguage.tr('Eliminate', 'Hapus'),
  };

  String get hint => switch (this) {
    EisenhowerQuadrant.doFirst =>
      AppLanguage.tr('Important and urgent', 'Penting dan mendesak'),
    EisenhowerQuadrant.schedule =>
      AppLanguage.tr('Important, not urgent', 'Penting, tidak mendesak'),
    EisenhowerQuadrant.delegate =>
      AppLanguage.tr('Urgent, not important', 'Mendesak, tidak penting'),
    EisenhowerQuadrant.eliminate =>
      AppLanguage.tr('Neither', 'Tidak keduanya'),
  };
}

const int importantPriorityThreshold = 2;

/// Urgent tasks are due before tomorrow, so overdue work always surfaces.
bool isUrgent(Task task, {required DateTime now}) {
  final DateTime tomorrow = addDays(startOfDay(now), 1);
  return task.dueDate.isBefore(tomorrow);
}

EisenhowerQuadrant quadrantFor(Task task, {required DateTime now}) {
  final bool important =
      task.priority >= importantPriorityThreshold;
  final bool urgent = isUrgent(task, now: now);

  if (important) {
    return urgent
        ? EisenhowerQuadrant.doFirst
        : EisenhowerQuadrant.schedule;
  }
  return urgent ? EisenhowerQuadrant.delegate : EisenhowerQuadrant.eliminate;
}

/// Splits open tasks into the four quadrants, sorted by due date.
Map<EisenhowerQuadrant, List<Task>> groupByQuadrant(
  List<Task> tasks, {
  required DateTime now,
}) {
  final Map<EisenhowerQuadrant, List<Task>> grouped =
      <EisenhowerQuadrant, List<Task>>{
        for (final EisenhowerQuadrant quadrant in EisenhowerQuadrant.values)
          quadrant: <Task>[],
      };
  for (final Task task in tasks) {
    if (task.isCompleted) {
      continue;
    }
    grouped[quadrantFor(task, now: now)]!.add(task);
  }
  for (final List<Task> bucket in grouped.values) {
    bucket.sort((Task a, Task b) => a.dueDate.compareTo(b.dueDate));
  }
  return grouped;
}
