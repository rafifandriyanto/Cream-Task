import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Shared 3-slot bottom bar matching the Stitch Home and Settings designs.
class CreamBottomNav extends StatelessWidget {
  const CreamBottomNav({
    super.key,
    required this.activeIndex,
    required this.onHomeTap,
    required this.onAddTap,
    required this.onSettingsTap,
  });

  /// `0` when on Home, `2` when on Settings.
  final int activeIndex;
  final VoidCallback onHomeTap;
  final VoidCallback onAddTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.outlineSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavIconButton(
                icon: Symbols.home,
                label: 'Home',
                selected: activeIndex == 0,
                onTap: onHomeTap,
              ),
              Material(
                color: palette.primary,
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  onTap: onAddTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Symbols.add, size: 18, color: palette.onPrimary),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'New task',
                                style: textTheme.labelLarge?.copyWith(
                                  color: palette.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _NavIconButton(
                icon: Symbols.settings,
                label: 'Settings',
                selected: activeIndex == 2,
                onTap: onSettingsTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color foreground = selected
        ? palette.onPrimarySoft
        : palette.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.resolve(context, AppDurations.stateChange),
          curve: AppDurations.stateCurve,
          // Material 3 navigation destinations always carry a label; an
          // icon-only bar forces first-time users to guess.
          constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.primarySoft : AppColors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, fill: selected ? 1 : 0, size: 22, color: foreground),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: AppDurations.resolve(
                  context,
                  AppDurations.stateChange,
                ),
                curve: AppDurations.stateCurve,
                style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
