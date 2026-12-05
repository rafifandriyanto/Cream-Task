import 'package:drift/drift.dart';

import '../../../core/utils/date_formatter.dart';
import '../app_database.dart';
import '../tables.dart';

part 'stats_dao.g.dart';

@DriftAccessor(tables: [UserStats, DailyStats])
class StatsDao extends DatabaseAccessor<AppDatabase> with _$StatsDaoMixin {
  StatsDao(super.db);

  Future<UserStat?> userStatFor(String userId) {
    return (select(userStats)..where((t) => t.userId.equals(userId)))
        .getSingleOrNull();
  }

  Future<void> upsertUserStat(UserStat stat) {
    return into(userStats).insertOnConflictUpdate(stat);
  }

  Future<DailyStat?> dailyStatFor(DateTime date) {
    final DateTime day = startOfDay(date);
    return (select(dailyStats)..where((t) => t.date.equals(day)))
        .getSingleOrNull();
  }

  Future<void> upsertDailyStat(DailyStat stat) {
    return into(dailyStats).insertOnConflictUpdate(stat);
  }

  Future<List<DailyStat>> allDailyStatsDesc() {
    return (select(dailyStats)
          ..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)]))
        .get();
  }
}
