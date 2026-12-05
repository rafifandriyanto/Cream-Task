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

  test('level and XP progress use 500 XP per level', () {
    expect(StatsRepository.levelForXp(0), 1);
    expect(StatsRepository.levelForXp(499), 1);
    expect(StatsRepository.levelForXp(500), 2);
    expect(StatsRepository.levelForXp(1250), 3);
    expect(StatsRepository.xpIntoLevel(1250), 250);
  });

  test('streak counts consecutive completed days ending today', () async {
    for (final int offset in <int>[0, 1, 2]) {
      await db.statsDao.upsertDailyStat(
        DailyStat(
          date: startOfDay(addDays(now, -offset)),
          tasksCompleted: 1,
          xpEarned: StatsRepository.xpPerTask,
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
          xpEarned: StatsRepository.xpPerTask,
          bonusAwarded: false,
        ),
      );
    }

    expect(await stats.currentStreak(now: now), 1);
  });

  test('recordTaskCompletion updates XP, level and streak', () async {
    await db.statsDao.upsertUserStat(
      UserStat(
        userId: StatsRepository.localUserId,
        totalXp: 495,
        currentLevel: 1,
        currentStreak: 0,
        lastCompletedDate: null,
      ),
    );

    await stats.recordTaskCompletion(
      completedAt: now,
      dayCompleted: false,
    );

    final StatsSnapshot snapshot = await stats.load(now: now);
    expect(snapshot.totalXp, 505);
    expect(snapshot.level, 2);
    expect(snapshot.xpIntoLevel, 5);
    expect(snapshot.streak, 1);
  });

  test('the daily bonus is only awarded once per day', () async {
    await stats.recordTaskCompletion(completedAt: now, dayCompleted: true);
    await stats.recordTaskCompletion(completedAt: now, dayCompleted: true);

    expect(
      (await db.statsDao.dailyStatFor(now))?.xpEarned,
      StatsRepository.xpPerTask * 2 + StatsRepository.dailyBonusXp,
    );
    expect(
      (await stats.load(now: now)).totalXp,
      StatsRepository.xpPerTask * 2 + StatsRepository.dailyBonusXp,
    );
  });
}
