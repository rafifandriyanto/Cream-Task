import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../database/app_database.dart';
import 'app_settings_service.dart';
import 'notification_actions.dart';
import 'reminder_scheduler.dart';

/// Owns `flutter_local_notifications` and translates tasks into OS reminders.
///
/// Scheduling is best-effort: unsupported platforms simply no-op so the app
/// stays usable on desktop and in tests.
class NotificationService implements ReminderScheduler {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
    AppSettings Function()? settingsReader,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _clock = clock ?? DateTime.now,
       _settingsReader = settingsReader ?? _defaultSettings;

  static AppSettings _defaultSettings() => const AppSettings();

  static const String channelId = 'creamtask_reminders';
  static String get channelName =>
      AppLanguage.tr('Task reminders', 'Pengingat tugas');
  static String get channelDescription => AppLanguage.tr(
    'Reminds you before a task is due.',
    'Mengingatkan sebelum tugas jatuh tempo.',
  );
  static const String markDoneActionId = 'mark_done';
  static const String snoozeActionId = 'snooze';
  static const int defaultSnoozeMinutes = 10;

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _clock;
  final AppSettings Function() _settingsReader;

  bool _initialized = false;
  void Function(String taskId)? _onTaskTap;
  Future<void> Function(NotificationResponse response)? _onAction;

  bool get isInitialized => _initialized;

