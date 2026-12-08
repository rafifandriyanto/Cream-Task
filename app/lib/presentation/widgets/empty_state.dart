import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Friendly placeholder shown when a list has no items.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.title,
    this.message,
    this.icon = Symbols.task_alt,
    this.action,
  });

  final String? title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.section * 2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: palette.outlineCard),
            ),
            child: _EmptyStateIcon(
              icon: icon,
              color: palette.onPrimarySoft,
              reduceMotion: MediaQuery.disableAnimationsOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title ??
                context.tr('Nothing here yet', 'Belum ada tugas'),
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message ??
                context.tr(
                  'Add your first task and it will show up here.',
                  'Tambahkan tugas pertama, nanti muncul di sini.',
                ),
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}

class _EmptyStateIcon extends StatelessWidget {
  const _EmptyStateIcon({
    required this.icon,
    required this.color,
    required this.reduceMotion,
  });

  final IconData icon;
  final Color color;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) {
      return Icon(icon, size: 34, color: color);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(
            scale: 0.92 + (0.08 * value),
            child: child,
          ),
        );
      },
      child: Icon(icon, size: 34, color: color),
    );
  }
}
