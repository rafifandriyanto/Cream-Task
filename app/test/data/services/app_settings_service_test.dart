import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/data/services/app_settings_service.dart';

void main() {
  test('loads defaults when SharedPreferences is empty', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppSettingsStore store = AppSettingsStore();

    final AppSettings loaded = await store.load();

    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.languageCode, 'id');
    expect(loaded.notificationsEnabled, isTrue);
    expect(loaded.headsUpEnabled, isTrue);
    expect(loaded.notificationSound, AppSettings.defaultSound);
    expect(loaded.vibrationEnabled, isTrue);
    expect(loaded.snoozeMinutes, 10);
    expect(loaded.geminiApiKey, isEmpty);
    expect(loaded.localDisplayName, isEmpty);
  });

  test('saves and restores theme and notification preferences', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppSettingsStore store = AppSettingsStore();

    const AppSettings custom = AppSettings(
      themeMode: ThemeMode.dark,
      notificationsEnabled: false,
      headsUpEnabled: false,
      notificationSound: AppSettings.silentSound,
      vibrationEnabled: false,
      snoozeMinutes: 30,
      geminiApiKey: 'AIza-demo-key',
      localDisplayName: 'Aisyah',
    );

    await store.save(custom);
    final AppSettings restored = await store.load();

    expect(restored, custom);
  });

  test('saves and restores the English language preference', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppSettingsStore store = AppSettingsStore();

    await store.save(const AppSettings(languageCode: 'en'));
    final AppSettings restored = await store.load();

    expect(restored.languageCode, 'en');
  });

  test('falls back to Indonesian for an unknown language code', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'creamtask.language_code': 'fr',
    });
    final AppSettingsStore store = AppSettingsStore();

    final AppSettings loaded = await store.load();

    expect(loaded.languageCode, 'id');
  });
}
