import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

/// Renders a user avatar from local `file://`, remote HTTP(S), or fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.photoUrl,
    this.displayName,
    this.email,
    this.fallbackIcon,
    this.fallbackFontSize = 32,
  });

  final String? photoUrl;
  final String? displayName;
  final String? email;
  final IconData? fallbackIcon;
  final double fallbackFontSize;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    Widget buildFallback() {
      if (fallbackIcon != null) {
        return Container(
          color: palette.primarySoft,
          alignment: Alignment.center,
          child: Icon(
            fallbackIcon,
            size: fallbackFontSize,
            color: palette.onPrimarySoft,
          ),
        );
      }
      final String candidate = (displayName?.trim().isNotEmpty ?? false)
          ? displayName!.trim()
          : (email ?? '').trim();
      final String initial = candidate.isEmpty
          ? '?'
          : String.fromCharCodes(candidate.runes.take(1)).toUpperCase();
      return Container(
        color: palette.primarySoft,
        alignment: Alignment.center,
        child: Text(
          initial,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: palette.onPrimarySoft,
            fontSize: fallbackFontSize,
          ),
        ),
      );
    }

    final String? url = photoUrl;
    if (url != null && url.isNotEmpty) {
      final Uri? uri = Uri.tryParse(url);
      if (uri != null && uri.scheme == 'file') {
        final File file = File(uri.toFilePath());
        if (file.existsSync()) {
          return Image.file(
            file,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => buildFallback(),
          );
        }
      }
      if (url.startsWith('https://') || url.startsWith('http://')) {
        return Image.network(
          url,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => buildFallback(),
        );
      }
    }
    return buildFallback();
  }
}

/// Circular avatar frame that paints its ring above the child. Drawing the
/// border as a foreground decoration keeps it visible over photos and solid
/// fallback fills, which would otherwise cover the left/top edge.
class UserAvatarFrame extends StatelessWidget {
  const UserAvatarFrame({
    super.key,
    required this.diameter,
    required this.borderWidth,
    required this.borderColor,
    required this.child,
    this.backgroundColor,
  });

  final double diameter;
  final double borderWidth;
  final Color borderColor;
  final Widget child;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// Shared sign-out confirmation dialog used by Profile and Settings.
Future<void> showLogoutConfirmDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppPalette palette = context.palette;
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text(context.tr('Log out?', 'Keluar dari akun?')),
        content: Text(
          context.tr(
            'Your tasks stay on this device. You can sign in again anytime.',
            'Tugasmu tetap tersimpan di perangkat ini. Kamu bisa masuk lagi kapan saja.',
          ),
        ),
        actions: [
          // Buttons get an explicit finite minimum width: the global button
          // theme uses Size.fromHeight (infinite width), which is invalid
          // inside a Row/OverflowBar and made this dialog fail to lay out.
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr('Cancel', 'Batal')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 48),
              backgroundColor: palette.danger,
              foregroundColor: palette.onDanger,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.tr('Log Out', 'Keluar')),
          ),
        ],
      );
    },
  );
  if (confirmed == true) {
    await ref.read(authControllerProvider.notifier).signOut();
  }
}
