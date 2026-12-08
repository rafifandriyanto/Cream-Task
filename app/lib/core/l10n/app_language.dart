import 'package:material_ui/material_ui.dart';

/// Locale-aware copy helpers.
///
/// The app defaults to Indonesian and falls back to English. Strings are kept
/// next to the widget that uses them as an English/Indonesian pair, so a
/// missing translation is visible in review instead of silently falling back
/// to a generated default.
abstract final class AppLanguage {
  const AppLanguage._();

  /// Language used by non-widget helpers such as date formatting.
  ///
  /// [CreamTaskApp] updates this before building `MaterialApp`; tests start in
  /// English so existing English finders keep working.
  static String code = 'en';

  static const String indonesian = 'id';
  static const String english = 'en';

  static bool get isIndonesian => code == indonesian;

  static String tr(String en, String id) => isIndonesian ? id : en;
}

extension AppLanguageContext on BuildContext {
  bool get isIndonesian => Localizations.localeOf(this).languageCode == 'id';

  /// Picks [id] when the active locale is Indonesian, otherwise [en].
  String tr(String en, String id) => isIndonesian ? id : en;
}
