import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/user_avatar.dart';
import 'login_screen.dart';

/// Halaman profil: foto, nama, email, edit nama, dan ganti foto.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AuthState auth = ref.watch(authControllerProvider);
    final AppUser? user = auth.user;

    if (user == null) {
      return const LoginScreen();
    }

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        title: Text(_Strings.title),
        actions: [
          if (auth.isLoading)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xl),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.sm,
          AppSpacing.pageMargin,
          AppSpacing.section,
        ),
        children: [
          _ProfileHeader(
            palette: palette,
            user: user,
            onPickPhoto: () => _pickPhoto(context, ref),
          ),
          const SizedBox(height: AppSpacing.section),
          _InfoCard(
            palette: palette,
            displayName: _displayName(user),
            email: user.email.isEmpty ? _Strings.noEmail : user.email,
          ),
          if (auth.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            _ErrorNotice(
              message: auth.errorMessage!,
              onDismiss: () =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
          ],
          const SizedBox(height: AppSpacing.section),
          FilledButton.icon(
            onPressed: auth.isLoading
                ? null
                : () => _showEditNameDialog(
                    context,
                    ref,
                    user.displayName ?? '',
                  ),
            icon: const Icon(Symbols.edit, size: 20),
            label: Text(_Strings.editName),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: auth.isLoading ? null : () => _pickPhoto(context, ref),
            icon: const Icon(Symbols.photo_camera, size: 20),
            label: Text(_Strings.changePhoto),
          ),
          const SizedBox(height: AppSpacing.section),
          Divider(color: palette.outlineSubtle),
          const SizedBox(height: AppSpacing.section),
          TextButton.icon(
            onPressed: auth.isLoading
                ? null
                : () => showLogoutConfirmDialog(context, ref),
            style: TextButton.styleFrom(foregroundColor: palette.danger),
            icon: Icon(Symbols.logout, size: 20, color: palette.danger),
            label: Text(
              _Strings.signOut,
              style: textTheme.titleMedium?.copyWith(color: palette.danger),
            ),
          ),
        ],
      ),
    );
  }

  static String _displayName(AppUser user) {
    final String? name = user.displayName?.trim();
    if (name == null || name.isEmpty) {
      return _Strings.noName;
    }
    return name;
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.palette,
    required this.user,
    required this.onPickPhoto,
  });

  final AppPalette palette;
  final AppUser user;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String displayName = ProfileScreen._displayName(user);

    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 112,
              height: 112,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.primarySoft,
                border: Border.all(color: palette.primary, width: 3),
              ),
              child: UserAvatar(
                photoUrl: user.photoURL,
                displayName: user.displayName,
                email: user.email,
                fallbackFontSize: 36,
              ),
            ),
            Material(
              color: palette.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPickPhoto,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(
                    Symbols.photo_camera,
                    size: 18,
                    color: palette.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          displayName,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            color: palette.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          user.email.isEmpty ? _Strings.noEmail : user.email,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.palette,
    required this.displayName,
    required this.email,
  });

  final AppPalette palette;
  final String displayName;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        children: [
          _InfoRow(
            palette: palette,
            icon: Symbols.person,
            label: _Strings.nameLabel,
            value: displayName,
          ),
          Divider(color: palette.outlineSubtle, height: AppSpacing.section),
          _InfoRow(
            palette: palette,
            icon: Symbols.mail,
            label: _Strings.emailLabel,
            value: email,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.palette,
    required this.icon,
    required this.label,
    required this.value,
  });

  final AppPalette palette;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: palette.onSurfaceVariant),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.dangerSoft,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: palette.danger),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Symbols.error, size: 18, color: palette.onDangerSoft),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: palette.onDangerSoft,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Symbols.close,
              size: 18,
              color: palette.onDangerSoft,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showEditNameDialog(
  BuildContext context,
  WidgetRef ref,
  String currentName,
) async {
  final String? result = await showDialog<String>(
    context: context,
    builder: (_) => _EditNameDialog(initialName: currentName),
  );
  if (result == null) {
    return;
  }

  final bool saved = await ref
      .read(authControllerProvider.notifier)
      .updateDisplayName(result);
  if (!context.mounted) {
    return;
  }
  _showSnackBar(
    context,
    saved
        ? _Strings.nameUpdated
        : ref.read(authControllerProvider).errorMessage ??
              _Strings.genericError,
  );
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_Strings.editNameTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: _Strings.nameLabel,
          hintText: _Strings.nameHint,
        ),
        onSubmitted: (String value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_Strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(_Strings.save),
        ),
      ],
    );
  }
}

Future<void> _pickPhoto(BuildContext context, WidgetRef ref) async {
  try {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) {
      return;
    }
    final bool saved = await ref
        .read(authControllerProvider.notifier)
        .updatePhoto(file.path);
    if (!context.mounted) {
      return;
    }
    _showSnackBar(
      context,
      saved
          ? _Strings.photoUpdated
          : ref.read(authControllerProvider).errorMessage ??
                _Strings.genericError,
    );
  } catch (_) {
    if (!context.mounted) {
      return;
    }
    _showSnackBar(context, _Strings.photoFailed);
  }
}

void _showSnackBar(BuildContext context, String message) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

abstract final class _Strings {
  const _Strings._();

  static String get title => AppLanguage.tr('Profile', 'Profil');
  static String get noName => AppLanguage.tr('CreamTask user', 'Pengguna CreamTask');
  static String get noEmail => AppLanguage.tr('No email', 'Tanpa email');
  static String get nameLabel => AppLanguage.tr('Display name', 'Nama tampilan');
  static String get emailLabel => AppLanguage.tr('Email', 'Email');
  static String get editName => AppLanguage.tr('Edit name', 'Edit nama');
  static String get editNameTitle =>
      AppLanguage.tr('Edit display name', 'Edit nama tampilan');
  static String get nameHint =>
      AppLanguage.tr('e.g. Sadia Rahman', 'mis. Sadia Rahman');
  static String get changePhoto =>
      AppLanguage.tr('Change photo', 'Ganti foto');
  static String get signOut => AppLanguage.tr('Log out', 'Keluar');
  static String get cancel => AppLanguage.tr('Cancel', 'Batal');
  static String get save => AppLanguage.tr('Save', 'Simpan');
  static String get nameUpdated =>
      AppLanguage.tr('Display name updated.', 'Nama tampilan diperbarui.');
  static String get photoUpdated =>
      AppLanguage.tr('Profile photo updated.', 'Foto profil diperbarui.');
  static String get photoFailed => AppLanguage.tr(
    'Could not open the selected photo.',
    'Tidak bisa membuka foto yang dipilih.',
  );
  static String get genericError => AppLanguage.tr(
    'Something went wrong. Please try again.',
    'Terjadi kesalahan. Silakan coba lagi.',
  );
}
