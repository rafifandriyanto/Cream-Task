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

final subtasksProvider = StreamProvider.family<List<Subtask>, String>((
  ref,
  String taskId,
) {
  final List<Subtask> all =
      ref.watch(allSubtasksProvider).value ?? const <Subtask>[];
  return Stream<List<Subtask>>.value(
    all.where((Subtask subtask) => subtask.taskId == taskId).toList(),
  );
});
