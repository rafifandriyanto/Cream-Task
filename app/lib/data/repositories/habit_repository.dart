import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/date_formatter.dart';
import '../database/app_database.dart';

/// CRUD for habits and their per-day completion entries.
class HabitRepository {
  HabitRepository(
    this._db, {
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final DateTime Function() _clock;
  final Uuid _uuid;

  Stream<List<Habit>> watchHabits() {
    return (_db.select(_db.habits)..orderBy([
          (h) => OrderingTerm.asc(h.sortIndex),
          (h) => OrderingTerm.asc(h.createdAt),
        ]))
        .watch();
  }

  Stream<List<HabitEntry>> watchEntries() {
    return (_db.select(
      _db.habitEntries,
    )..orderBy([(e) => OrderingTerm.asc(e.day)])).watch();
  }

  Future<List<Habit>> allHabits() => _db.select(_db.habits).get();

  Future<Habit> createHabit(String name) async {
    final String id = _uuid.v4();
    final int sortIndex = (await allHabits()).length;
    await _db.into(_db.habits).insert(
      HabitsCompanion.insert(
        id: id,
        name: name.trim(),
        sortIndex: Value(sortIndex),
        createdAt: _clock(),
      ),
    );
    return Habit(
      id: id,
      name: name.trim(),
      sortIndex: sortIndex,
      createdAt: _clock(),
    );
  }

  Future<void> deleteHabit(String id) {
    return (_db.delete(_db.habits)..where((h) => h.id.equals(id))).go();
  }

  /// Marks [habitId] done or not done for [day]; the day is normalised to local
  /// midnight so the unique (habit, day) index keeps a single row.
  Future<void> setDone({
    required String habitId,
    required DateTime day,
    required bool done,
  }) async {
    final DateTime normalized = startOfDay(day);
    final HabitEntry? existing =
                    await (_db.select(_db.habitEntries)..where(
                  (e) => e.habitId.equals(habitId) & e.day.equals(normalized),
                ))
                .getSingleOrNull();

    if (done && existing == null) {
      await _db.into(_db.habitEntries).insert(
        HabitEntriesCompanion.insert(
          id: _uuid.v4(),
          habitId: habitId,
          day: normalized,
        ),
      );
      return;
    }
    if (!done && existing != null) {
      await (_db.delete(_db.habitEntries)..where(
            (e) => e.id.equals(existing.id),
          ))
          .go();
    }
  }
}
