import 'dart:convert';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/utils/local_ai_parser.dart';
import '../../domain/entities/parsed_task.dart';
import '../../domain/entities/recurrence_rule.dart';
import '../../domain/entities/task_priority.dart';

/// Result produced by [GeminiTaskParser], indicating whether Gemini answered.
class AiParseResult {
  const AiParseResult({required this.task, required this.usedGemini});

  final ParsedTask task;
  final bool usedGemini;
}

typedef GeminiJsonGenerator =
    Future<String?> Function(
      String prompt,
      DateTime now,
      List<String> categoryNames,
    );

/// Parses natural-language tasks via Gemini (user API key or Firebase AI),
/// falling back automatically to [LocalAiParser] when offline or unconfigured.
class GeminiTaskParser {
  GeminiTaskParser({
    this.fallback = const LocalAiParser(),
    String Function()? apiKeyReader,
    bool Function()? isFirebaseReady,
    this._generateJson,
    this.timeout = const Duration(seconds: 8),
  }) : _apiKeyReader = apiKeyReader ?? _emptyApiKey,
       _isFirebaseReady = isFirebaseReady ?? _defaultFirebaseReady;

  // Gemini Developer API retired `gemini-2.5-flash` for new API keys
  // (HTTP 404). `gemini-3.5-flash-lite` is the current fast/cheap model and
  // supports the structured JSON output this parser relies on.
  static const String modelName = 'gemini-3.5-flash-lite';

  final LocalAiParser fallback;
  final String Function() _apiKeyReader;
  final bool Function() _isFirebaseReady;
  final GeminiJsonGenerator? _generateJson;
  final Duration timeout;

  static String _emptyApiKey() => '';

  static bool _defaultFirebaseReady() => Firebase.apps.isNotEmpty;

  bool get isCloudConfigured =>
      _apiKeyReader().trim().isNotEmpty || _isFirebaseReady();

  Future<AiParseResult> parseTask(
    String input, {
    DateTime? now,
    List<String> categoryNames = const <String>[],
  }) async {
    final DateTime reference = now ?? DateTime.now();
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      return _offline(input, reference);
    }

    final String apiKey = _apiKeyReader().trim();
    final bool hasFirebase = _isFirebaseReady();
    if (_generateJson == null && apiKey.isEmpty && !hasFirebase) {
      return _offline(input, reference);
    }

