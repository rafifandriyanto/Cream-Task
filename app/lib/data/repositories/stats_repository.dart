import '../../core/utils/date_formatter.dart';
import '../../domain/entities/stats_snapshot.dart';
import '../database/app_database.dart';

/// XP, level and streak rules for CreamTask.
///
/// XP contract (design spec): 10 XP per completed task plus a 25 XP bonus the
/// first time every task due on a day is completed. Levels are 500 XP each.
class StatsRepository {
  StatsRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  static const int xpPerTask = 10;
  static const int dailyBonusXp = 25;
  static const int xpPerLevel = 500;
  static const String localUserId = 'local';

  static int levelForXp(int totalXp) => totalXp ~/ xpPerLevel + 1;

  static int xpIntoLevel(int totalXp) => totalXp % xpPerLevel;

  Future<StatsSnapshot> load({
    String userId = localUserId,
    DateTime? now,
  }) async {
    final UserStat? stat = await _db.statsDao.userStatFor(userId);
    final int totalXp = stat?.totalXp ?? 0;
    return StatsSnapshot(
      totalXp: totalXp,
      level: levelForXp(totalXp),
      xpIntoLevel: xpIntoLevel(totalXp),
      streak: await currentStreak(now: now ?? _clock()),
      lastCompletedDate: stat?.lastCompletedDate,
    );
  }

  /// Consecutive days with at least one completed task, ending today.
  Future<int> currentStreak({DateTime? now}) async {
    final DateTime today = startOfDay(now ?? _clock());
    final List<DailyStat> rows = await _db.statsDao.allDailyStatsDesc();
    final Set<DateTime> completedDays = <DateTime>{
      for (final DailyStat row in rows)
        if (row.tasksCompleted > 0) startOfDay(row.date),
    };

    int streak = 0;
    DateTime cursor = today;
    while (completedDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  Future<DailyStat?> dailyStatFor(DateTime day) {
    return _db.statsDao.dailyStatFor(day);
  }

  /// Records one completed task and updates daily + lifetime totals.
  Future<void> recordTaskCompletion({
    required DateTime completedAt,
    required bool dayCompleted,
    String userId = localUserId,
  }) async {
    final DateTime day = startOfDay(completedAt);
    await _db.transaction(() async {
      final DailyStat? existing = await _db.statsDao.dailyStatFor(day);
      final bool awardBonus =
          dayCompleted && !(existing?.bonusAwarded ?? false);
      final int gained = xpPerTask + (awardBonus ? dailyBonusXp : 0);

      await _db.statsDao.upsertDailyStat(
        DailyStat(
          date: day,
          tasksCompleted: (existing?.tasksCompleted ?? 0) + 1,
          xpEarned: (existing?.xpEarned ?? 0) + gained,
          bonusAwarded: (existing?.bonusAwarded ?? false) || awardBonus,
        ),
      );

      final UserStat? user = await _db.statsDao.userStatFor(userId);
      final int totalXp = (user?.totalXp ?? 0) + gained;
      await _db.statsDao.upsertUserStat(
        UserStat(
          userId: userId,
          totalXp: totalXp,
          currentLevel: levelForXp(totalXp),
          currentStreak: await currentStreak(now: day),
          lastCompletedDate: day,
        ),
      );
    });
  }
}