  /// Stable 31-bit id for a task uuid.
  ///
  /// FNV-1a is implemented here because `String.hashCode` is not guaranteed to
  /// stay the same across runs (which would orphan scheduled notifications).
  static int idFor(String taskId) {
    int hash = 0x811c9dc5;
    for (final int unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  /// Separate id for the "due now" heads-up that fires at the task's due time.
  static int dueIdFor(String taskId) => idFor('$taskId#due');

  static bool get _supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> init({
    void Function(String taskId)? onTaskTap,
    Future<void> Function(NotificationResponse response)? onAction,
  }) async {
    _onTaskTap = onTaskTap;
    _onAction = onAction;
    if (_initialized || !_supported) {
      return;
    }

    tzdata.initializeTimeZones();

    await _ensureChannel(_settingsReader());

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _handleForegroundResponse,
      // Android delivers action taps here while the app is backgrounded or
      // closed. iOS has no background action callback: the user must bring the
      // app to the foreground before Mark done / Snooze can be persisted.
      onDidReceiveBackgroundNotificationResponse: notificationActionCallback,
    );
    _initialized = true;
  }

  /// Whether the OS already allows this app to post notifications.
  ///
  /// Used to skip the rationale dialog once the user has said yes.
  Future<bool> notificationsAllowed() async {
    if (!_supported) {
      return false;
    }

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      try {
        return await android.areNotificationsEnabled() ?? false;
      } on Object {
        return false;
      }
    }

    final IOSFlutterLocalNotificationsPlugin? ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      try {
        return (await ios.checkPermissions())?.isEnabled ?? false;
      } on Object {
        return false;
      }
    }
    return false;
  }

  /// Requests notification and exact-alarm permission. Returns `true` when
  /// notifications are allowed (or the platform cannot be asked).
  Future<bool> requestPermissions() async {
    if (!_supported) {
      return false;
    }

    bool granted = true;
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      granted = await android.requestNotificationsPermission() ?? granted;
      await android.requestExactAlarmsPermission();
    }

    final IOSFlutterLocalNotificationsPlugin? ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      granted =
          await ios.requestPermissions(alert: true, badge: true, sound: true) ??
          granted;
    }
    return granted;
  }

  @override
  Future<void> scheduleTask(Task task) async {
    if (!_initialized) {
      return;
    }
    await cancelTask(task.id);

    final AppSettings settings = _settingsReader();
    if (!settings.notificationsEnabled) {
      return;
    }

    final DateTime? fireAt = ReminderSchedule.nextFireFor(task, _clock());
    if (fireAt != null) {
      await _schedule(task: task, when: fireAt, settings: settings);
    }

    // Also fire a heads-up exactly at the due time when a separate reminder
    // offset was chosen, so the user gets both the early nudge and the
    // "due now" alert with the same configured sound/vibration/duration.
    final int? offset = task.reminderOffsetMinutes;
    if (offset != null && offset > 0 && task.dueDate.isAfter(_clock())) {
      await _schedule(
        task: task,
        when: task.dueDate,
        settings: settings,
        isDue: true,
      );
    }
  }

  /// Re-arms a reminder for [minutes] from now.
  Future<void> snoozeTask(
    Task task, {
    int minutes = defaultSnoozeMinutes,
  }) async {
    if (!_initialized) {
      return;
    }
    await cancelTask(task.id);
    final AppSettings settings = _settingsReader();
    if (!settings.notificationsEnabled) {
      return;
    }
    await _schedule(
      task: task,
      when: _clock().add(Duration(minutes: minutes)),
      settings: settings,
    );
  }

  @override
  Future<void> cancelTask(String taskId) async {
    if (!_initialized) {
      return;
    }
    await _plugin.cancel(id: idFor(taskId));
    await _plugin.cancel(id: dueIdFor(taskId));
  }

  /// Cancels every scheduled notification (used when reminders are turned off).
  Future<void> cancelAll() async {
    if (!_initialized) {
      return;
    }
    await _plugin.cancelAll();
  }

  /// Posts an immediate notification so users can verify sound/duration.
  Future<void> showTestNotification() async {
    if (!_supported) {
      return;
    }
    if (!_initialized) {
      await init();
    }
    final AppSettings settings = _settingsReader();
    if (!settings.notificationsEnabled) {
      return;
    }
    await _ensureChannel(settings);
    await _plugin.show(
      id: idFor('creamtask_test_notification'),
      title: AppLanguage.tr('Test notification', 'Notifikasi uji'),
      body: AppLanguage.tr(
        'CreamTask reminder preview',
        'Pratinjau pengingat CreamTask',
      ),
      notificationDetails: _detailsFor(settings),
    );
  }

  /// Reschedules every open task with a future reminder and drops orphans.
  Future<void> rescheduleAll(Iterable<Task> tasks) async {
    if (!_initialized) {
      return;
    }

    final AppSettings settings = _settingsReader();
    if (!settings.notificationsEnabled) {
      await cancelAll();
      return;
    }

    final List<Task> all = tasks.toList(growable: false);
    final DateTime now = _clock();
    final Set<int> activeIds = <int>{
      for (final Task task in all)
        if (ReminderSchedule.nextFireFor(task, now) != null) idFor(task.id),
      for (final Task task in all)
        if (task.reminderOffsetMinutes != null &&
            task.reminderOffsetMinutes! > 0 &&
            task.dueDate.isAfter(now))
          dueIdFor(task.id),
    };

    for (final PendingNotificationRequest pending
        in await _plugin.pendingNotificationRequests()) {
      if (!activeIds.contains(pending.id)) {
        await _plugin.cancel(id: pending.id);
      }
    }

    for (final Task task in all) {
      await scheduleTask(task);
    }
  }

  /// Task id of the notification that cold-started the app, if any.
  Future<String?> launchTaskId() async {
    if (!_supported) {
      return null;
    }
    final NotificationAppLaunchDetails? details = await _plugin
        .getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) {
      return null;
    }
    final String? payload = details.notificationResponse?.payload;
    return (payload == null || payload.isEmpty) ? null : payload;
  }

  Future<void> _schedule({
    required Task task,
    required DateTime when,
    required AppSettings settings,
    bool isDue = false,
  }) async {
    await _ensureChannel(settings);
    final bool exact = await _canScheduleExact();
    await _plugin.zonedSchedule(
      id: isDue ? dueIdFor(task.id) : idFor(task.id),
      scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
      notificationDetails: _detailsFor(settings),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: task.title,
      body: isDue
          ? AppLanguage.tr('Due now', 'Jatuh tempo sekarang')
          : _body(task),
      payload: task.id,
    );
  }

  Future<void> _ensureChannel(AppSettings settings) async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return;
    }
    final bool useCustom =
        settings.soundEnabled &&
        settings.notificationSound == AppSettings.customSound &&
        settings.customNotificationSoundPath.isNotEmpty;
    final Uri? soundUri = useCustom
        ? _soundUri(settings.customNotificationSoundPath)
        : null;
    try {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          _channelIdFor(settings),
          channelName,
          description: channelDescription,
          importance: settings.headsUpEnabled
              ? Importance.max
              : Importance.defaultImportance,
          playSound: settings.soundEnabled,
          enableVibration: settings.vibrationEnabled,
          sound: soundUri != null
              ? UriAndroidNotificationSound(soundUri.toString())
              : null,
        ),
      );
    } on Object {
      // Fall back to a plain channel if the custom sound URI is unusable.
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          _channelIdFor(settings),
          channelName,
          description: channelDescription,
          importance: settings.headsUpEnabled
              ? Importance.max
              : Importance.defaultImportance,
          playSound: settings.soundEnabled,
          enableVibration: settings.vibrationEnabled,
        ),
      );
    }
  }

  static String _channelIdFor(AppSettings settings) {
    final bool custom =
        settings.soundEnabled &&
        settings.notificationSound == AppSettings.customSound &&
        settings.customNotificationSoundPath.isNotEmpty;
    final String soundKey = custom
        ? 'c${settings.customNotificationSoundPath.hashCode.abs()}'
        : 'd';
    final String base =
        '${settings.headsUpEnabled ? 'h' : 'n'}'
        '${settings.soundEnabled ? 's' : 'm'}'
        '${settings.vibrationEnabled ? 'v' : 'q'}';
    return '${channelId}_${base}_$soundKey';
  }

  NotificationDetails _detailsFor(AppSettings settings) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelIdFor(settings),
        channelName,
        channelDescription: channelDescription,
        importance: settings.headsUpEnabled
            ? Importance.max
            : Importance.defaultImportance,
        priority: settings.headsUpEnabled
            ? Priority.high
            : Priority.defaultPriority,
        category: AndroidNotificationCategory.reminder,
        fullScreenIntent: false,
        playSound: settings.soundEnabled,
        enableVibration: settings.vibrationEnabled,
        sound:
            (settings.soundEnabled &&
                settings.notificationSound == AppSettings.customSound &&
                settings.customNotificationSoundPath.isNotEmpty)
            ? UriAndroidNotificationSound(
                _soundUri(settings.customNotificationSoundPath).toString(),
              )
            : null,
        timeoutAfter: settings.notificationDurationSeconds > 0
            ? Duration(seconds: settings.notificationDurationSeconds)
                  .inMilliseconds
            : null,
        color: AppColors.primary,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            markDoneActionId,
            AppLanguage.tr('Mark done', 'Tandai selesai'),
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            snoozeActionId,
            AppLanguage.tr(
              'Snooze ${settings.snoozeMinutes} min',
              'Tunda ${settings.snoozeMinutes} mnt',
            ),
            cancelNotification: true,
          ),
        ],
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: settings.headsUpEnabled,
        presentSound: settings.soundEnabled,
        interruptionLevel: settings.headsUpEnabled
            ? InterruptionLevel.timeSensitive
            : InterruptionLevel.active,
      ),
    );
  }

  Future<bool> _canScheduleExact() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return false;
    }
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } on Object {
      return false;
    }
  }

  void _handleForegroundResponse(NotificationResponse response) {
    if (response.actionId == markDoneActionId ||
        response.actionId == snoozeActionId) {
      final Future<void> Function(NotificationResponse)? handler = _onAction;
      if (handler != null) {
        unawaited(handler(response));
      }
      return;
    }
    final String? taskId = response.payload;
    if (taskId != null && taskId.isNotEmpty) {
      _onTaskTap?.call(taskId);
    }
  }

  static Uri _soundUri(String path) {
    return path.startsWith('content://') ? Uri.parse(path) : Uri.file(path);
  }

  static String _body(Task task) {
    final String? description = task.description?.trim();
    if (description != null && description.isNotEmpty) {
      return description;
    }
    return AppLanguage.tr(
      'Due at ${formatTimeHm(task.dueDate)}',
      'Jatuh tempo ${formatTimeHm(task.dueDate)}',
    );
  }
}
