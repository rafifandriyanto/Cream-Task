import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';
import '../repositories/stats_repository.dart';

/// Serializes local CreamTask data to JSON and opens the OS share sheet.
class DataExportService {
  DataExportService({
    Future<Directory> Function()? tempDirProvider,
    Future<ShareResult> Function(ShareParams params)? shareFn,
    DateTime Function()? clock,
  }) : _tempDirProvider = tempDirProvider ?? getTemporaryDirectory,
       _shareFn = shareFn ?? SharePlus.instance.share,
       _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _tempDirProvider;
  final Future<ShareResult> Function(ShareParams params) _shareFn;
  final DateTime Function() _clock;

  /// Builds a pretty-printed JSON payload from every local table.
  Future<String> buildJsonSnapshot(AppDatabase db) async {
    final List<Task> tasks = await db.taskDao.allTasks();
    final List<Subtask> subtasks = await db.taskDao.allSubtasks();
    final List<Category> categories = await db.taskDao.allCategories();
    final UserStat? userStat = await db.statsDao.userStatFor(
      StatsRepository.localUserId,
    );
    final List<DailyStat> dailyStats = await db.statsDao.allDailyStatsDesc();

    final Map<String, List<Map<String, Object?>>> subtasksByTask =
        <String, List<Map<String, Object?>>>{};
    for (final Subtask sub in subtasks) {
      subtasksByTask.putIfAbsent(sub.taskId, () => <Map<String, Object?>>[]).add(
        <String, Object?>{
          'id': sub.id,
          'title': sub.title,
          'isCompleted': sub.isCompleted,
          'sortIndex': sub.sortIndex,
        },
      );
    }

    final Map<String, Object?> payload = <String, Object?>{
      'app': 'CreamTask',
      'schemaVersion': db.schemaVersion,
      'exportedAt': _clock().toIso8601String(),
      'stats': userStat == null
          ? null
          : <String, Object?>{
              'userId': userStat.userId,
              'totalXp': userStat.totalXp,
              'currentLevel': userStat.currentLevel,
              'currentStreak': userStat.currentStreak,
              'lastCompletedDate': userStat.lastCompletedDate?.toIso8601String(),
            },
      'categories': categories
          .map(
            (Category c) => <String, Object?>{
              'id': c.id,
              'name': c.name,
              'colorHex': c.colorHex,
            },
          )
          .toList(growable: false),
      'tasks': tasks
          .map(
            (Task t) => <String, Object?>{
              'id': t.id,
              'userId': t.userId,
              'title': t.title,
              'description': t.description,
              'dueDate': t.dueDate.toIso8601String(),
              'priority': t.priority,
              'categoryId': t.categoryId,
              'isCompleted': t.isCompleted,
              'xpAwarded': t.xpAwarded,
              'recurrenceRule': t.recurrenceRule,
              'reminderOffsetMinutes': t.reminderOffsetMinutes,
              'createdAt': t.createdAt.toIso8601String(),
              'completedAt': t.completedAt?.toIso8601String(),
              'sortIndex': t.sortIndex,
              'subtasks': subtasksByTask[t.id] ?? const <Map<String, Object?>>[],
            },
          )
          .toList(growable: false),
      'dailyStats': dailyStats
          .map(
            (DailyStat d) => <String, Object?>{
              'date': d.date.toIso8601String(),
              'tasksCompleted': d.tasksCompleted,
              'xpEarned': d.xpEarned,
              'bonusAwarded': d.bonusAwarded,
            },
          )
          .toList(growable: false),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Writes the JSON snapshot to a temporary file and invokes the share sheet.
  Future<ShareResult> exportAndShare(AppDatabase db) async {
    final String jsonText = await buildJsonSnapshot(db);
    final Directory tempDir = await _tempDirProvider();
    final DateTime now = _clock();
    final String stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final File file = File('${tempDir.path}/creamtask_export_$stamp.json');
    await file.writeAsString(jsonText);

    return _shareFn(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/json')],
        subject: 'CreamTask Backup ($stamp)',
        text: 'CreamTask tasks & stats backup (JSON).',
      ),
    );
  }
}
