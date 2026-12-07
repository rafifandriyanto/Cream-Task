import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/habit_repository.dart';
import 'package:app/domain/entities/habit_streak.dart';

void main() {
  late AppDatabase db;
  late HabitRepository repository;
  final DateTime now = DateTime(2026, 12, 7, 9);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = HabitRepository(db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates, lists and deletes habits', () async {
    final Habit habit = await repository.createHabit('Read 10 pages');
    await repository.createHabit('Stretch');

    final List<Habit> habits = await repository.allHabits();
    expect(habits.map((Habit h) => h.name), <String>[
      'Read 10 pages',
      'Stretch',
    ]);
    expect(habits.first.sortIndex, 0);
    expect(habits.last.sortIndex, 1);

    await repository.deleteHabit(habit.id);
    expect(
      (await repository.allHabits()).map((Habit h) => h.name),
      <String>['Stretch'],
    );
  });

  test('checking a day stores one entry and unchecking removes it', () async {
    final Habit habit = await repository.createHabit('Read');

    await repository.setDone(
      habitId: habit.id,
      day: DateTime(2026, 12, 7, 22),
      done: true,
    );
    await repository.setDone(
      habitId: habit.id,
      day: DateTime(2026, 12, 7, 8),
      done: true,
    );

    List<HabitEntry> entries = await db.select(db.habitEntries).get();
    expect(entries, hasLength(1));
    expect(entries.single.day, DateTime(2026, 12, 7));

    await repository.setDone(
      habitId: habit.id,
      day: DateTime(2026, 12, 7),
      done: false,
    );
    entries = await db.select(db.habitEntries).get();
    expect(entries, isEmpty);
  });

  test('deleting a habit removes its entries', () async {
    final Habit habit = await repository.createHabit('Stretch');
    await repository.setDone(
      habitId: habit.id,
      day: DateTime(2026, 12, 6),
      done: true,
    );

    await repository.deleteHabit(habit.id);

    expect(await db.select(db.habitEntries).get(), isEmpty);
  });

  test('streak counts consecutive days and keeps today pending', () {
    final Set<DateTime> days = habitDays(<DateTime>[
      DateTime(2026, 12, 4, 20),
      DateTime(2026, 12, 5),
      DateTime(2026, 12, 6),
    ]);

    expect(habitStreak(days, today: DateTime(2026, 12, 7)), 3);

    days.add(DateTime(2026, 12, 7));
    expect(habitStreak(days, today: DateTime(2026, 12, 7)), 4);

    days.remove(DateTime(2026, 12, 6));
    expect(habitStreak(days, today: DateTime(2026, 12, 7)), 1);
  });
}
