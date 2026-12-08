import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/app_settings_service.dart';
import '../../../data/services/notification_service.dart';
import '../../providers/app_providers.dart';

/// Granular reminder settings (`notification_settings`).
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool? _osAllowed;
  bool _previewing = false;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) => _migrateLegacySound());
  }

  Future<void> _migrateLegacySound() async {
    final AppSettings settings = ref.read(appSettingsProvider);
    final String path = settings.customNotificationSoundPath;
    if (path.isEmpty || path.startsWith('content://')) {
      return;
    }
    try {
      const MethodChannel channel = MethodChannel('creamtask/storage');
      final String? contentUri = await channel.invokeMethod<String>(
        'saveNotificationSound',
        <String, dynamic>{'path': path},
      );
      if (contentUri != null && contentUri.isNotEmpty) {
        await ref
            .read(appSettingsProvider.notifier)
            .setCustomNotificationSoundPath(contentUri);
        if (mounted) {
          _showSnackBar(
            AppLanguage.tr(
              'Sound migrated for notifications.',
              'Suara dipindahkan untuk notifikasi.',
            ),
          );
        }
      }
    } on Object catch (e) {
      if (mounted) {
        _showSnackBar(
          AppLanguage.tr('Migrate failed: $e', 'Migrasi gagal: $e'),
        );
      }
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  void _showSnackBar(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshPermission() async {
    final bool allowed = await ref
        .read(notificationServiceProvider)
        .notificationsAllowed();
    if (mounted) {
      setState(() => _osAllowed = allowed);
    }
  }

  Future<void> _requestPermission() async {
    final NotificationService service = ref.read(notificationServiceProvider);
    final bool granted = await service.requestPermissions();
    final bool allowed = granted ? await service.notificationsAllowed() : false;
    if (mounted) {
      setState(() => _osAllowed = allowed);
    }
  }

  Future<void> _pickCustomSoundFile() async {
    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.audio,
      );
      if (result.isEmpty) {
        return;
      }
      final String? sourcePath = result.single.path;
      if (sourcePath == null) {
        return;
      }
      final Directory dir = await getApplicationDocumentsDirectory();
      final String ext = p.extension(sourcePath);
      final String targetPath = p.join(
        dir.path,
        'custom_notification_sound$ext',
      );
      await File(sourcePath).copy(targetPath);
      try {
        await Process.run('chmod', <String>['644', targetPath]);
      } on Object {
        // Best-effort: some devices lack chmod.
      }
      String storedPath = targetPath;
      try {
        const MethodChannel channel = MethodChannel('creamtask/storage');
        final String? contentUri = await channel.invokeMethod<String>(
          'saveNotificationSound',
          <String, dynamic>{'path': targetPath},
        );
        if (contentUri != null && contentUri.isNotEmpty) {
          storedPath = contentUri;
        }
      } on Object {
        // Fall back to the private file path.
      }
      await ref
          .read(appSettingsProvider.notifier)
          .setCustomNotificationSoundPath(storedPath);
      await ref
          .read(appSettingsProvider.notifier)
          .setNotificationSound(AppSettings.customSound);
      if (mounted) {
        _showSnackBar(
          AppLanguage.tr('Custom sound selected.', 'Suara khusus dipilih.'),
        );
      }
    } on Object {
      if (mounted) {
        _showSnackBar(
          AppLanguage.tr(
            'Could not select sound file.',
            'Tidak bisa memilih file suara.',
          ),
        );
      }
    }
  }

  Future<void> _pickSound(String current) async {
    final AppSettings settings = ref.read(appSettingsProvider);
    final List<String> options = <String>[
      ...AppSettings.soundOptions,
      if (settings.customNotificationSoundPath.isNotEmpty)
        AppSettings.customSound,
    ];
    final String? chosen = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(context.tr('Notification Sound', 'Suara notifikasi')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...options.map((String option) {
                final bool selected = option == current;
                return ListTile(
                  leading: Icon(
                    selected
                        ? Symbols.radio_button_checked
                        : Symbols.radio_button_unchecked,
                    color: selected
                        ? dialogContext.palette.primary
                        : dialogContext.palette.onSurfaceVariant,
                  ),
                  title: Text(option),
                  onTap: () => Navigator.of(dialogContext).pop(option),
                );
              }),
              ListTile(
                leading: Icon(
                  Symbols.audio_file,
                  color: dialogContext.palette.primary,
                ),
                title: Text(
                  context.tr('Choose sound file...', 'Pilih file suara...'),
                ),
                onTap: () => Navigator.of(dialogContext).pop('__pick__'),
              ),
            ],
          ),
        );
      },
    );
    if (chosen == '__pick__') {
      await _pickCustomSoundFile();
      return;
    }
    if (chosen != null) {
      await ref.read(appSettingsProvider.notifier).setNotificationSound(chosen);
    }
  }

  Future<void> _playPreview(AppSettings settings) async {
    setState(() => _previewing = true);
    if (settings.soundEnabled) {
      if (settings.notificationSound == AppSettings.customSound &&
          settings.customNotificationSoundPath.isNotEmpty) {
        final AudioPlayer player = AudioPlayer();
        try {
          final String soundPath = settings.customNotificationSoundPath;
          if (soundPath.startsWith('content://')) {
            await player.play(UrlSource(soundPath));
          } else {
            await player.play(DeviceFileSource(soundPath));
          }
        } on Object {
          await SystemSound.play(SystemSoundType.alert);
        } finally {
          await Future<void>.delayed(const Duration(seconds: 2));
          await player.dispose();
        }
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    }
    if (settings.vibrationEnabled) {
      await HapticFeedback.mediumImpact();
    }
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() => _previewing = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppSettings settings = ref.watch(appSettingsProvider);

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: context.tr('Back', 'Kembali'),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.settings);
                      }
                    },
                    icon: Icon(Symbols.chevron_left, color: palette.onSurface),
                  ),
                  Expanded(
                    child: Text(
                      context.tr('Notifications', 'Notifikasi'),
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  0,
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                ),
                children: [
                  if (!settings.notificationsEnabled) ...[
                    _WarningBanner(
                      icon: Symbols.notifications_paused,
                      message: context.tr(
                        'All task reminders are paused in Settings.',
                        'Semua pengingat tugas dijeda di Pengaturan.',
                      ),
                      actionLabel: context.tr('Turn on', 'Nyalakan'),
                      onAction: () => ref
                          .read(appSettingsProvider.notifier)
                          .setNotificationsEnabled(true),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_osAllowed == false) ...[
                    _WarningBanner(
                      icon: Symbols.notifications_off,
                      message: context.tr(
                        'Notifications are currently blocked by your device.',
                        'Notifikasi saat ini diblokir oleh perangkatmu.',
                      ),
                      actionLabel: context.tr('Allow', 'Izinkan'),
                      onAction: _requestPermission,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _PreferenceCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'Heads-up Notifications',
                                  'Notifikasi heads-up',
                                ),
                                style: textTheme.titleMedium?.copyWith(
                                  color: palette.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                context.tr(
                                  'Show pop-ups on screen',
                                  'Tampilkan pop-up di layar',
                                ),
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: settings.headsUpEnabled,
                          onChanged: (bool value) => ref
                              .read(appSettingsProvider.notifier)
                              .setHeadsUpEnabled(value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PreferenceCard(
                    onTap: () => _pickSound(settings.notificationSound),
                    child: Row(
                      children: [
                        const _CircleIcon(icon: Symbols.music_note),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Notification Sound',
                              'Suara notifikasi',
                            ),
                            style: textTheme.titleMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          settings.notificationSound,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Symbols.chevron_right,
                          size: 20,
                          color: palette.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PreferenceCard(
                    child: Row(
                      children: [
                        const _CircleIcon(icon: Symbols.vibration),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            context.tr('Vibration', 'Getar'),
                            style: textTheme.titleMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                        Switch(
                          value: settings.vibrationEnabled,
                          onChanged: (bool value) => ref
                              .read(appSettingsProvider.notifier)
                              .setVibrationEnabled(value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PreferenceCard(
                    child: Row(
                      children: [
                        const _CircleIcon(icon: Symbols.snooze),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            context.tr('Snooze', 'Tunda'),
                            style: textTheme.titleMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadii.full),
                            border: Border.all(color: palette.outlineCard),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: settings.snoozeMinutes,
                              isDense: true,
                              dropdownColor: palette.surfaceCard,
                              style: textTheme.labelMedium?.copyWith(
                                color: palette.onPrimarySoft,
                              ),
                              items: AppSettings.snoozeOptions.map((int min) {
                                return DropdownMenuItem<int>(
                                  value: min,
                                  child: Text(
                                    context.tr('$min minutes', '$min menit'),
                                  ),
                                );
                              }).toList(),
                              onChanged: (int? value) {
                                if (value != null) {
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setSnoozeMinutes(value);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PreferenceCard(
                    child: Row(
                      children: [
                        const _CircleIcon(icon: Symbols.timer),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Notification Duration',
                              'Durasi notifikasi',
                            ),
                            style: textTheme.titleMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadii.full),
                            border: Border.all(color: palette.outlineCard),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: settings.notificationDurationSeconds,
                              isDense: true,
                              dropdownColor: palette.surfaceCard,
                              style: textTheme.labelMedium?.copyWith(
                                color: palette.onPrimarySoft,
                              ),
                              items: AppSettings.notificationDurationOptions
                                  .map((int seconds) {
                                    return DropdownMenuItem<int>(
                                      value: seconds,
                                      child: Text(
                                        seconds == 0
                                            ? context.tr(
                                                'Until dismissed',
                                                'Sampai ditutup',
                                              )
                                            : context.tr(
                                                '$seconds seconds',
                                                '$seconds detik',
                                              ),
                                      ),
                                    );
                                  })
                                  .toList(),
                              onChanged: (int? value) {
                                if (value != null) {
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setNotificationDurationSeconds(value);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section * 2),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await ref
                              .read(notificationServiceProvider)
                              .showTestNotification();
                          if (mounted) {
                            _showSnackBar(
                              AppLanguage.tr(
                                'Test notification sent.',
                                'Notifikasi uji terkirim.',
                              ),
                            );
                          }
                        } on Object {
                          if (mounted) {
                            _showSnackBar(
                              AppLanguage.tr(
                                'Could not send test notification.',
                                'Tidak bisa mengirim notifikasi uji.',
                              ),
                            );
                          }
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: palette.surfaceCard,
                        foregroundColor: palette.onSurface,
                        side: BorderSide(color: palette.outlineCard),
                      ),
                      icon: const Icon(Symbols.notifications, size: 20),
                      label: Text(
                        context.tr(
                          'Send Test Notification',
                          'Kirim notifikasi uji',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _playPreview(settings),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: palette.primarySoft,
                        foregroundColor: palette.onPrimarySoft,
                        side: BorderSide(color: palette.outlineCard),
                      ),
                      icon: const Icon(Symbols.volume_up, size: 20),
                      label: Text(
                        _previewing
                            ? context.tr('Playing Chime...', 'Memutar bel...')
                            : context.tr('Play Preview', 'Putar pratinjau'),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: TextButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.previewNotification),
                      icon: const Icon(Symbols.notifications_active, size: 18),
                      label: Text(
                        context.tr(
                          'Preview Heads-up Banner',
                          'Pratinjau banner',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.dangerSoft,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.danger),
      ),
      child: Row(
        children: [
          Icon(icon, color: palette.onDangerSoft),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(color: palette.onDangerSoft),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: palette.onDangerSoft),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  const _PreferenceCard({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Material(
      color: palette.surfaceCard,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lgAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.outlineCard),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: palette.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: palette.onPrimarySoft),
    );
  }
}
