import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/stats_snapshot.dart';

/// Compact level + XP pill shown in the Home header.
class XpBadge extends StatelessWidget {
  const XpBadge({super.key, required this.stats, this.onTap});

  final StatsSnapshot stats;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double progress = stats.xpIntoLevel / 500;

    return Material(
      color: palette.primarySoft,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Symbols.bolt, size: 18, color: palette.onPrimarySoft),
              const SizedBox(width: AppSpacing.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lv ${stats.level}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    width: 40,
                    height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor: palette.surfaceCard,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.primary,
                        ),
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${stats.totalXp} XP',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.onPrimarySoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
