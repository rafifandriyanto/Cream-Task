import '../l10n/app_language.dart';

/// Date and time helpers shared across repositories and UI.
///
/// Dates that represent a calendar day are normalised to local midnight so
/// equality checks and primary keys behave predictably.
DateTime startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

DateTime addDays(DateTime value, int days) {
  return DateTime(value.year, value.month, value.day + days);
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

const List<String> _weekdaysShort = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _weekdaysShortId = <String>[
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

const List<String> _monthsShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthsShortId = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _monthsFull = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _monthsFullId = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String weekdayShort(int weekday) =>
    (AppLanguage.isIndonesian ? _weekdaysShortId : _weekdaysShort)[weekday - 1];

String monthShort(int month) =>
    (AppLanguage.isIndonesian ? _monthsShortId : _monthsShort)[month - 1];

String formatMonthYear(DateTime date) =>
    '${(AppLanguage.isIndonesian ? _monthsFullId : _monthsFull)[date.month - 1]} '
    '${date.year}';

String formatTimeHm(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

String formatShortDate(DateTime date, {DateTime? now}) {
  final DateTime today = startOfDay(now ?? DateTime.now());
  if (isSameDay(date, today)) {
    return AppLanguage.tr('Today', 'Hari ini');
  }
  if (isSameDay(date, addDays(today, 1))) {
    return AppLanguage.tr('Tomorrow', 'Besok');
  }
  return '${weekdayShort(date.weekday)}, ${date.day} ${monthShort(date.month)}';
}
