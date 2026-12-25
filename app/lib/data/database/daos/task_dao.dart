import 'package:drift/drift.dart';

import '../../../core/utils/date_formatter.dart';
import '../app_database.dart';
import '../tables.dart';

part 'task_dao.g.dart';

@DriftAccessor(tables: [Tasks, Subtasks, Categories])
class TaskDao extends DatabaseAccessor<AppDatabase> with _$TaskDaoMixin {
  TaskDao(super.db);

  Stream<List<Task>> watchAllTasks() {
    return (select(tasks)..orderBy([
          (t) => OrderingTerm(expression: t.isCompleted),
          (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.desc),
          (t) => OrderingTerm(expression: t.dueDate),
          (t) => OrderingTerm(expression: t.sortIndex),
        ]))
        .watch();
  }

  Future<List<Task>> allTasks() {
    return (select(tasks)..orderBy([
          (t) => OrderingTerm(expression: t.isCompleted),
          (t) => OrderingTerm(expression: t.dueDate),
        ]))
        .get();
  }

  Stream<List<Task>> watchTasksForDay(DateTime day) {
    final DateTime start = startOfDay(day);
    final DateTime end = addDays(start, 1);
    return (select(tasks)
          ..where(
            (t) =>
                t.dueDate.isBiggerOrEqualValue(start) &
                t.dueDate.isSmallerThanValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm(expression: t.isCompleted),
            (t) =>
                OrderingTerm(expression: t.priority, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.dueDate),
            (t) => OrderingTerm(expression: t.sortIndex),
          ]))
        .watch();
  }

  Future<List<Task>> tasksDueOn(DateTime day) {
    final DateTime start = startOfDay(day);
    final DateTime end = addDays(start, 1);
    return (select(tasks)..where(
          (t) =>
              t.dueDate.isBiggerOrEqualValue(start) &
              t.dueDate.isSmallerThanValue(end),
        ))
        .get();
  }

  Future<Task?> findTask(String id) {
    return (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<Task?> watchTask(String id) {
    return (select(tasks)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<void> insertTask(TasksCompanion task) => into(tasks).insert(task);

  Future<void> updateTask(Task task) => update(tasks).replace(task);

  Future<void> deleteTask(String id) {
    return (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  Future<void> setCompleted(
    String id, {
    required bool isCompleted,
    DateTime? completedAt,
  }) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        isCompleted: Value(isCompleted),
        completedAt: Value(completedAt),
      ),
    );
  }

  Future<void> markXpAwarded(String id) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      const TasksCompanion(xpAwarded: Value(true)),
    );
  }

  /// True when every task due on [day] is completed.
  Future<bool> areAllTasksDueOnComplete(DateTime day) async {
    final DateTime start = startOfDay(day);
    final DateTime end = addDays(start, 1);
    final List<Task> open =
        await (select(tasks)..where(
              (t) =>
                  t.dueDate.isBiggerOrEqualValue(start) &
                  t.dueDate.isSmallerThanValue(end) &
                  t.isCompleted.equals(false),
            ))
            .get();
    return open.isEmpty;
  }

  Stream<List<Subtask>> watchSubtasks(String taskId) {
    return (select(subtasks)
          ..where((s) => s.taskId.equals(taskId))
          ..orderBy([(s) => OrderingTerm(expression: s.sortIndex)]))
        .watch();
  }

  Stream<List<Subtask>> watchAllSubtasks() {
    return (select(subtasks)
          ..orderBy([(s) => OrderingTerm(expression: s.sortIndex)]))
        .watch();
  }

  Future<List<Subtask>> subtasksFor(String taskId) {
    return (select(subtasks)
          ..where((s) => s.taskId.equals(taskId))
          ..orderBy([(s) => OrderingTerm(expression: s.sortIndex)]))
        .get();
  }

  Future<List<Subtask>> allSubtasks() {
    return (select(
      subtasks,
    )..orderBy([(s) => OrderingTerm(expression: s.sortIndex)])).get();
  }

  Future<void> insertSubtask(SubtasksCompanion subtask) {
    return into(subtasks).insert(subtask);
  }

  Future<void> updateSubtask(Subtask subtask) {
    return update(subtasks).replace(subtask);
  }

  Future<void> setSubtaskCompleted(String id, {required bool isCompleted}) {
    return (update(subtasks)..where((s) => s.id.equals(id))).write(
      SubtasksCompanion(isCompleted: Value(isCompleted)),
    );
  }

  Future<void> deleteSubtask(String id) {
    return (delete(subtasks)..where((s) => s.id.equals(id))).go();
  }

  Stream<List<Category>> watchCategories() {
    return (select(
      categories,
    )..orderBy([(c) => OrderingTerm(expression: c.name)])).watch();
  }

  Future<List<Category>> allCategories() {
    return (select(
      categories,
    )..orderBy([(c) => OrderingTerm(expression: c.name)])).get();
  }

  Future<void> insertCategory(CategoriesCompanion category) {
    return into(categories).insert(category);
  }

  Future<void> deleteCategory(String id) async {
    await (update(tasks)..where((t) => t.categoryId.equals(id))).write(
      const TasksCompanion(categoryId: Value(null)),
    );
    await (delete(categories)..where((c) => c.id.equals(id))).go();
  }
}
