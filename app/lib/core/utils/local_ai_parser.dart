import '../../domain/entities/parsed_task.dart';
import '../../domain/entities/recurrence_rule.dart';
import '../../domain/entities/task_priority.dart';
import 'date_formatter.dart';

/// Dependency-free natural-language parser used when Gemini is unavailable.
///
/// It understands Indonesian and English date, time, priority, category,
/// recurrence and reminder phrases. It never touches the network.
class LocalAiParser {
  const LocalAiParser();

  ParsedTask parse(String input, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    String working = input.trim();
    if (working.isEmpty) {
      return const ParsedTask(title: 'New task');
    }

    final List<String> labels = _extractLabels(working);
    final String? category = _extractCategory(working);
    if (labels.isNotEmpty || category != null) {
      working = working
          .replaceAll(RegExp(r'#[A-Za-z0-9_]+'), ' ')
          .replaceAll(RegExp(r'@[A-Za-z0-9_]+'), ' ');
    }

    final TaskPriority priority = _extractPriority(working);
    working = working
        .replaceAll(
          RegExp(
            r'(!high|!tinggi|!low|!rendah|!medium|!sedang|\burgent\b|\bpenting\b|\bsegera\b|\bsantai\b)',
            caseSensitive: false,
          ),
          ' ',
        );

    RecurrenceRule recurrence = RecurrenceRule.none;
    final RegExp weekly = RegExp(
      r'\b(setiap minggu|tiap minggu|mingguan|every week)\b',
      caseSensitive: false,
    );
    final RegExp daily = RegExp(
      r'\b(setiap hari|tiap hari|harian|every day|everyday)\b',
      caseSensitive: false,
    );
    if (weekly.hasMatch(working)) {
      recurrence = RecurrenceRule.weekly;
      working = working.replaceAll(weekly, ' ');
    } else if (daily.hasMatch(working)) {
      recurrence = RecurrenceRule.daily;
      working = working.replaceAll(daily, ' ');
    }

    final int? reminder = _extractReminder(working);
    working = working
        .replaceAll(
          RegExp(
            r'\b(?:ingatkan\s+)?(\d{1,3})\s*(?:menit|min|mins|minutes?)\s*(?:sebelum|before)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(tepat waktu|at time of task|on time)\b',
            caseSensitive: false,
          ),
          ' ',
        );

    DateTime? date;
    final RegExp everyWeekday = RegExp(
      r'\b(?:every|setiap)\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday|senin|selasa|rabu|kamis|jumat|sabtu|minggu)\b',
      caseSensitive: false,
    );
    final RegExpMatch? everyWeekdayMatch = everyWeekday.firstMatch(working);
    if (everyWeekdayMatch != null) {
      recurrence = RecurrenceRule.weekly;
      date = _nextWeekday(reference, everyWeekdayMatch.group(1)!);
      working = working.replaceAll(everyWeekday, ' ');
    }

    if (date == null) {
      final RegExp lusa = RegExp(
        r'\b(besok lusa|day after tomorrow|lusa)\b',
        caseSensitive: false,
      );
      final RegExp tomorrow = RegExp(
        r'\b(besok|tomorrow)\b',
        caseSensitive: false,
      );
      final RegExp today = RegExp(
        r'\b(hari ini|today)\b',
        caseSensitive: false,
      );

      if (lusa.hasMatch(working)) {
        date = addDays(startOfDay(reference), 2);
        working = working.replaceAll(lusa, ' ');
      } else if (tomorrow.hasMatch(working)) {
        date = addDays(startOfDay(reference), 1);
        working = working.replaceAll(tomorrow, ' ');
      } else if (today.hasMatch(working)) {
        date = startOfDay(reference);
        working = working.replaceAll(today, ' ');
      }
    }

    if (date == null) {
      final RegExp weekday = RegExp(
        r'\b(?:(?:next|depan)\s+)?(monday|tuesday|wednesday|thursday|friday|saturday|sunday|senin|selasa|rabu|kamis|jumat|sabtu|minggu)\b(?:\s+(?:depan|next))?',
        caseSensitive: false,
      );
      final RegExpMatch? weekdayMatch = weekday.firstMatch(working);
      if (weekdayMatch != null) {
        date = _nextWeekday(reference, weekdayMatch.group(1)!);
        working = working.replaceAll(weekday, ' ');
      }
    }

    if (date == null) {
      final RegExp iso = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
      final RegExpMatch? isoMatch = iso.firstMatch(working);
      if (isoMatch != null) {
        final int year = int.parse(isoMatch.group(1)!);
        final int month = int.parse(isoMatch.group(2)!).clamp(1, 12);
        final int maxDay = DateTime(year, month + 1, 0).day;
        final int day = int.parse(isoMatch.group(3)!).clamp(1, maxDay);
        date = DateTime(year, month, day);
        working = working.replaceAll(iso, ' ');
      }
    }

    if (date == null) {
      final RegExp numeric = RegExp(
        r'\b(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?\b',
      );
      final RegExpMatch? numericMatch = numeric.firstMatch(working);
      if (numericMatch != null) {
        date = _dateFromNumericMatch(numericMatch, reference);
        working = working.replaceAll(numeric, ' ');
      }
    }

    if (date == null) {
      final RegExp monthName = RegExp(
        r'\b(\d{1,2})\s+(januari|january|februari|february|maret|march|april|mei|may|juni|june|juli|july|agustus|august|september|oktober|october|november|desember|december)\b(?:\s+(\d{4}))?',
        caseSensitive: false,
      );
      final RegExpMatch? monthMatch = monthName.firstMatch(working);
      if (monthMatch != null) {
        date = _dateFromMonthMatch(monthMatch, reference);
        working = working.replaceAll(monthName, ' ');
      }
    }

    if (date == null) {
      final RegExp tanggal = RegExp(
        r'\b(?:tanggal|tgl|on the)\s+(\d{1,2})(?:st|nd|rd|th)?\b',
        caseSensitive: false,
      );
      final RegExpMatch? tanggalMatch = tanggal.firstMatch(working);
      if (tanggalMatch != null) {
        final int rawDay = int.parse(tanggalMatch.group(1)!);
        DateTime candidate = _clampedDate(reference.year, reference.month, rawDay);
        if (candidate.isBefore(startOfDay(reference))) {
          candidate = _clampedDate(reference.year, reference.month + 1, rawDay);
        }
        date = candidate;
        working = working.replaceAll(tanggal, ' ');
      }
    }

    final _TimeOfDay? time = _extractTime(working);
    working = working
        .replaceAll(
          RegExp(
            r'\bjam\s*(\d{1,2})(?:[:.](\d{2}))?\s*(pagi|siang|sore|malam)?\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\b(\d{1,2}):(\d{2})\b'), ' ')
        .replaceAll(
          RegExp(
            r'\b(noon|midnight|tengah malam|tengah hari)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(r'\b(tonight|malam ini)\b', caseSensitive: false),
          ' ',
        );

    DateTime? dueDate;
    if (date != null) {
      dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 9,
        time?.minute ?? 0,
      );
    } else if (time != null) {
      dueDate = DateTime(
        reference.year,
        reference.month,
        reference.day,
        time.hour,
        time.minute,
      );
    }

    return ParsedTask(
      title: _cleanTitle(working),
      dueDate: dueDate,
      priority: priority,
      categoryName: category,
      recurrence: recurrence,
      reminderOffsetMinutes: reminder,
      labels: labels,
    );
  }

