import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/utils/date_formatter.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/domain/entities/stats_snapshot.dart';

void main() {
  late AppDatabase db;
  late StatsRepository stats;
  final DateTime now = DateTime(2026, 12, 2, 12);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    stats = StatsRepository(db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  test('streak counts consecutive completed days ending today', () async {
    for (final int offset in <int>[0, 1, 2]) {
      await db.statsDao.upsertDailyStat(
        DailyStat(
          date: startOfDay(addDays(now, -offset)),
          tasksCompleted: 1,
          xpEarned: 0,
          bonusAwarded: false,
        ),
      );
    }

    expect(await stats.currentStreak(now: now), 3);
  });

  test('a gap resets the streak', () async {
    for (final int offset in <int>[0, 2]) {
      await db.statsDao.upsertDailyStat(
        DailyStat(
          date: startOfDay(addDays(now, -offset)),
          tasksCompleted: 1,
          xpEarned: 0,
          bonusAwarded: false,
        ),
      );
    }

    expect(await stats.currentStreak(now: now), 1);
  });

  test('recordTaskCompletion updates completion totals and streak', () async {
    await stats.recordTaskCompletion(completedAt: now);

    final StatsSnapshot snapshot = await stats.load(now: now);
    expect(snapshot.totalCompleted, 1);
    expect(snapshot.streak, 1);
  });

  test('completion counts accumulate across days', () async {
    await db.statsDao.upsertDailyStat(
      DailyStat(
        date: startOfDay(addDays(now, -1)),
        tasksCompleted: 2,
        xpEarned: 0,
        bonusAwarded: false,
      ),
    );
    await stats.recordTaskCompletion(completedAt: now);

    expect((await stats.load(now: now)).totalCompleted, 3);
  });
}
