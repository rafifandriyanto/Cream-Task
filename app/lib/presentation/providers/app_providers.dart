import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/date_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/services/ai_task_parser.dart';
import '../../data/services/app_settings_service.dart';
import '../../data/services/data_export_service.dart';
import '../../data/services/home_widget_service.dart';
import '../../data/services/notification_service.dart';
import '../../domain/entities/stats_snapshot.dart';

/// Satu koneksi database untuk seluruh aplikasi.
final Provider<AppDatabase> databaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final Provider<StatsRepository> statsRepositoryProvider =
    Provider<StatsRepository>((ref) {
      return StatsRepository(ref.watch(databaseProvider));
    });

/// Preloaded settings injected at startup (defaults cleanly in tests).
final Provider<AppSettings> initialAppSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

/// Enables automatic first-run / post-update feature discovery popups in
/// production while keeping isolated widget tests deterministic.
final Provider<bool> autoDiscoveryEnabledProvider = Provider<bool>(
  (ref) => false,
);

/// Requests starting the interactive walkthrough overlay from Settings or the
/// What's New bottom sheet.
class TourReplayController extends Notifier<int> {
  int _handledTicket = 0;

  @override
  int build() => 0;

  void requestReplay() => state++;

  bool get hasPendingReplay => state > _handledTicket;

  void markReplayHandled() => _handledTicket = state;
}

final NotifierProvider<TourReplayController, int> tourReplayRequestProvider =
    NotifierProvider<TourReplayController, int>(TourReplayController.new);

final Provider<AppSettingsStore> appSettingsStoreProvider =
    Provider<AppSettingsStore>((ref) => AppSettingsStore());

