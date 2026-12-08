import 'package:drift/drift.dart';

/// Tasks owned by a local user (and later syncable by Firebase UID).
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant('local'))();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get priority => integer().withDefault(const Constant(1))();
  TextColumn get categoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
  BoolColumn get isCompleted =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get xpAwarded => boolean().withDefault(const Constant(false))();
  IntColumn get recurrenceRule => integer().withDefault(const Constant(0))();
  /// Monday-first bitmask: Mon = 1, Tue = 2, ... Sun = 64.
  IntColumn get recurrenceDays => integer().withDefault(const Constant(0))();
  /// Day of month for monthly recurrence; 0 means unused.
  IntColumn get recurrenceMonthDay =>
      integer().withDefault(const Constant(0))();
  IntColumn get reminderOffsetMinutes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();
  TextColumn get labels => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Checklist items belonging to a task. Deleting a task cascades.
class Subtasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isCompleted =>
      boolean().withDefault(const Constant(false))();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Visual tags shown on task cards.
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  TextColumn get colorHex => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Lifetime gamification totals for one user.
class UserStats extends Table {
  TextColumn get userId => text()();
  IntColumn get totalXp => integer().withDefault(const Constant(0))();
  IntColumn get currentLevel => integer().withDefault(const Constant(1))();
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastCompletedDate => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {userId};
}

/// One row per calendar day, used for XP history and streak calculation.
class DailyStats extends Table {
  DateTimeColumn get date => dateTime()();
  IntColumn get tasksCompleted => integer().withDefault(const Constant(0))();
  IntColumn get xpEarned => integer().withDefault(const Constant(0))();
  BoolColumn get bonusAwarded =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {date};
}

/// A recurring habit tracked one day at a time.
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One row per habit per completed day. Deleting a habit cascades.
@DataClassName('HabitEntry')
class HabitEntries extends Table {
  TextColumn get id => text()();
  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get day => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => <Set<Column>>[<Column>{habitId, day}];
}

/// Completed or stopped Pomodoro sessions, optionally linked to a task.
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text()
      .nullable()
      .references(Tasks, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get durationSeconds => integer()();
  BoolColumn get completed =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
