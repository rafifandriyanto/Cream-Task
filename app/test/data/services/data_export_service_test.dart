import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/stats_repository.dart';
import 'package:app/data/repositories/task_repository.dart';
import 'package:app/data/services/data_export_service.dart';

void main() {
  late AppDatabase db;
  late TaskRepository repo;
  late Directory tempDir;
  final DateTime now = DateTime(2026, 12, 4, 14, 30);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = TaskRepository(
      db,
      StatsRepository(db, clock: () => now),
      clock: () => now,
    );
    tempDir = await Directory.systemTemp.createTemp('creamtask_export_test_');
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('buildJsonSnapshot and exportAndShare export tasks, subtasks and stats', () async {
    final Task task = await repo.createTask(
      title: 'Polish review screen',
      dueDate: now,
      categoryId: 'design',
    );
    await repo.addSubtask(taskId: task.id, title: 'Verify dark mode');
    await repo.setTaskCompleted(task.id, completed: true);

    ShareParams? capturedParams;
    final DataExportService exporter = DataExportService(
      tempDirProvider: () async => tempDir,
      clock: () => now,
      shareFn: (ShareParams params) async {
        capturedParams = params;
        return const ShareResult('shared', ShareResultStatus.success);
      },
    );

    final ShareResult result = await exporter.exportAndShare(db);
    expect(result.status, ShareResultStatus.success);
    expect(capturedParams?.files, hasLength(1));

    final String filePath = capturedParams!.files!.first.path;
    final String rawJson = await File(filePath).readAsString();
    final Map<String, dynamic> decoded =
        jsonDecode(rawJson) as Map<String, dynamic>;

    expect(decoded['app'], 'CreamTask');
    expect((decoded['categories'] as List<dynamic>).length, 5);
    final List<dynamic> tasks = decoded['tasks'] as List<dynamic>;
    expect(tasks, hasLength(1));
    final Map<String, dynamic> firstTask = tasks.first as Map<String, dynamic>;
    expect(firstTask['title'], 'Polish review screen');
    expect((firstTask['subtasks'] as List<dynamic>), hasLength(1));
    expect((decoded['stats'] as Map<String, dynamic>)['totalXp'], 0);
    expect(
      (decoded['dailyStats'] as List<dynamic>).first['tasksCompleted'],
      1,
    );
  });
}
