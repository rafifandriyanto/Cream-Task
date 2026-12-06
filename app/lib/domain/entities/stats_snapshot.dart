/// Aggregated progress values shown by the weekly review screen.
class StatsSnapshot {
  const StatsSnapshot({
    required this.totalCompleted,
    required this.streak,
    this.lastCompletedDate,
  });

  final int totalCompleted;
  final int streak;
  final DateTime? lastCompletedDate;
}