  List<String> _extractLabels(String value) {
    final Set<String> result = <String>{};
    for (final RegExpMatch match in RegExp(
      r'#[A-Za-z0-9_]+',
    ).allMatches(value)) {
      result.add(_capitalize(match.group(0)!.substring(1)));
    }
    for (final RegExpMatch match in RegExp(
      r'@[A-Za-z0-9_]+',
    ).allMatches(value)) {
      result.add(_capitalize(match.group(0)!.substring(1)));
    }
    return result.toList(growable: false);
  }

  String? _extractCategory(String value) {
    final RegExpMatch? match = RegExp(
      r'#([A-Za-z0-9_]+)',
    ).firstMatch(value);
    final String? name = match?.group(1);
    return name == null ? null : _capitalize(name);
  }

  TaskPriority _extractPriority(String value) {
    if (RegExp(
      r'(!high|!tinggi|\burgent\b|\bpenting\b|\bsegera\b)',
      caseSensitive: false,
    ).hasMatch(value)) {
      return TaskPriority.high;
    }
    if (RegExp(
      r'(!low|!rendah|\bsantai\b)',
      caseSensitive: false,
    ).hasMatch(value)) {
      return TaskPriority.low;
    }
    return TaskPriority.medium;
  }

  int? _extractReminder(String value) {
    final RegExpMatch? before = RegExp(
      r'\b(?:ingatkan\s+)?(\d{1,3})\s*(?:menit|min|mins|minutes?)\s*(?:sebelum|before)\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (before != null) {
      return int.parse(before.group(1)!);
    }
    if (RegExp(
      r'\b(tepat waktu|at time of task|on time)\b',
      caseSensitive: false,
    ).hasMatch(value)) {
      return 0;
    }
    return null;
  }

