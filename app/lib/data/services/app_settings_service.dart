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
    this.dailyEnergy = '',
    this.dailyEnergyDate = '',
    this.hasCompletedTour = false,
    this.seenWhatsNewVersion = '',
    this.dismissedHints = '',
    this.discoveredHotspots = '',
  });

  static const String currentWhatsNewVersion = '1.1.0';
  static const String defaultSound = 'Default Chime';
  static const String silentSound = 'Silent';
  static const String customSound = 'Custom Sound';
  static const int defaultSnoozeMinutes = 10;
  static const List<int> notificationDurationOptions = <int>[0, 5, 10, 30, 60, 120];
  static const List<String> energyLevels = <String>['low', 'steady', 'high'];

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
  final String dailyEnergy;
  final String dailyEnergyDate;
  final bool hasCompletedTour;
  final String seenWhatsNewVersion;
  final String dismissedHints;
  final String discoveredHotspots;

  bool get soundEnabled => notificationSound != silentSound;

  bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;

  bool isHintDismissed(String id) => _tokenSet(dismissedHints).contains(id);

  bool isHotspotSeen(String id) => _tokenSet(discoveredHotspots).contains(id);

  static String addToken(String csv, String token) {
    final Set<String> tokens = _tokenSet(csv)..add(token.trim());
    tokens.remove('');
    final List<String> sorted = tokens.toList()..sort();
    return sorted.join(',');
  }

  static Set<String> _tokenSet(String csv) {
    if (csv.trim().isEmpty) {
      return <String>{};
    }
    return csv
        .split(',')
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toSet();
  }

  String energyForDate(DateTime day) {
    final String key = energyDateKey(day);
    return dailyEnergyDate == key && energyLevels.contains(dailyEnergy)
        ? dailyEnergy
        : '';
  }

  static String energyDateKey(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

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
    String? dailyEnergy,
    String? dailyEnergyDate,
    bool? hasCompletedTour,
    String? seenWhatsNewVersion,
    String? dismissedHints,
    String? discoveredHotspots,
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
      dailyEnergy: dailyEnergy ?? this.dailyEnergy,
      dailyEnergyDate: dailyEnergyDate ?? this.dailyEnergyDate,
      hasCompletedTour: hasCompletedTour ?? this.hasCompletedTour,
      seenWhatsNewVersion: seenWhatsNewVersion ?? this.seenWhatsNewVersion,
      dismissedHints: dismissedHints ?? this.dismissedHints,
      discoveredHotspots: discoveredHotspots ?? this.discoveredHotspots,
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
            other.customNotificationSoundPath == customNotificationSoundPath &&
            other.dailyEnergy == dailyEnergy &&
            other.dailyEnergyDate == dailyEnergyDate &&
            other.hasCompletedTour == hasCompletedTour &&
            other.seenWhatsNewVersion == seenWhatsNewVersion &&
            other.dismissedHints == dismissedHints &&
            other.discoveredHotspots == discoveredHotspots;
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
    dailyEnergy,
    dailyEnergyDate,
    hasCompletedTour,
    seenWhatsNewVersion,
    dismissedHints,
    discoveredHotspots,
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
  static const String _dailyEnergyKey = 'creamtask.daily_energy';
  static const String _dailyEnergyDateKey = 'creamtask.daily_energy_date';
  static const String _hasCompletedTourKey = 'creamtask.has_completed_tour';
  static const String _seenWhatsNewVersionKey = 'creamtask.seen_whats_new_v';
  static const String _dismissedHintsKey = 'creamtask.dismissed_hints';
  static const String _discoveredHotspotsKey = 'creamtask.discovered_hotspots';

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
      dailyEnergy: prefs.getString(_dailyEnergyKey) ?? '',
      dailyEnergyDate: prefs.getString(_dailyEnergyDateKey) ?? '',
      hasCompletedTour: prefs.getBool(_hasCompletedTourKey) ?? false,
      seenWhatsNewVersion: prefs.getString(_seenWhatsNewVersionKey) ?? '',
      dismissedHints: prefs.getString(_dismissedHintsKey) ?? '',
      discoveredHotspots: prefs.getString(_discoveredHotspotsKey) ?? '',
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
    await prefs.setString(_dailyEnergyKey, settings.dailyEnergy);
    await prefs.setString(_dailyEnergyDateKey, settings.dailyEnergyDate);
    await prefs.setBool(_hasCompletedTourKey, settings.hasCompletedTour);
    await prefs.setString(
      _seenWhatsNewVersionKey,
      settings.seenWhatsNewVersion,
    );
    await prefs.setString(_dismissedHintsKey, settings.dismissedHints);
    await prefs.setString(_discoveredHotspotsKey, settings.discoveredHotspots);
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
