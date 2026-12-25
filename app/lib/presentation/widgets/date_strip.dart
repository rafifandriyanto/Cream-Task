import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import 'tap_ripple.dart';

/// Seven-day horizontal date picker aligned to the week window of [selected].
class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime today = startOfDay(DateTime.now());
    final DateTime baseStart = addDays(today, -1);
    final int dayOffset = startOfDay(selected).difference(baseStart).inDays;
    final int weekShift = (dayOffset / 7).floor() * 7;
    final DateTime windowStart = addDays(baseStart, weekShift);
    final List<DateTime> days = List<DateTime>.generate(
      7,
      (int index) => addDays(windowStart, index),
    );

    // Grow with the system font scale so the three text lines never clip at
    // large accessibility sizes (Android allows up to 2x).
    final double fontScale = MediaQuery.textScalerOf(
      context,
    ).scale(1).clamp(1, 1.8);

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: SizedBox(
        height: 96 * fontScale + 10,
        child: ListView.separated(
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          scrollDirection: Axis.horizontal,
          itemCount: days.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
          itemBuilder: (BuildContext context, int index) {
            final DateTime day = days[index];
            final bool isSelected = isSameDay(day, selected);
            final bool isToday = isSameDay(day, today);

            return Semantics(
              button: true,
              selected: isSelected,
              label:
                  '${weekdayShort(day.weekday)} ${day.day} ${monthShort(day.month)}',
              child: AnimatedScale(
                scale: !reduceMotion && isSelected ? 1.03 : 1.0,
                duration: AppDurations.resolve(
                  context,
                  AppDurations.stateChange,
                ),
                curve: Curves.easeOutCubic,
                child: TapRipple(
                  onTap: () => onSelect(day),
                  borderRadius: AppRadii.lgAll,
                  child: AnimatedContainer(
                    duration: AppDurations.resolve(
                      context,
                      AppDurations.stateChange,
                    ),
                    curve: AppDurations.stateCurve,
                    width: 56 * fontScale,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: isSelected ? palette.primary : palette.surfaceCard,
                      borderRadius: AppRadii.lgAll,
                      border: Border.all(
                        color: isSelected
                            ? palette.primary
                            : (isToday
                                  ? palette.outlineCard
                                  : palette.outlineSubtle),
                        width: isToday && !isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekdayShort(day.weekday),
                          style: textTheme.labelSmall?.copyWith(
                            color: isSelected
                                ? palette.onPrimary
                                : palette.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${day.day}',
                          style: textTheme.titleLarge?.copyWith(
                            color: isSelected
                                ? palette.onPrimary
                                : palette.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          monthShort(day.month),
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: isSelected
                                ? palette.onPrimary
                                : palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