  _TimeOfDay? _extractTime(String value) {
    final RegExpMatch? jam = RegExp(
      r'\bjam\s*(\d{1,2})(?:[:.](\d{2}))?\s*(pagi|siang|sore|malam)?\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (jam != null) {
      final int hour = int.parse(jam.group(1)!);
      final int minute = jam.group(2) == null ? 0 : int.parse(jam.group(2)!);
      return _TimeOfDay(
        hour: _to24Hour(hour, jam.group(3)),
        minute: minute,
      );
    }

    final RegExpMatch? ampm = RegExp(
      r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (ampm != null) {
      final int hour = int.parse(ampm.group(1)!);
      final int minute = ampm.group(2) == null ? 0 : int.parse(ampm.group(2)!);
      return _TimeOfDay(
        hour: _to24Hour(hour, ampm.group(3)),
        minute: minute,
      );
    }

    final RegExpMatch? clock = RegExp(
      r'\b(\d{1,2}):(\d{2})\b',
    ).firstMatch(value);
    if (clock != null) {
      return _TimeOfDay(
        hour: int.parse(clock.group(1)!),
        minute: int.parse(clock.group(2)!),
      );
    }

    final String lower = value.toLowerCase();
    if (RegExp(r'\b(noon|tengah hari)\b').hasMatch(lower)) {
      return const _TimeOfDay(hour: 12, minute: 0);
    }
    if (RegExp(r'\b(midnight|tengah malam)\b').hasMatch(lower)) {
      return const _TimeOfDay(hour: 0, minute: 0);
    }
    if (RegExp(r'\b(tonight|malam ini)\b').hasMatch(lower)) {
      return const _TimeOfDay(hour: 20, minute: 0);
    }
    return null;
  }

  DateTime _clampedDate(int year, int month, int day) {
    final DateTime monthStart = DateTime(year, month);
    final int maxDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    return DateTime(monthStart.year, monthStart.month, day.clamp(1, maxDay));
  }

  DateTime _dateFromNumericMatch(RegExpMatch match, DateTime reference) {
    final int day = int.parse(match.group(1)!);
    final int month = int.parse(match.group(2)!).clamp(1, 12);
    int year = match.group(3) == null
        ? reference.year
        : int.parse(match.group(3)!);
    if (year < 100) {
      year += 2000;
    }
    DateTime candidate = _clampedDate(year, month, day);
    if (match.group(3) == null &&
        candidate.isBefore(startOfDay(reference))) {
      candidate = _clampedDate(year + 1, month, day);
    }
    return candidate;
  }

  DateTime _dateFromMonthMatch(RegExpMatch match, DateTime reference) {
    final int day = int.parse(match.group(1)!);
    final int month = _monthNumber(match.group(2)!);
    int year = match.group(3) == null
        ? reference.year
        : int.parse(match.group(3)!);
    DateTime candidate = _clampedDate(year, month, day);
    if (match.group(3) == null &&
        candidate.isBefore(startOfDay(reference))) {
      year++;
      candidate = _clampedDate(year, month, day);
    }
    return candidate;
  }

  DateTime _nextWeekday(DateTime reference, String name) {
    final int target = _weekdayNumber(name);
    int delta = (target - reference.weekday) % 7;
    if (delta == 0) {
      delta = 7;
    }
    return addDays(startOfDay(reference), delta);
  }

  int _weekdayNumber(String name) {
    return switch (name.toLowerCase()) {
      'monday' || 'senin' => DateTime.monday,
      'tuesday' || 'selasa' => DateTime.tuesday,
      'wednesday' || 'rabu' => DateTime.wednesday,
      'thursday' || 'kamis' => DateTime.thursday,
      'friday' || 'jumat' || "jum'at" => DateTime.friday,
      'saturday' || 'sabtu' => DateTime.saturday,
      _ => DateTime.sunday,
    };
  }

  int _monthNumber(String name) {
    return switch (name.toLowerCase()) {
      'januari' || 'january' => 1,
      'februari' || 'february' => 2,
      'maret' || 'march' => 3,
      'april' => 4,
      'mei' || 'may' => 5,
      'juni' || 'june' => 6,
      'juli' || 'july' => 7,
      'agustus' || 'august' => 8,
      'september' => 9,
      'oktober' || 'october' => 10,
      'november' => 11,
      _ => 12,
    };
  }

  int _to24Hour(int hour, String? period) {
    return switch (period?.toLowerCase()) {
      'pagi' => hour == 12 ? 0 : hour,
      'siang' || 'sore' => hour < 12 ? hour + 12 : hour,
      'malam' => hour == 12 ? 0 : (hour < 12 ? hour + 12 : hour),
      'am' => hour == 12 ? 0 : hour,
      'pm' => hour == 12 ? 12 : hour + 12,
      _ => hour,
    };
  }

  String _cleanTitle(String value) {
    String title = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    title = title
        .replaceAll(RegExp(r'^[\s,;:.!-]+'), '')
        .replaceAll(RegExp(r'[\s,;:.!-]+$'), '')
        .trim();

    final RegExp leading = RegExp(
      r'^(?:at|on|pada|di|jam|tanggal|the)\s+',
      caseSensitive: false,
    );
    while (leading.hasMatch(title)) {
      title = title.replaceFirst(leading, '');
    }
    final RegExp trailing = RegExp(
      r'\s+(?:at|on|pada|di)$',
      caseSensitive: false,
    );
    while (trailing.hasMatch(title)) {
      title = title.replaceFirst(trailing, '');
    }

    title = title.trim();
    if (title.isEmpty ||
        RegExp(
          r'^(at|on|pada|di)$',
          caseSensitive: false,
        ).hasMatch(title)) {
      return 'New task';
    }
    return _capitalize(title);
  }

  String _capitalize(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}

class _TimeOfDay {
  const _TimeOfDay({required this.hour, required this.minute});

  final int hour;
  final int minute;
}
