import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/app_language.dart';
import '../database/app_database.dart';

/// Publishes a compact task snapshot for the Android home-screen widget.
///
/// The widget itself is native and cannot open the Drift database safely while
/// the Flutter engine is stopped. Instead the app writes a small JSON snapshot
/// to [SharedPreferences] and asks the widget to re-render. Missing platform
/// support is swallowed: the widget is optional and must never break task
/// writes or unit tests.
class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('creamtask/widget');

  /// Stored as `flutter.creamtask.widget_tasks` on Android.
  static const String prefsKey = 'creamtask.widget_tasks';

  /// Keeps the preference file small even for very large task lists.
  static const int maxTasks = 100;

  /// Only tasks in this window can appear on the widget. It also keeps old
  /// overdue tasks from crowding today out of [maxTasks].
  static const int snapshotWindowDays = 30;

  /// Stored as `flutter.creamtask.widget_focus` on Android.
  static const String focusPrefsKey = 'creamtask.widget_focus';

  /// Pending native action for the launcher "+" button.
  static const String addTaskAction = 'add_task';

  /// Snapshot ordered by due time so the native side can filter "today"
  /// without another sort.
  static String encodeSnapshot(List<Task> tasks, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime start = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    final DateTime end = start.add(const Duration(days: snapshotWindowDays));
    final List<Task> ordered =
        tasks
            .where(
              (Task task) =>
                  !task.dueDate.isBefore(start) && task.dueDate.isBefore(end),
            )
            .toList()
          ..sort((Task a, Task b) => a.dueDate.compareTo(b.dueDate));
    final List<Map<String, Object?>> payload = ordered
        .take(maxTasks)
        .map(
          (Task task) => <String, Object?>{
            'id': task.id,
            'title': task.title,
            'due': task.dueDate.millisecondsSinceEpoch,
            'done': task.isCompleted,
          },
        )
        .toList(growable: false);
    return jsonEncode(payload);
  }

  Future<void> sync(List<Task> tasks) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, encodeSnapshot(tasks));
      await _channel.invokeMethod<void>('update');
    } on Object {
      // Optional surface: no widget, no plugin, or a test binding.
    }
  }

  /// Minutes shown by the focus widget. [activeSeconds] is the elapsed part of
  /// a session that is still open, so the widget ticks during a Pomodoro
  /// instead of jumping only when the session is saved.
  static (int today, int week) focusMinutes(
    List<FocusSession> sessions, {
    DateTime? now,
    int activeSeconds = 0,
  }) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime today = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    final DateTime weekStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    int todaySeconds = activeSeconds;
    int weekSeconds = activeSeconds;
    for (final FocusSession session in sessions) {
      if (session.startedAt.isBefore(weekStart)) {
        continue;
      }
      weekSeconds += session.durationSeconds;
      if (!session.startedAt.isBefore(today)) {
        todaySeconds += session.durationSeconds;
      }
    }
    return (todaySeconds ~/ 60, weekSeconds ~/ 60);
  }

  /// Stable key used to avoid rewriting prefs on every timer tick.
  static String focusMinuteKey(
    List<FocusSession> sessions, {
    DateTime? now,
    int activeSeconds = 0,
  }) {
    final (int today, int week) = focusMinutes(
      sessions,
      now: now,
      activeSeconds: activeSeconds,
    );
    return '$today:$week';
  }

  /// Compact focus totals for the native focus-stats widget.
  static String encodeFocusStats(
    List<FocusSession> sessions, {
    DateTime? now,
    int activeSeconds = 0,
  }) {
    final DateTime reference = now ?? DateTime.now();
    final (int today, int week) = focusMinutes(
      sessions,
      now: reference,
      activeSeconds: activeSeconds,
    );
    return jsonEncode(<String, Object?>{
      'todayMinutes': today,
      'weekMinutes': week,
      'updatedAt': reference.millisecondsSinceEpoch,
    });
  }

  /// Nearest open task due within the snapshot window.
  static Task? nextDeadline(List<Task> tasks, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime start = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    final DateTime end = start.add(const Duration(days: snapshotWindowDays));
    Task? best;
    for (final Task task in tasks) {
      if (task.isCompleted) {
        continue;
      }
      if (task.dueDate.isBefore(start) || !task.dueDate.isBefore(end)) {
        continue;
      }
      if (best == null || task.dueDate.isBefore(best.dueDate)) {
        best = task;
      }
    }
    return best;
  }

  /// Compact countdown used by the native widget and its tests.
  static String countdownLabel(Duration remaining) {
    if (remaining <= Duration.zero) {
      return AppLanguage.tr('Due now', 'Jatuh tempo');
    }
    final int totalMinutes = remaining.inMinutes;
    if (totalMinutes < 60) {
      return AppLanguage.tr('${totalMinutes}m', '${totalMinutes}mnt');
    }
    if (totalMinutes < 24 * 60) {
      final int hours = totalMinutes ~/ 60;
      final int minutes = totalMinutes % 60;
      return AppLanguage.tr('${hours}h ${minutes}m', '${hours}j ${minutes}mnt');
    }
    final int days = totalMinutes ~/ (24 * 60);
    final int hours = (totalMinutes % (24 * 60)) ~/ 60;
    return AppLanguage.tr('${days}d ${hours}h', '${days}h ${hours}j');
  }

  Future<void> syncFocusStats(
    List<FocusSession> sessions, {
    int activeSeconds = 0,
  }) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        focusPrefsKey,
        encodeFocusStats(sessions, activeSeconds: activeSeconds),
      );
      await _channel.invokeMethod<void>('update');
    } on Object {
      // Optional surface: no widget, no plugin, or a test binding.
    }
  }

  /// Returns `add_task` once when the launcher "+" button launched the app.
  Future<String?> consumeLaunchAction() async {
    try {
      return await _channel.invokeMethod<String>('getPendingAction');
    } on Object {
      return null;
    }
  }

  /// Handles a "+" tap that happens while the app is already running. A cold
  /// start has no live channel yet, so [consumeLaunchAction] covers that case.
  void listenForAddTask(void Function()? onAddTask) {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'addTask') {
        onAddTask?.call();
      }
      return null;
    });
  }
}
