import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted user preferences for theme, AI, profile, and reminders.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'id',
    this.notificationsEnabled = true,
    this.headsUpEnabled = true,
    this.notificationSound = defaultSound,
    this.vibrationEnabled = true,
    this.snoozeMinutes = defaultSnoozeMinutes,
    this.notificationDurationSeconds = 0,
    this.geminiApiKey = '',
    this.localDisplayName = '',
    this.localProfileImagePath = '',
    this.customNotificationSoundPath = '',
  });

  static const String defaultSound = 'Default Chime';
  static const String silentSound = 'Silent';
  static const String customSound = 'Custom Sound';
  static const int defaultSnoozeMinutes = 10;
  static const List<int> notificationDurationOptions = <int>[0, 5, 10, 30, 60, 120];

  static const List<String> soundOptions = <String>[
    defaultSound,
    silentSound,
  ];
  static const List<int> snoozeOptions = <int>[5, 10, 15, 30, 60];

  final ThemeMode themeMode;
  final String languageCode;
  final bool notificationsEnabled;
  final bool headsUpEnabled;
  final String notificationSound;
  final bool vibrationEnabled;
  final int snoozeMinutes;
  final int notificationDurationSeconds;
  final String geminiApiKey;
  final String localDisplayName;
  final String localProfileImagePath;
  final String customNotificationSoundPath;

  bool get soundEnabled => notificationSound != silentSound;

  bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? notificationsEnabled,
    bool? headsUpEnabled,
    String? notificationSound,
    bool? vibrationEnabled,
    int? snoozeMinutes,
    int? notificationDurationSeconds,
    String? geminiApiKey,
    String? localDisplayName,
    String? localProfileImagePath,
    String? customNotificationSoundPath,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      headsUpEnabled: headsUpEnabled ?? this.headsUpEnabled,
      notificationSound: notificationSound ?? this.notificationSound,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      notificationDurationSeconds:
          notificationDurationSeconds ?? this.notificationDurationSeconds,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      localDisplayName: localDisplayName ?? this.localDisplayName,
      localProfileImagePath:
          localProfileImagePath ?? this.localProfileImagePath,
      customNotificationSoundPath:
          customNotificationSoundPath ?? this.customNotificationSoundPath,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppSettings &&
            other.themeMode == themeMode &&
            other.languageCode == languageCode &&
            other.notificationsEnabled == notificationsEnabled &&
            other.headsUpEnabled == headsUpEnabled &&
            other.notificationSound == notificationSound &&
            other.vibrationEnabled == vibrationEnabled &&
            other.snoozeMinutes == snoozeMinutes &&
            other.notificationDurationSeconds == notificationDurationSeconds &&
            other.geminiApiKey == geminiApiKey &&
            other.localDisplayName == localDisplayName &&
            other.localProfileImagePath == localProfileImagePath &&
            other.customNotificationSoundPath == customNotificationSoundPath;
  }

  @override
  int get hashCode => Object.hash(
    themeMode,
    languageCode,
    notificationsEnabled,
    headsUpEnabled,
    notificationSound,
    vibrationEnabled,
    snoozeMinutes,
    notificationDurationSeconds,
    geminiApiKey,
    localDisplayName,
    localProfileImagePath,
    customNotificationSoundPath,
  );
}

/// Reads and writes [AppSettings] in `SharedPreferences`.
class AppSettingsStore {
  AppSettingsStore({Future<SharedPreferences> Function()? prefsLoader})
    : _prefsLoader = prefsLoader ?? SharedPreferences.getInstance;

  static const String _themeKey = 'creamtask.theme_mode';
  static const String _languageKey = 'creamtask.language_code';
  static const String _notificationsKey = 'creamtask.notifications_enabled';
  static const String _headsUpKey = 'creamtask.heads_up_enabled';
  static const String _soundKey = 'creamtask.notification_sound';
  static const String _vibrationKey = 'creamtask.vibration_enabled';
  static const String _snoozeKey = 'creamtask.snooze_minutes';
  static const String _notificationDurationKey =
      'creamtask.notification_duration_seconds';
  static const String _geminiApiKey = 'creamtask.gemini_api_key';
  static const String _localNameKey = 'creamtask.local_display_name';
  static const String _localProfileImageKey = 'creamtask.local_profile_image';
  static const String _customSoundPathKey = 'creamtask.custom_sound_path';

  final Future<SharedPreferences> Function() _prefsLoader;

  /// Best-effort read used during startup and background notification actions.
  static Future<AppSettings> readCurrent() async {
    try {
      return await AppSettingsStore().load();
    } on Object {
      return const AppSettings();
    }
  }

  Future<AppSettings> load() async {
    final SharedPreferences prefs = await _prefsLoader();
    final String? rawTheme = prefs.getString(_themeKey);
    final String? rawSound = prefs.getString(_soundKey);
    final int? rawSnooze = prefs.getInt(_snoozeKey);
    final int? rawDuration = prefs.getInt(_notificationDurationKey);
    final String customPath = prefs.getString(_customSoundPathKey) ?? '';

    return AppSettings(
      themeMode: _decodeTheme(rawTheme),
      languageCode: _decodeLanguage(prefs.getString(_languageKey)),
      notificationsEnabled: prefs.getBool(_notificationsKey) ?? true,
      headsUpEnabled: prefs.getBool(_headsUpKey) ?? true,
      notificationSound:
          rawSound == AppSettings.customSound && customPath.isNotEmpty
          ? AppSettings.customSound
          : (AppSettings.soundOptions.contains(rawSound)
                ? rawSound!
                : AppSettings.defaultSound),
      vibrationEnabled: prefs.getBool(_vibrationKey) ?? true,
      snoozeMinutes: AppSettings.snoozeOptions.contains(rawSnooze)
          ? rawSnooze!
          : AppSettings.defaultSnoozeMinutes,
      geminiApiKey: prefs.getString(_geminiApiKey) ?? '',
      localDisplayName: prefs.getString(_localNameKey) ?? '',
      localProfileImagePath: prefs.getString(_localProfileImageKey) ?? '',
      customNotificationSoundPath: customPath,
      notificationDurationSeconds:
          AppSettings.notificationDurationOptions.contains(rawDuration)
          ? rawDuration!
          : 0,
    );
  }

  Future<void> save(AppSettings settings) async {
    final SharedPreferences prefs = await _prefsLoader();
    await prefs.setString(_themeKey, settings.themeMode.name);
    await prefs.setString(_languageKey, settings.languageCode);
    await prefs.setBool(_notificationsKey, settings.notificationsEnabled);
    await prefs.setBool(_headsUpKey, settings.headsUpEnabled);
    await prefs.setString(_soundKey, settings.notificationSound);
    await prefs.setBool(_vibrationKey, settings.vibrationEnabled);
    await prefs.setInt(_snoozeKey, settings.snoozeMinutes);
    await prefs.setInt(
      _notificationDurationKey,
      settings.notificationDurationSeconds,
    );
    await prefs.setString(_geminiApiKey, settings.geminiApiKey);
    await prefs.setString(_localNameKey, settings.localDisplayName);
    await prefs.setString(_localProfileImageKey, settings.localProfileImagePath);
    await prefs.setString(_customSoundPathKey, settings.customNotificationSoundPath);
  }

  static ThemeMode _decodeTheme(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _decodeLanguage(String? raw) {
    return raw == 'en' ? 'en' : 'id';
  }
}
