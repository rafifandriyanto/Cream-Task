import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/utils/local_ai_parser.dart';
import 'package:app/domain/entities/parsed_task.dart';
import 'package:app/domain/entities/recurrence_rule.dart';
import 'package:app/domain/entities/task_priority.dart';

void main() {
  const LocalAiParser parser = LocalAiParser();
  final DateTime now = DateTime(2026, 12, 2, 10);

  ParsedTask parse(String input) => parser.parse(input, now: now);

  test('parses English relative date and time', () {
    final ParsedTask task = parse('Buy groceries tomorrow at 5 PM');

    expect(task.title, 'Buy groceries');
    expect(task.dueDate, DateTime(2026, 12, 3, 17));
    expect(task.priority, TaskPriority.medium);
  });

  test('parses Indonesian relative date, time and hashtag', () {
    final ParsedTask task = parse('Meeting besok jam 3 sore #Meeting');

    expect(task.title, 'Meeting');
    expect(task.dueDate, DateTime(2026, 12, 3, 15));
    expect(task.categoryName, 'Meeting');
  });

  test('parses today, evening time and category', () {
    final ParsedTask task = parse('Beli susu hari ini jam 8 malam #Personal');

    expect(task.title, 'Beli susu');
    expect(task.dueDate, DateTime(2026, 12, 2, 20));
    expect(task.categoryName, 'Personal');
  });

  test('parses daily recurrence', () {
    final ParsedTask task = parse('Olahraga setiap hari jam 6 pagi');

    expect(task.title, 'Olahraga');
    expect(task.dueDate, DateTime(2026, 12, 2, 6));
    expect(task.recurrence, RecurrenceRule.daily);
  });

  test('parses Indonesian day-of-month date', () {
    final ParsedTask task = parse('Bayar listrik tanggal 25 jam 10 pagi');

    expect(task.title, 'Bayar listrik');
    expect(task.dueDate, DateTime(2026, 12, 25, 10));
  });

  test('parses lusa, afternoon time and high priority', () {
    final ParsedTask task = parse('Deadline lusa jam 2 siang !high');

    expect(task.title, 'Deadline');
    expect(task.dueDate, DateTime(2026, 12, 4, 14));
    expect(task.priority, TaskPriority.high);
  });

  test('parses tonight without an explicit date', () {
    final ParsedTask task = parse('Call mom tonight');

    expect(task.title, 'Call mom');
    expect(task.dueDate, DateTime(2026, 12, 2, 20));
  });

  test('parses next weekday and 24-hour time', () {
    final ParsedTask task = parse('Doctor appointment next friday at 10:30');

    expect(task.title, 'Doctor appointment');
    expect(task.dueDate, DateTime(2026, 12, 4, 10, 30));
  });

  test('parses every weekday as weekly recurrence', () {
    final ParsedTask task = parse('Team sync every Monday at 9am');

    expect(task.title, 'Team sync');
    expect(task.dueDate, DateTime(2026, 12, 7, 9));
    expect(task.recurrence, RecurrenceRule.weekly);
  });

  test('keeps a plain title without inventing a date', () {
    final ParsedTask task = parse('Buy milk');

    expect(task.title, 'Buy milk');
    expect(task.dueDate, isNull);
    expect(task.priority, TaskPriority.medium);
    expect(task.recurrence, RecurrenceRule.none);
  });

  test('extracts a reminder offset', () {
    final ParsedTask task = parse(
      'Meeting besok jam 3 sore #Meeting ingatkan 10 menit sebelum',
    );

    expect(task.reminderOffsetMinutes, 10);
    expect(task.categoryName, 'Meeting');
    expect(task.dueDate, DateTime(2026, 12, 3, 15));
  });

  test('extracts at-time reminder', () {
    final ParsedTask task = parse(
      'Call mom tomorrow at 6 PM at time of task',
    );

    expect(task.reminderOffsetMinutes, 0);
  });

  test('parses every day recurrence in an English phrase', () {
    final ParsedTask task = parse('Weekly review every day at 7pm');

    expect(task.title, 'Weekly review');
    expect(task.dueDate, DateTime(2026, 12, 2, 19));
    expect(task.recurrence, RecurrenceRule.daily);
  });

  test('parses numeric day and month', () {
    final ParsedTask task = parse('Submit report 25/12 at 2pm');

    expect(task.title, 'Submit report');
    expect(task.dueDate, DateTime(2026, 12, 25, 14));
  });

  test('capitalises a lowercase title', () {
    expect(parse('buy milk').title, 'Buy milk');
  });

  test('parses ISO YYYY-MM-DD date and time', () {
    final ParsedTask task = parse('Submit tax form 2026-12-15 at 09:30');

    expect(task.title, 'Submit tax form');
    expect(task.dueDate, DateTime(2026, 12, 15, 9, 30));
  });

  test('turns #tags and @mentions into labels and strips them from the title', () {
    final ParsedTask task = parse('Review PR #kerja @rafif besok jam 9 pagi');

    expect(task.title, 'Review PR');
    expect(task.labels, <String>['Kerja', 'Rafif']);
  });

  test('deduplicates repeated labels and keeps the first tag as category', () {
    final ParsedTask task = parse('Meeting #Meeting #kerja #kerja besok jam 3 sore');

    expect(task.title, 'Meeting');
    expect(task.categoryName, 'Meeting');
    expect(task.labels, <String>['Meeting', 'Kerja']);
  });

  test('clamps day-of-month to the last day of shorter months', () {
    final ParsedTask task = parser.parse(
      'Bayar sewa tanggal 31 jam 9 pagi',
      now: DateTime(2026, 2, 10, 8),
    );

    expect(task.title, 'Bayar sewa');
    expect(task.dueDate, DateTime(2026, 2, 28, 9));
  });
}
