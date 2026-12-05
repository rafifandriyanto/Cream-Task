/// Task priority stored in Drift as an integer.
///
/// The database contract in `SCHEMA.md` is 0 = low, 1 = medium, 2 = high.
enum TaskPriority {
  low(0),
  medium(1),
  high(2);

  const TaskPriority(this.value);

  final int value;

  static TaskPriority fromValue(int value) {
    return switch (value) {
      0 => TaskPriority.low,
      2 => TaskPriority.high,
      _ => TaskPriority.medium,
    };
  }
}
