import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/app_settings_service.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cream_toast.dart';
import '../../widgets/feature_discovery.dart';
import '../../widgets/user_avatar.dart';

/// App preferences, theme switch, notifications entry, and JSON export.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _exporting = false;

  Future<void> _openGuideAndTour() async {
    final bool startTour = await showWhatsNewSheet(context);
    if (!mounted) {
      return;
    }
    final AppSettingsController controller = ref.read(
      appSettingsProvider.notifier,
    );
    if (!startTour) {
      await controller.markWhatsNewSeen();
      return;
    }
    await controller.resetGuidesAndHints();
    ref.read(tourReplayRequestProvider.notifier).requestReplay();
    if (!mounted) {
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _exportJson() async {
    if (_exporting) {
      return;
    }
    setState(() => _exporting = true);
    try {
      await ref
          .read(dataExportServiceProvider)
          .exportAndShare(ref.read(databaseProvider));
    } on Object {
      if (mounted) {
        _showSnackBar(
          context.tr(
            'Could not export tasks right now.',
            'Tugas belum bisa diekspor sekarang.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _editLocalNameDialog(String currentName) async {
    final String? result = await showDialog<String>(
      context: context,
      builder: (_) => _PromptTextDialog(
        title: context.tr('Your name', 'Nama kamu'),
        initialValue: currentName,
        labelText: context.tr('Display name', 'Nama tampilan'),
        hintText: context.tr('e.g. Aisyah', 'contoh: Aisyah'),
        textCapitalization: TextCapitalization.words,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    await ref.read(appSettingsProvider.notifier).setLocalDisplayName(result);
    if (mounted) {
      _showSnackBar(
        result.trim().isEmpty
            ? context.tr(
                'Greeting reset to default.',
                'Sapaan kembali ke awal.',
              )
            : context.tr('Greeting name updated.', 'Nama sapaan diperbarui.'),
      );
    }
  }

  Future<void> _showLanguageDialog(String currentCode) async {
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return SimpleDialog(
          title: Text(dialogContext.tr('Language', 'Bahasa')),
          children: <Widget>[
            _LanguageOption(
              label: 'Bahasa Indonesia',
              value: 'id',
              selected: currentCode == 'id',
            ),
            _LanguageOption(
              label: 'English',
              value: 'en',
              selected: currentCode == 'en',
            ),
          ],
        );
      },
    );
    if (result == null || result == currentCode) {
      return;
    }
    await ref.read(appSettingsProvider.notifier).setLanguageCode(result);
  }

  Future<void> _showGeminiApiKeyDialog(String currentKey) async {
    final String? result = await showDialog<String>(
      context: context,
      builder: (_) => _PromptTextDialog(
        title: context.tr('Gemini API Key', 'Kunci API Gemini'),
        description: context.tr(
          'Paste a free Gemini API key from Google AI Studio '
              '(aistudio.google.com) to enable AI task parsing without '
              'Firebase setup.',
          'Tempel API key Gemini gratis dari Google AI Studio '
              '(aistudio.google.com) supaya AI bisa membaca tugas tanpa '
              'setup Firebase.',
        ),
        initialValue: currentKey,
        labelText: context.tr('API Key', 'Kunci API'),
        hintText: 'AIza...',
        autocorrect: false,
        showRemoveButton: currentKey.trim().isNotEmpty,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    await ref.read(appSettingsProvider.notifier).setGeminiApiKey(result);
    if (mounted) {
      _showSnackBar(
        result.trim().isEmpty
            ? context.tr(
                'Gemini API key removed. Using offline parser.',
                'API key Gemini dihapus. Kembali memakai parser offline.',
              )
            : context.tr('Gemini AI enabled.', 'Gemini AI aktif.'),
      );
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null || !mounted) {
        return;
      }
      final Directory dir = await getApplicationDocumentsDirectory();
      final String targetPath = p.join(dir.path, 'profile_picture.jpg');
      await File(picked.path).copy(targetPath);
      await ref
          .read(appSettingsProvider.notifier)
          .setLocalProfileImagePath(targetPath);
      if (mounted) {
        _showSnackBar(
          context.tr('Profile picture updated.', 'Foto profil diperbarui.'),
        );
      }
    } on Object {
      if (mounted) {
        _showSnackBar(
          context.tr(
            'Could not update profile picture.',
            'Foto profil belum bisa diperbarui.',
          ),
        );
      }
    }
  }

  void _showSnackBar(String message) {
    showCreamToast(context, message: message);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final AppSettings settings = ref.watch(appSettingsProvider);
    final AuthState auth = ref.watch(authControllerProvider);
    final bool firebaseConfigured = ref.watch(firebaseConfiguredProvider);
    final AppUser? user = auth.user;

    final Brightness platformBrightness = MediaQuery.platformBrightnessOf(
      context,
    );
    final Brightness effectiveBrightness = switch (settings.themeMode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => platformBrightness,
    };
    final bool isDark = effectiveBrightness == Brightness.dark;
    final String themeSubtitle = switch (settings.themeMode) {
      ThemeMode.dark => context.tr('Dark Mode', 'Mode gelap'),
      ThemeMode.light => context.tr('Light Mode', 'Mode terang'),
      ThemeMode.system => context.tr(
        'System (${isDark ? 'Dark' : 'Light'})',
        'Ikuti sistem (${isDark ? 'gelap' : 'terang'})',
      ),
    };

    final String resolvedName = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (settings.localDisplayName.trim().isNotEmpty
              ? settings.localDisplayName.trim()
              : context.tr('CreamTask User', 'Pengguna CreamTask'));
    final String aiSubtitle = settings.hasGeminiApiKey
        ? context.tr('Gemini API Key active', 'API key Gemini aktif')
        : (firebaseConfigured
              ? context.tr('Firebase AI active', 'Firebase AI aktif')
              : context.tr(
                  'Offline parser · Tap to add API key',
                  'Parser offline · Ketuk untuk isi API key',
                ));

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        title: Text(context.tr('Settings', 'Pengaturan')),
        leading: IconButton(
          tooltip: context.tr('Back', 'Kembali'),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
          icon: Icon(Symbols.arrow_back, color: palette.onSurface),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.sm,
            AppSpacing.pageMargin,
            AppSpacing.section,
          ),
          children: [
            _ProfileCard(
              user: user,
              displayName: resolvedName,
              firebaseConfigured: firebaseConfigured,
              profileImagePath: settings.localProfileImagePath,
              onPhotoTap: _pickProfileImage,
              onTap: () {
                if (user != null) {
                  context.push(AppRoutes.profile);
                } else if (firebaseConfigured) {
                  context.push(AppRoutes.login);
                } else {
                  _editLocalNameDialog(settings.localDisplayName);
                }
              },
            ),
            const SizedBox(height: AppSpacing.section),
            Container(
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: AppRadii.lgAll,
                border: Border.all(color: palette.outlineCard),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Symbols.dark_mode,
                    title: context.tr('Theme', 'Tema'),
                    subtitle: themeSubtitle,
                    trailing: Switch(
                      value: isDark,
                      onChanged: (_) => ref
                          .read(appSettingsProvider.notifier)
                          .toggleDarkMode(effectiveBrightness),
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.translate,
                    title: context.tr('Language', 'Bahasa'),
                    subtitle: settings.languageCode == 'id'
                        ? 'Bahasa Indonesia'
                        : 'English',
                    onTap: () => _showLanguageDialog(settings.languageCode),
                    trailing: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.eco,
                    title: context.tr('Habits', 'Kebiasaan'),
                    subtitle: context.tr(
                      'Daily check-ins and streaks',
                      'Check-in harian dan streak',
                    ),
                    onTap: () => context.push(AppRoutes.habits),
                    trailing: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.notifications,
                    title: context.tr('Notifications', 'Notifikasi'),
                    subtitle: context.tr(
                      'Daily reminders & streaks',
                      'Pengingat harian & streak',
                    ),
                    onTap: () => context.push(AppRoutes.notificationSettings),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: settings.notificationsEnabled,
                          onChanged: (bool value) => ref
                              .read(appSettingsProvider.notifier)
                              .setNotificationsEnabled(value),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          width: 1,
                          height: 24,
                          color: palette.outlineSubtle,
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
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.auto_awesome,
                    title: context.tr(
                      'AI Assistant (Gemini)',
                      'Asisten AI (Gemini)',
                    ),
                    subtitle: aiSubtitle,
                    onTap: () => _showGeminiApiKeyDialog(settings.geminiApiKey),
                    trailing: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.explore,
                    title: context.tr('Guide & What\'s New', 'Panduan & Fitur Baru'),
                    subtitle: context.tr(
                      'Feature highlights & replay tour',
                      'Sorotan fitur & ulangi tur singkat',
                    ),
                    onTap: _openGuideAndTour,
                    trailing: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.cloud_sync,
                    title: context.tr('Sync Data', 'Sinkronisasi Data'),
                    subtitle: context.tr('Coming in V2', 'Segera di V2'),
                    onTap: () => _showSnackBar(
                      context.tr(
                        'Cloud sync is coming in V2. Your tasks remain stored locally.',
                        'Sinkronisasi cloud hadir di V2. Tugasmu tetap tersimpan di perangkat.',
                      ),
                    ),
                    trailing: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Divider(color: palette.outlineSubtle, height: 1),
                  _SettingsRow(
                    icon: Symbols.data_object,
                    title: context.tr('Export Data', 'Ekspor Data'),
                    subtitle: 'JSON',
                    subtitleStyle: AppTypography.monoSm.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                    onTap: _exporting ? null : _exportJson,
                    trailing: _exporting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.primary,
                            ),
                          )
                        : Icon(
                            Symbols.chevron_right,
                            size: 20,
                            color: palette.onSurfaceVariant,
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            if (user != null)
              _ActionCardButton(
                icon: Symbols.logout,
                label: context.tr('Log Out', 'Keluar'),
                color: palette.danger,
                onTap: () => showLogoutConfirmDialog(context, ref),
              )
              else if (firebaseConfigured)
              _ActionCardButton(
                icon: Symbols.login,
                leading: Image.asset(
                  'assets/images/google_g.png',
                  width: 20,
                  height: 20,
                  filterQuality: FilterQuality.high,
                ),
                label: context.tr('Sign in with Google', 'Masuk dengan Google'),
                color: palette.onPrimarySoft,
                onTap: () => context.push(AppRoutes.login),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.displayName,
    required this.firebaseConfigured,
    required this.onTap,
    this.profileImagePath = '',
    this.onPhotoTap,
  });

  final AppUser? user;
  final String displayName;
  final bool firebaseConfigured;
  final String profileImagePath;
  final VoidCallback? onPhotoTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String subtitle = user != null
        ? (user!.email.isNotEmpty
              ? user!.email
              : context.tr('Signed in', 'Sudah masuk'))
        : (firebaseConfigured
              ? context.tr('Tap to sign in', 'Ketuk untuk masuk')
              : context.tr(
                  'Offline mode · Tap to edit name',
                  'Mode offline · Ketuk untuk ubah nama',
                ));
    final bool hasCustomName =
        user != null ||
        displayName != 'CreamTask User' && displayName != 'Pengguna CreamTask';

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
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatarFrame(
                    diameter: 64,
                    borderWidth: 2,
                    borderColor: palette.primary,
                    backgroundColor: palette.primarySoft,
                    child: UserAvatar(
                      photoUrl:
                          (user?.photoURL != null && user!.photoURL!.isNotEmpty)
                          ? user!.photoURL
                          : (profileImagePath.isNotEmpty
                                ? 'file://$profileImagePath'
                                : null),
                      displayName: displayName,
                      email: user?.email,
                      fallbackIcon: hasCustomName ? null : Symbols.person,
                      fallbackFontSize: 28,
                    ),
                  ),
                  if (onPhotoTap != null)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Material(
                        color: palette.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onPhotoTap,
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              Symbols.photo_camera,
                              size: 14,
                              color: palette.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Symbols.chevron_right,
                size: 20,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.value,
    required this.selected,
  });

  final String label;
  final String value;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return SimpleDialogOption(
      onPressed: () => Navigator.of(context).pop(value),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: palette.onSurface,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (selected) Icon(Symbols.check, size: 20, color: palette.success),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.subtitleStyle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final TextStyle? subtitleStyle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: palette.surface,
                shape: BoxShape.circle,
                border: Border.all(color: palette.outlineCard),
              ),
              child: Icon(icon, size: 20, color: palette.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style:
                        subtitleStyle ??
                        textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _ActionCardButton extends StatelessWidget {
  const _ActionCardButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.leading,
  });

  final IconData icon;
  final Widget? leading;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    // A standard button instead of a bare InkWell card: it keeps a guaranteed
    // 48dp+ hit target and works with screen readers and gesture navigation.
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: leading ?? Icon(icon, size: 20),
        label: Text(
          label,
          style: textTheme.titleMedium?.copyWith(color: color),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: palette.surfaceCard,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: palette.outlineCard),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
        ),
      ),
    );
  }
}

class _PromptTextDialog extends StatefulWidget {
  const _PromptTextDialog({
    required this.title,
    required this.initialValue,
    required this.labelText,
    required this.hintText,
    this.description,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.showRemoveButton = false,
  });

  final String title;
  final String initialValue;
  final String labelText;
  final String hintText;
  final String? description;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool showRemoveButton;

  @override
  State<_PromptTextDialog> createState() => _PromptTextDialogState();
}

class _PromptTextDialogState extends State<_PromptTextDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.description != null) ...[
                Text(
                  widget.description!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: palette.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextField(
                controller: _controller,
                autofocus: true,
                autocorrect: widget.autocorrect,
                enableSuggestions: widget.autocorrect,
                textCapitalization: widget.textCapitalization,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: widget.labelText,
                  hintText: widget.hintText,
                ),
                onSubmitted: (String value) => Navigator.of(context).pop(value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.showRemoveButton)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            style: TextButton.styleFrom(foregroundColor: palette.danger),
            child: Text(context.tr('Remove', 'Hapus')),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Cancel', 'Batal')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(context.tr('Save', 'Simpan')),
        ),
      ],
    );
  }
}
