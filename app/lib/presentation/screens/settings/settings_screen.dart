import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/app_settings_service.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/user_avatar.dart';

/// App preferences, theme switch, notifications entry, and JSON export.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _exporting = false;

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
        _showSnackBar('Could not export tasks right now.');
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
        title: 'Your name',
        initialValue: currentName,
        labelText: 'Display name',
        hintText: 'e.g. Aisyah',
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
            ? 'Greeting reset to default.'
            : 'Greeting name updated.',
      );
    }
  }

  Future<void> _showGeminiApiKeyDialog(String currentKey) async {
    final String? result = await showDialog<String>(
      context: context,
      builder: (_) => _PromptTextDialog(
        title: 'Gemini API Key',
        description:
            'Paste a free Gemini API key from Google AI Studio '
            '(aistudio.google.com) to enable AI task parsing without '
            'Firebase setup.',
        initialValue: currentKey,
        labelText: 'API Key',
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
            ? 'Gemini API key removed. Using offline parser.'
            : 'Gemini AI enabled.',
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
        _showSnackBar('Profile picture updated.');
      }
    } on Object {
      if (mounted) {
        _showSnackBar('Could not update profile picture.');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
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
      ThemeMode.dark => 'Dark Mode',
      ThemeMode.light => 'Light Mode',
      ThemeMode.system => 'System (${isDark ? 'Dark' : 'Light'})',
    };

    final String resolvedName =
        (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (settings.localDisplayName.trim().isNotEmpty
              ? settings.localDisplayName.trim()
              : 'CreamTask User');
    final String aiSubtitle = settings.hasGeminiApiKey
        ? 'Gemini API Key active'
        : (firebaseConfigured
              ? 'Firebase AI active'
              : 'Offline parser · Tap to add API key');

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.xl,
            AppSpacing.pageMargin,
            AppSpacing.section,
          ),
          children: [
            Text(
              'Settings',
              style: textTheme.headlineMedium?.copyWith(
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.section),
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
                    title: 'Theme',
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
                    icon: Symbols.eco,
                    title: 'Habits',
                    subtitle: 'Daily check-ins and streaks',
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
                    title: 'Notifications',
                    subtitle: 'Daily reminders & streaks',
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
                    title: 'AI Assistant (Gemini)',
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
                    icon: Symbols.cloud_sync,
                    title: 'Sync Data',
                    subtitle: 'Coming in V2',
                    onTap: () => _showSnackBar(
                      'Cloud sync is coming in V2. Your tasks remain stored locally.',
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
                    title: 'Export Data',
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
                label: 'Log Out',
                color: palette.danger,
                onTap: () => showLogoutConfirmDialog(context, ref),
              )
            else if (firebaseConfigured)
              _ActionCardButton(
                icon: Symbols.login,
                label: 'Sign in with Google',
                color: palette.onPrimarySoft,
                onTap: () => context.push(AppRoutes.login),
              ),
          ],
        ),
      ),
      bottomNavigationBar: CreamBottomNav(
        activeIndex: 2,
        onHomeTap: () => context.go(AppRoutes.home),
        onAddTap: () => context.push(AppRoutes.taskNew),
        onSettingsTap: () {},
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
        ? (user!.email.isNotEmpty ? user!.email : 'Signed in')
        : (firebaseConfigured
              ? 'Tap to sign in'
              : 'Offline mode · Tap to edit name');
    final bool hasCustomName =
        user != null || displayName != 'CreamTask User';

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
                  Container(
                    width: 64,
                    height: 64,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.primarySoft,
                      border: Border.all(color: palette.primary, width: 2),
                    ),
                    child: UserAvatar(
                      photoUrl: (user?.photoURL != null &&
                              user!.photoURL!.isNotEmpty)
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
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Material(
      color: palette.surfaceCard,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lgAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.outlineCard),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: textTheme.titleMedium?.copyWith(color: color),
              ),
            ],
          ),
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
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
            child: const Text('Remove'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
