import 'recurrence_rule.dart';
import 'task_priority.dart';

/// A task draft produced by an AI parser before it is written to Drift.
class ParsedTask {
  const ParsedTask({
    required this.title,
    this.dueDate,
    this.priority = TaskPriority.medium,
    this.categoryName,
    this.recurrence = RecurrenceRule.none,
    this.reminderOffsetMinutes,
    this.labels = const <String>[],
    this.usedOfflineFallback = false,
  });

  final String title;
  final DateTime? dueDate;
  final TaskPriority priority;
  final String? categoryName;
  final RecurrenceRule recurrence;
  final int? reminderOffsetMinutes;
  final List<String> labels;
  final bool usedOfflineFallback;

  ParsedTask copyWith({
    bool? usedOfflineFallback,
    List<String>? labels,
  }) {
    return ParsedTask(
      title: title,
      dueDate: dueDate,
      priority: priority,
      categoryName: categoryName,
      recurrence: recurrence,
      reminderOffsetMinutes: reminderOffsetMinutes,
      labels: labels ?? this.labels,
      usedOfflineFallback: usedOfflineFallback ?? this.usedOfflineFallback,
    );
  }
}
