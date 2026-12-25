import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/date_formatter.dart';
import '../../domain/entities/recurrence_rule.dart';
import '../../domain/entities/task_priority.dart';
import '../database/app_database.dart';
import '../services/reminder_scheduler.dart';
import 'stats_repository.dart';

/// CRUD and completion logic for tasks and their subtasks.
class TaskRepository {
  TaskRepository(
    this._db,
    this._stats, {
    ReminderScheduler? reminders,
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _reminders = reminders ?? const NoopReminderScheduler(),
       _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final StatsRepository _stats;
  final ReminderScheduler _reminders;
  final DateTime Function() _clock;
  final Uuid _uuid;

  Stream<List<Task>> watchTasksForDay(DateTime day) {
    return _db.taskDao.watchTasksForDay(day);
  }

  Stream<List<Task>> watchAllTasks() => _db.taskDao.watchAllTasks();

  Future<List<Task>> allTasks() => _db.taskDao.allTasks();

  Future<Task?> findTask(String id) => _db.taskDao.findTask(id);

  Stream<Task?> watchTask(String id) => _db.taskDao.watchTask(id);

  Stream<List<Subtask>> watchSubtasks(String taskId) {
    return _db.taskDao.watchSubtasks(taskId);
  }

  Stream<List<Subtask>> watchAllSubtasks() {
    return _db.taskDao.watchAllSubtasks();
  }

  Stream<List<Category>> watchCategories() => _db.taskDao.watchCategories();

  Future<List<Category>> allCategories() => _db.taskDao.allCategories();

  Future<Category> createCategory({
    required String name,
    required String colorHex,
  }) async {
    final String trimmed = name.trim();
    final List<Category> existing = await _db.taskDao.allCategories();
    for (final Category item in existing) {
      if (item.name.toLowerCase() == trimmed.toLowerCase()) {
        return item;
      }
    }
    final String id = 'cat-${_uuid.v4()}';
    await _db.taskDao.insertCategory(
      CategoriesCompanion.insert(
        id: id,
        name: trimmed,
        colorHex: colorHex,
      ),
    );
    return Category(id: id, name: trimmed, colorHex: colorHex);
  }

  Future<void> deleteCategory(String id) => _db.taskDao.deleteCategory(id);

  Future<Task> createTask({
    required String title,
    required DateTime dueDate,
    String? description,
    TaskPriority priority = TaskPriority.medium,
    String? categoryId,
    RecurrenceRule recurrence = RecurrenceRule.none,
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
    int? reminderOffsetMinutes,
    String? labels,
    String userId = StatsRepository.localUserId,
    int sortIndex = 0,
  }) async {
    final String id = _uuid.v4();
    await _db.taskDao.insertTask(
      TasksCompanion.insert(
        id: id,
        userId: Value(userId),
        title: title.trim(),
        description: Value(_emptyToNull(description)),
        dueDate: dueDate,
        priority: Value(priority.value),
        categoryId: Value(categoryId),
        recurrenceRule: Value(recurrence.value),
        recurrenceDays: Value(recurrenceDays),
        recurrenceMonthDay: Value(recurrenceMonthDay),
        reminderOffsetMinutes: Value(reminderOffsetMinutes),
        labels: Value(_emptyToNull(labels)),
        createdAt: _clock(),
        sortIndex: Value(sortIndex),
      ),
    );
    final Task? task = await _db.taskDao.findTask(id);
    if (task == null) {
      throw StateError('Task $id was not persisted.');
    }
    await _scheduleSafely(task);
    return task;
  }

  /// Updates the user-editable fields of an existing task.
  Future<void> editTask(
    String id, {
    required String title,
    required DateTime dueDate,
    String? description,
    TaskPriority priority = TaskPriority.medium,
    String? categoryId,
    RecurrenceRule recurrence = RecurrenceRule.none,
    int recurrenceDays = 0,
    int recurrenceMonthDay = 0,
    int? reminderOffsetMinutes,
    String? labels,
  }) async {
    final Task? task = await _db.taskDao.findTask(id);
    if (task == null) {
      return;
    }
    final Task updated = task.copyWith(
      title: title.trim(),
      description: Value(_emptyToNull(description)),
      dueDate: dueDate,
      priority: priority.value,
      categoryId: Value(categoryId),
      recurrenceRule: recurrence.value,
      recurrenceDays: recurrenceDays,
      recurrenceMonthDay: recurrenceMonthDay,
      reminderOffsetMinutes: Value(reminderOffsetMinutes),
      labels: Value(_emptyToNull(labels)),
    );
    await _db.taskDao.updateTask(updated);
    await _scheduleSafely(updated);
  }

  /// Moves every overdue, incomplete task to [targetDay].
  ///
  /// The original time of day, reminder offset, priority, category, and
  /// recurrence rule are preserved. Reminders are rescheduled for the new date.
  Future<int> rescheduleOverdue({required DateTime targetDay}) async {
    final DateTime today = startOfDay(_clock());
    final List<Task> overdue = (await allTasks())
        .where(
          (Task task) => !task.isCompleted && task.dueDate.isBefore(today),
        )
        .toList();

    final DateTime targetDate = startOfDay(targetDay);
    for (final Task task in overdue) {
      final DateTime nextDue = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        task.dueDate.hour,
        task.dueDate.minute,
        task.dueDate.second,
        task.dueDate.millisecond,
      );
      final Task updated = task.copyWith(dueDate: nextDue);
      await _db.taskDao.updateTask(updated);
      await _scheduleSafely(updated);
    }
    return overdue.length;
  }

  /// Persists one Pomodoro session. A stopped session is recorded with
  /// [completed] = false; a session that reaches zero is completed.
  Future<void> recordFocusSession({
    String? taskId,
    required DateTime startedAt,
    required DateTime endedAt,
    required int durationSeconds,
    required bool completed,
  }) async {
    await _db.into(_db.focusSessions).insert(
      FocusSessionsCompanion.insert(
        id: _uuid.v4(),
        taskId: Value(taskId),
        startedAt: startedAt,
        endedAt: Value(endedAt),
        durationSeconds: durationSeconds,
        completed: Value(completed),
      ),
    );
  }

  Stream<List<FocusSession>> watchFocusSessions() {
    return (_db.select(_db.focusSessions)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]))
        .watch();
  }

  Future<List<FocusSession>> allFocusSessions() {
    return (_db.select(_db.focusSessions)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]))
        .get();
  }

  Future<void> deleteTask(String id) async {
    await _cancelSafely(id);
    await _db.taskDao.deleteTask(id);
  }

  /// Marks a task done or undone.
  ///
  /// Completing a task records its completion once (tracked by `xpAwarded`)
  /// and, when the task repeats, creates the next occurrence with fresh
  /// subtasks.
  Future<void> setTaskCompleted(String id, {required bool completed}) async {
    await _db.transaction(() async {
      final Task? task = await _db.taskDao.findTask(id);
      if (task == null || task.isCompleted == completed) {
        return;
      }

      if (!completed) {
        await _db.taskDao.setCompleted(id, isCompleted: false);
        await _scheduleSafely(task.copyWith(isCompleted: false));
        return;
      }

      final DateTime now = _clock();
      await _db.taskDao.setCompleted(id, isCompleted: true, completedAt: now);
      await _cancelSafely(id);

      if (!task.xpAwarded) {
        await _stats.recordTaskCompletion(
          completedAt: now,
          userId: task.userId,
        );
        await _db.taskDao.markXpAwarded(id);
      }

      final RecurrenceRule rule = RecurrenceRule.fromValue(task.recurrenceRule);
      if (rule != RecurrenceRule.none) {
        await _cloneNextOccurrence(task, rule, now);
      }
    });
  }

  Future<Subtask> addSubtask({
    required String taskId,
    required String title,
    int sortIndex = 0,
  }) async {
    final String id = _uuid.v4();
    final String value = title.trim();
    await _db.taskDao.insertSubtask(
      SubtasksCompanion.insert(
        id: id,
        taskId: taskId,
        title: value,
        sortIndex: Value(sortIndex),
      ),
    );
    return Subtask(
      id: id,
      taskId: taskId,
      title: value,
      isCompleted: false,
      sortIndex: sortIndex,
    );
  }

  Future<void> updateSubtask(Subtask subtask) {
    return _db.taskDao.updateSubtask(subtask);
  }

  Future<void> setSubtaskCompleted(String id, {required bool completed}) {
    return _db.taskDao.setSubtaskCompleted(id, isCompleted: completed);
  }

  Future<void> deleteSubtask(String id) => _db.taskDao.deleteSubtask(id);

  /// Fraction of completed subtasks, or 0 when the task has no checklist.
  static double progressFor(List<Subtask> subtasks) {
    if (subtasks.isEmpty) {
      return 0;
    }
    final int done = subtasks.where((Subtask s) => s.isCompleted).length;
    return done / subtasks.length;
  }

  Future<void> _cloneNextOccurrence(
    Task task,
    RecurrenceRule rule,
    DateTime now,
  ) async {
    final DateTime nextDue = rule.nextAfterReference(
      task.dueDate,
      now,
      recurrenceDays: task.recurrenceDays,
      recurrenceMonthDay: task.recurrenceMonthDay,
    );
    final List<Task> existingOnDay = await _db.taskDao.tasksDueOn(nextDue);
    final bool alreadyCloned = existingOnDay.any(
      (Task candidate) =>
          !candidate.isCompleted &&
          candidate.title == task.title &&
          candidate.dueDate == nextDue &&
          candidate.recurrenceRule == task.recurrenceRule,
    );
    if (alreadyCloned) {
      return;
    }

    final String newId = _uuid.v4();
    await _db.taskDao.insertTask(
      TasksCompanion.insert(
        id: newId,
        userId: Value(task.userId),
        title: task.title,
        description: Value(task.description),
        dueDate: nextDue,
        priority: Value(task.priority),
        categoryId: Value(task.categoryId),
        recurrenceRule: Value(task.recurrenceRule),
        recurrenceDays: Value(task.recurrenceDays),
        recurrenceMonthDay: Value(task.recurrenceMonthDay),
        reminderOffsetMinutes: Value(task.reminderOffsetMinutes),
        labels: Value(task.labels),
        createdAt: now,
        sortIndex: Value(task.sortIndex),
      ),
    );

    final List<Subtask> subtasks = await _db.taskDao.subtasksFor(task.id);
    for (final Subtask subtask in subtasks) {
      await _db.taskDao.insertSubtask(
        SubtasksCompanion.insert(
          id: _uuid.v4(),
          taskId: newId,
          title: subtask.title,
          sortIndex: Value(subtask.sortIndex),
        ),
      );
    }

    final Task? next = await _db.taskDao.findTask(newId);
    if (next != null) {
      await _scheduleSafely(next);
    }
  }

  /// Reminders must never make task writes fail.
  Future<void> _scheduleSafely(Task task) async {
    try {
      await _reminders.scheduleTask(task);
    } on Object {
      // Best effort: the task is already persisted.
    }
  }

  Future<void> _cancelSafely(String taskId) async {
    try {
      await _reminders.cancelTask(taskId);
    } on Object {
      // Best effort: the task write still has to succeed.
    }
  }

  static String? _emptyToNull(String? value) {
    final String? trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