class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialAppSettingsProvider);

  Future<void> setThemeMode(ThemeMode mode) async {
    await _update(state.copyWith(themeMode: mode));
  }

  Future<void> setLanguageCode(String code) async {
    await _update(
      state.copyWith(languageCode: code == 'en' ? 'en' : 'id'),
    );
  }

  Future<void> toggleDarkMode(Brightness effectiveBrightness) async {
    final bool isDark = effectiveBrightness == Brightness.dark;
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _update(state.copyWith(notificationsEnabled: enabled));
    await _syncReminders(enabled: enabled);
  }

  Future<void> setHeadsUpEnabled(bool enabled) async {
    await _update(state.copyWith(headsUpEnabled: enabled));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setNotificationSound(String sound) async {
    await _update(state.copyWith(notificationSound: sound));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    await _update(state.copyWith(vibrationEnabled: enabled));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setSnoozeMinutes(int minutes) async {
    await _update(state.copyWith(snoozeMinutes: minutes));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setNotificationDurationSeconds(int seconds) async {
    await _update(state.copyWith(notificationDurationSeconds: seconds));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setGeminiApiKey(String key) async {
    await _update(state.copyWith(geminiApiKey: key.trim()));
  }

  Future<void> setLocalDisplayName(String name) async {
    await _update(state.copyWith(localDisplayName: name.trim()));
  }

  Future<void> setLocalProfileImagePath(String path) async {
    await _update(state.copyWith(localProfileImagePath: path));
  }

  Future<void> setCustomNotificationSoundPath(String path) async {
    await _update(state.copyWith(customNotificationSoundPath: path));
    await _syncReminders(enabled: state.notificationsEnabled);
  }

  Future<void> setDailyEnergy(String level, DateTime day) async {
    final String normalized = AppSettings.energyLevels.contains(level)
        ? level
        : '';
    await _update(
      state.copyWith(
        dailyEnergy: normalized,
        dailyEnergyDate: normalized.isEmpty
            ? ''
            : AppSettings.energyDateKey(day),
      ),
    );
  }

  Future<void> markTourCompleted() async {
    if (state.hasCompletedTour) {
      return;
    }
    await _update(state.copyWith(hasCompletedTour: true));
  }

  Future<void> markWhatsNewSeen([
    String version = AppSettings.currentWhatsNewVersion,
  ]) async {
    if (state.seenWhatsNewVersion == version) {
      return;
    }
    await _update(state.copyWith(seenWhatsNewVersion: version));
  }

  Future<void> dismissHint(String hintId) async {
    if (state.isHintDismissed(hintId)) {
      return;
    }
    await _update(
      state.copyWith(
        dismissedHints: AppSettings.addToken(state.dismissedHints, hintId),
      ),
    );
  }

  Future<void> markHotspotSeen(String spotId) async {
    if (state.isHotspotSeen(spotId)) {
      return;
    }
    await _update(
      state.copyWith(
        discoveredHotspots: AppSettings.addToken(
          state.discoveredHotspots,
          spotId,
        ),
      ),
    );
  }

  Future<void> resetGuidesAndHints() async {
    await _update(
      state.copyWith(
        hasCompletedTour: false,
        seenWhatsNewVersion: '',
        dismissedHints: '',
        discoveredHotspots: '',
      ),
    );
  }

  Future<void> _update(AppSettings next) async {
    state = next;
    try {
      await ref.read(appSettingsStoreProvider).save(next);
    } on Object {
      // Tests without a SharedPreferences channel keep the in-memory value.
    }
  }

  Future<void> _syncReminders({required bool enabled}) async {
    try {
      final NotificationService notifications = ref.read(
        notificationServiceProvider,
      );
      if (!notifications.isInitialized) {
        return;
      }
      if (!enabled) {
        await notifications.cancelAll();
        return;
      }
      final List<Task> tasks = await ref.read(taskRepositoryProvider).allTasks();
      await notifications.rescheduleAll(tasks);
    } on Object {
      // Best-effort sync; UI preference update must not fail.
    }
  }
}

final NotifierProvider<AppSettingsController, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>((ref) {
      return NotificationService(
        settingsReader: () => ref.read(appSettingsProvider),
      );
    });

final Provider<GeminiTaskParser> aiTaskParserProvider = Provider<GeminiTaskParser>(
  (ref) => GeminiTaskParser(
    apiKeyReader: () => ref.read(appSettingsProvider).geminiApiKey,
  ),
);

final Provider<DataExportService> dataExportServiceProvider =
    Provider<DataExportService>((ref) => DataExportService());

final Provider<HomeWidgetService> homeWidgetServiceProvider =
    Provider<HomeWidgetService>((ref) => HomeWidgetService());

final Provider<TaskRepository> taskRepositoryProvider =
    Provider<TaskRepository>((ref) {
      return TaskRepository(
        ref.watch(databaseProvider),
        ref.watch(statsRepositoryProvider),
        reminders: ref.watch(notificationServiceProvider),
      );
    });

final Provider<HabitRepository> habitRepositoryProvider =
    Provider<HabitRepository>((ref) {
      return HabitRepository(ref.watch(databaseProvider));
    });

final StreamProvider<List<Habit>> habitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(habitRepositoryProvider).watchHabits(),
);

final StreamProvider<List<HabitEntry>> habitEntriesProvider =
    StreamProvider<List<HabitEntry>>(
      (ref) => ref.watch(habitRepositoryProvider).watchEntries(),
    );

/// Tanggal yang sedang dilihat di Home.
class SelectedDateController extends Notifier<DateTime> {
  @override
  DateTime build() => startOfDay(DateTime.now());

  void select(DateTime date) => state = startOfDay(date);

  void selectToday() => state = startOfDay(DateTime.now());
}

final NotifierProvider<SelectedDateController, DateTime> selectedDateProvider =
    NotifierProvider<SelectedDateController, DateTime>(
      SelectedDateController.new,
    );

final StreamProvider<List<Task>> tasksForSelectedDayProvider =
    StreamProvider<List<Task>>((ref) {
      final DateTime day = ref.watch(selectedDateProvider);
      return ref.watch(taskRepositoryProvider).watchTasksForDay(day);
    });

final StreamProvider<List<Task>> allTasksProvider = StreamProvider<List<Task>>(
  (ref) => ref.watch(taskRepositoryProvider).watchAllTasks(),
);

final StreamProvider<List<FocusSession>> focusSessionsProvider =
    StreamProvider<List<FocusSession>>((ref) {
      return ref.watch(taskRepositoryProvider).watchFocusSessions();
    });

final StreamProvider<List<Category>> categoriesProvider =
    StreamProvider<List<Category>>(
      (ref) => ref.watch(taskRepositoryProvider).watchCategories(),
    );

final Provider<Stream<List<Task>>> allTasksWatchProvider =
    Provider<Stream<List<Task>>>((ref) {
      return ref.watch(databaseProvider).taskDao.watchAllTasks();
    });

final StreamProvider<StatsSnapshot> statsProvider =
    StreamProvider<StatsSnapshot>((ref) {
      final StatsRepository repository = ref.watch(statsRepositoryProvider);
      return ref
          .watch(allTasksWatchProvider)
          .asyncMap((List<Task> _) => repository.load());
    });

final StreamProvider<DailyStat?> todayStatProvider = StreamProvider<DailyStat?>(
  (ref) {
    final StatsRepository repository = ref.watch(statsRepositoryProvider);
    return ref
        .watch(allTasksWatchProvider)
        .asyncMap((List<Task> _) => repository.dailyStatFor(DateTime.now()));
  },
);

final taskProvider = StreamProvider.family<Task?, String>((ref, String id) {
  return ref.watch(taskRepositoryProvider).watchTask(id);
});

final allSubtasksProvider = StreamProvider<List<Subtask>>((ref) {
  return ref.watch(taskRepositoryProvider).watchAllSubtasks();
});

final Provider<Map<String, List<Subtask>>> _subtasksByTaskMapProvider =
    Provider<Map<String, List<Subtask>>>((Ref ref) {
      final List<Subtask> all =
          ref.watch(allSubtasksProvider).value ?? const <Subtask>[];
      final Map<String, List<Subtask>> grouped = <String, List<Subtask>>{};
      for (final Subtask subtask in all) {
        (grouped[subtask.taskId] ??= <Subtask>[]).add(subtask);
      }
      return grouped;
    });

final subtasksProvider = StreamProvider.family<List<Subtask>, String>((
  ref,
  String taskId,
) {
  final Map<String, List<Subtask>> grouped = ref.watch(
    _subtasksByTaskMapProvider,
  );
  return Stream<List<Subtask>>.value(grouped[taskId] ?? const <Subtask>[]);
});