    try {
      final Future<String?> request;
      if (_generateJson != null) {
        request = _generateJson(trimmed, reference, categoryNames);
      } else if (apiKey.isNotEmpty) {
        request = _generateViaApiKey(apiKey, trimmed, reference, categoryNames);
      } else {
        request = _generateViaFirebase(trimmed, reference, categoryNames);
      }

      final String? raw = await request.timeout(timeout);
      if (raw == null || raw.trim().isEmpty) {
        return _offline(input, reference);
      }
      final ParsedTask? parsed = _decodeJson(raw, reference);
      if (parsed == null) {
        return _offline(input, reference);
      }
      final ParsedTask fallbackTask = fallback.parse(trimmed, now: reference);
      final ParsedTask merged = parsed.copyWith(
        labels: parsed.labels.isNotEmpty ? parsed.labels : fallbackTask.labels,
      );
      return AiParseResult(
        task: merged.copyWith(usedOfflineFallback: false),
        usedGemini: true,
      );
    } on Object {
      return _offline(input, reference);
    }
  }

  AiParseResult _offline(String input, DateTime reference) {
    return AiParseResult(
      task: fallback
          .parse(input, now: reference)
          .copyWith(usedOfflineFallback: true),
      usedGemini: false,
    );
  }

  static String _buildPrompt(
    String input,
    DateTime now,
    List<String> categoryNames,
  ) {
    final String categoriesList = categoryNames.isEmpty
        ? 'Design, Meeting, Errands, Personal, Development'
        : categoryNames.join(', ');
    final String todayIso =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    return 'Extract a single to-do task from the user input (Indonesian or English).\n'
        'Today is $todayIso (weekday ${now.weekday}, local time '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}).\n'
        'Available categories: $categoriesList.\n'
        'Return JSON matching the schema. Use null for unknown dueDate, dueTime, '
        'category, or reminderMinutes.\n'
        'Do not include #tags or @mentions in the title; treat them as labels.\n'
        'Input: $input';
  }

  /// Calls the Gemini Developer API directly with a user-supplied API key
  /// using Dart's stdlib [HttpClient] (works without `google-services.json`).
  static Future<String?> _generateViaApiKey(
    String apiKey,
    String input,
    DateTime now,
    List<String> categoryNames,
  ) async {
    final Uri uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$modelName:generateContent',
      <String, String>{'key': apiKey},
    );

    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode(<String, Object?>{
          'contents': <Map<String, Object?>>[
            <String, Object?>{
              'parts': <Map<String, String>>[
                <String, String>{
                  'text': _buildPrompt(input, now, categoryNames),
                },
              ],
            },
          ],
          'generationConfig': <String, Object?>{
            'responseMimeType': 'application/json',
            'responseSchema': _jsonSchemaMap,
            'temperature': 0.1,
          },
        }),
      );
      final HttpClientResponse res = await req.close();
      final String body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return null;
      }
      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final List<dynamic>? candidates =
          decoded['candidates'] as List<dynamic>?;
      final Map<String, dynamic>? first =
          candidates?.firstOrNull as Map<String, dynamic>?;
      final Map<String, dynamic>? content =
          first?['content'] as Map<String, dynamic>?;
      final List<dynamic>? parts = content?['parts'] as List<dynamic>?;
      final Map<String, dynamic>? firstPart =
          parts?.firstOrNull as Map<String, dynamic>?;
      return firstPart?['text'] as String?;
    } finally {
      client.close(force: true);
    }
  }

  static Future<String?> _generateViaFirebase(
    String input,
    DateTime now,
    List<String> categoryNames,
  ) async {
    final GenerativeModel model = FirebaseAI.googleAI().generativeModel(
      model: modelName,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _responseSchema,
        temperature: 0.1,
      ),
    );
    final GenerateContentResponse response = await model.generateContent(
      <Content>[Content.text(_buildPrompt(input, now, categoryNames))],
    );
    return response.text;
  }

  static const Map<String, Object?> _jsonSchemaMap = <String, Object?>{
    'type': 'OBJECT',
    'properties': <String, Object?>{
      'title': <String, Object?>{'type': 'STRING'},
      'dueDate': <String, Object?>{'type': 'STRING', 'nullable': true},
      'dueTime': <String, Object?>{'type': 'STRING', 'nullable': true},
      'priority': <String, Object?>{
        'type': 'STRING',
        'enum': <String>['low', 'medium', 'high'],
      },
      'category': <String, Object?>{'type': 'STRING', 'nullable': true},
      'recurrence': <String, Object?>{
        'type': 'STRING',
        'enum': <String>['none', 'daily', 'weekly'],
      },
      'reminderMinutes': <String, Object?>{
        'type': 'INTEGER',
        'nullable': true,
      },
    },
    'required': <String>['title', 'priority', 'recurrence'],
  };

  static final Schema _responseSchema = Schema.object(
    properties: <String, Schema>{
      'title': Schema.string(description: 'Short clean task title'),
      'dueDate': Schema.string(
        nullable: true,
        description: 'YYYY-MM-DD local date, or null if not specified',
      ),
      'dueTime': Schema.string(
        nullable: true,
        description: 'HH:mm 24-hour local time, or null if not specified',
      ),
      'priority': Schema.enumString(
        enumValues: <String>['low', 'medium', 'high'],
      ),
      'category': Schema.string(
        nullable: true,
        description: 'Matching category name or null',
      ),
      'recurrence': Schema.enumString(
        enumValues: <String>['none', 'daily', 'weekly'],
      ),
      'reminderMinutes': Schema.integer(
        nullable: true,
        description: 'Minutes before due time (e.g. 0, 5, 10, 15, 30, 60)',
      ),
    },
    optionalProperties: <String>[
      'dueDate',
      'dueTime',
      'category',
      'reminderMinutes',
    ],
  );

  static ParsedTask? _decodeJson(String raw, DateTime reference) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final String title = (decoded['title'] as String? ?? '').trim();
    if (title.isEmpty) {
      return null;
    }

    final DateTime? datePart = _parseDate(decoded['dueDate'] as String?);
    final ({int hour, int minute})? timePart = _parseTime(
      decoded['dueTime'] as String?,
    );

    DateTime? dueDate;
    if (datePart != null) {
      dueDate = DateTime(
        datePart.year,
        datePart.month,
        datePart.day,
        timePart?.hour ?? 9,
        timePart?.minute ?? 0,
      );
    } else if (timePart != null) {
      dueDate = DateTime(
        reference.year,
        reference.month,
        reference.day,
        timePart.hour,
        timePart.minute,
      );
    }

    final TaskPriority priority = switch (
      (decoded['priority'] as String? ?? '').toLowerCase()
    ) {
      'high' => TaskPriority.high,
      'low' => TaskPriority.low,
      _ => TaskPriority.medium,
    };

    final RecurrenceRule recurrence = switch (
      (decoded['recurrence'] as String? ?? '').toLowerCase()
    ) {
      'daily' => RecurrenceRule.daily,
      'weekly' => RecurrenceRule.weekly,
      _ => RecurrenceRule.none,
    };

    final Object? rawReminder = decoded['reminderMinutes'];
    final int? reminder = rawReminder is int
        ? rawReminder
        : (rawReminder is num ? rawReminder.toInt() : null);

    final String? rawCategory = (decoded['category'] as String?)?.trim();
    final String? category = (rawCategory == null || rawCategory.isEmpty)
        ? null
        : rawCategory;

    return ParsedTask(
      title: title,
      dueDate: dueDate,
      priority: priority,
      categoryName: category,
      recurrence: recurrence,
      reminderOffsetMinutes: reminder,
    );
  }

  static DateTime? _parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Match? match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})$',
    ).firstMatch(raw.trim());
    if (match == null) {
      return null;
    }
    final int year = int.parse(match.group(1)!);
    final int month = int.parse(match.group(2)!);
    final int day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    return DateTime(year, month, day);
  }

  static ({int hour, int minute})? _parseTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    // Some models return "HH:mm:ss" even when the schema asks for "HH:mm".
    final Match? match = RegExp(
      r'^(\d{1,2}):(\d{2})(?::\d{2})?$',
    ).firstMatch(raw.trim());
    if (match == null) {
      return null;
    }
    final int hour = int.parse(match.group(1)!);
    final int minute = int.parse(match.group(2)!);
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }
    return (hour: hour, minute: minute);
  }
}
