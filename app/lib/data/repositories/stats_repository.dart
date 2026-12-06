import '../../core/utils/date_formatter.dart';
import '../../domain/entities/stats_snapshot.dart';
import '../database/app_database.dart';

/// Completion and streak rules for CreamTask.
///
/// The app no longer surfaces XP or levels. We keep writing the existing
/// database columns for backward compatibility, but the UI only reads
/// completion counts and streaks.
class StatsRepository {
  StatsRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  static const String localUserId = 'local';

  Future<StatsSnapshot> load({
    String userId = localUserId,
    DateTime? now,
  }) async {
    final UserStat? stat = await _db.statsDao.userStatFor(userId);
    final List<DailyStat> days = await _db.statsDao.allDailyStatsDesc();
    final int totalCompleted = days.fold<int>(
      0,
      (int sum, DailyStat day) => sum + day.tasksCompleted,
    );
    return StatsSnapshot(
      totalCompleted: totalCompleted,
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

  /// Records one completed task and updates the daily + lifetime counters.
  Future<void> recordTaskCompletion({
    required DateTime completedAt,
    String userId = localUserId,
  }) async {
    final DateTime day = startOfDay(completedAt);
    await _db.transaction(() async {
      final DailyStat? existing = await _db.statsDao.dailyStatFor(day);

      await _db.statsDao.upsertDailyStat(
        DailyStat(
          date: day,
          tasksCompleted: (existing?.tasksCompleted ?? 0) + 1,
          // Retained for older exports; no new XP is awarded.
          xpEarned: existing?.xpEarned ?? 0,
          bonusAwarded: existing?.bonusAwarded ?? false,
        ),
      );

      final UserStat? user = await _db.statsDao.userStatFor(userId);
      await _db.statsDao.upsertUserStat(
        UserStat(
          userId: userId,
          totalXp: user?.totalXp ?? 0,
          currentLevel: user?.currentLevel ?? 1,
          currentStreak: await currentStreak(now: day),
          lastCompletedDate: day,
        ),
      );
    });
  }
}
