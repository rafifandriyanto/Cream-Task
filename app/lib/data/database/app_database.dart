import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/stats_dao.dart';
import 'daos/task_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Tasks,
    Subtasks,
    Categories,
    UserStats,
    DailyStats,
    FocusSessions,
    Habits,
    HabitEntries,
  ],
  daos: [TaskDao, StatsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'creamtask'));

  /// In-memory database for tests.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator migrator) async {
        await migrator.createAll();
        await _seedCategories();
      },
      beforeOpen: (OpeningDetails details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (Migrator migrator, int from, int to) async {
        if (from < 2) {
          await migrator.createTable(focusSessions);
        }
        if (from < 3) {
          await migrator.addColumn(tasks, tasks.labels);
        }
        if (from < 4) {
          await migrator.createTable(habits);
          await migrator.createTable(habitEntries);
        }
        if (from < 5) {
          await migrator.addColumn(tasks, tasks.recurrenceDays);
          await migrator.addColumn(tasks, tasks.recurrenceMonthDay);
        }
      },
    );
  }

  Future<void> _seedCategories() async {
    await batch((Batch batch) {
      batch.insertAll(categories, <CategoriesCompanion>[
        CategoriesCompanion.insert(
          id: 'design',
          name: 'Design',
          colorHex: '#EFE8FF',
        ),
        CategoriesCompanion.insert(
          id: 'meeting',
          name: 'Meeting',
          colorHex: '#FFF0C2',
        ),
        CategoriesCompanion.insert(
          id: 'errands',
          name: 'Errands',
          colorHex: '#E3F5E4',
        ),
        CategoriesCompanion.insert(
          id: 'personal',
          name: 'Personal',
          colorHex: '#FDE8E6',
        ),
        CategoriesCompanion.insert(
          id: 'development',
          name: 'Development',
          colorHex: '#EDE8DE',
        ),
      ]);
    });
  }
}
