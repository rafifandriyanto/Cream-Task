import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/services/ai_task_parser.dart';
import 'package:app/domain/entities/recurrence_rule.dart';
import 'package:app/domain/entities/task_priority.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 4, 10);

  test('falls back to LocalAiParser when Firebase is not configured', () async {
    final GeminiTaskParser parser = GeminiTaskParser(
      isFirebaseReady: () => false,
    );

    final AiParseResult result = await parser.parseTask(
      'Meeting besok jam 3 sore #Meeting',
      now: now,
    );

    expect(result.usedGemini, isFalse);
    expect(result.task.title, 'Meeting');
    expect(result.task.dueDate, DateTime(2026, 12, 5, 15));
    expect(result.task.categoryName, 'Meeting');
  });

  test('uses structured JSON from Gemini when configured', () async {
    final GeminiTaskParser parser = GeminiTaskParser(
      isFirebaseReady: () => true,
      generateJson: (String prompt, DateTime ref, List<String> cats) async {
        return '''
        {
          "title": "Submit quarterly design deck",
          "dueDate": "2026-12-06",
          "dueTime": "14:30",
          "priority": "high",
          "category": "Design",
          "recurrence": "weekly",
          "reminderMinutes": 15
        }
        ''';
      },
    );

    final AiParseResult result = await parser.parseTask(
      'Submit quarterly design deck Sunday 2:30pm urgent #Design weekly 15m before',
      now: now,
    );

    expect(result.usedGemini, isTrue);
    expect(result.task.title, 'Submit quarterly design deck');
    expect(result.task.dueDate, DateTime(2026, 12, 6, 14, 30));
    expect(result.task.priority, TaskPriority.high);
    expect(result.task.categoryName, 'Design');
    expect(result.task.recurrence, RecurrenceRule.weekly);
    expect(result.task.reminderOffsetMinutes, 15);
  });

  test('accepts a dueTime that includes seconds', () async {
    final GeminiTaskParser parser = GeminiTaskParser(
      isFirebaseReady: () => true,
      generateJson: (String prompt, DateTime ref, List<String> cats) async {
        return '''
        {
          "title": "Meeting tim marketing",
          "dueDate": "2026-12-07",
          "dueTime": "16:00:00",
          "priority": "high",
          "category": "Meeting",
          "recurrence": "none",
          "reminderMinutes": null
        }
        ''';
      },
    );

    final AiParseResult result = await parser.parseTask(
      'Meeting tim marketing lusa jam 4 sore prioritas tinggi',
      now: now,
    );

    expect(result.usedGemini, isTrue);
    expect(result.task.dueDate, DateTime(2026, 12, 7, 16, 0));
  });

  test('falls back to LocalAiParser when Gemini throws or returns invalid JSON', () async {
    final GeminiTaskParser throwing = GeminiTaskParser(
      isFirebaseReady: () => true,
      generateJson: (_, _, _) => throw StateError('network down'),
    );
    final GeminiTaskParser malformed = GeminiTaskParser(
      isFirebaseReady: () => true,
      generateJson: (_, _, _) async => 'not json',
    );
    final GeminiTaskParser timedOut = GeminiTaskParser(
      isFirebaseReady: () => true,
      timeout: const Duration(milliseconds: 10),
      generateJson: (_, _, _) => Completer<String?>().future,
    );

    for (final GeminiTaskParser parser in [throwing, malformed, timedOut]) {
      final AiParseResult result = await parser.parseTask(
        'Buy groceries tomorrow at 5 PM',
        now: now,
      );
      expect(result.usedGemini, isFalse);
      expect(result.task.usedOfflineFallback, isTrue);
      expect(result.task.title, 'Buy groceries');
      expect(result.task.dueDate, DateTime(2026, 12, 5, 17));
    }
  });

  test('reports isCloudConfigured when Gemini API key is supplied', () {
    final GeminiTaskParser offline = GeminiTaskParser(
      isFirebaseReady: () => false,
    );
    final GeminiTaskParser apiKeyReady = GeminiTaskParser(
      isFirebaseReady: () => false,
      apiKeyReader: () => 'AIza-demo-key',
    );

    expect(offline.isCloudConfigured, isFalse);
    expect(apiKeyReady.isCloudConfigured, isTrue);
  });
}
