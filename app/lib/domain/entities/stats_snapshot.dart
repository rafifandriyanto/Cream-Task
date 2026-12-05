/// Aggregated gamification values shown by the XP badge and Goals screen.
class StatsSnapshot {
  const StatsSnapshot({
    required this.totalXp,
    required this.level,
    required this.xpIntoLevel,
    required this.streak,
    this.lastCompletedDate,
  });

  final int totalXp;
  final int level;
  final int xpIntoLevel;
  final int streak;
  final DateTime? lastCompletedDate;
}
