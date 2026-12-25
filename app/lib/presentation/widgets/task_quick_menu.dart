import 'dart:math' as math;

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/entities/task_priority.dart';

/// Quick actions surfaced on long-pressing a task card (`open-ui 1007910161`).
enum TaskQuickAction { priority, tomorrow, focus, delete }

/// Opens an anchored, warm-cream quick-action menu near [anchorRect] with a
/// tight GPU stagger that respects system Reduced Motion.
Future<TaskQuickAction?> showTaskQuickMenu({
  required BuildContext context,
  required Rect anchorRect,
  required Task task,
}) {
  final AppPalette palette = context.palette;
  final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context, rootNavigator: true).push<TaskQuickAction>(
    _TaskQuickMenuRoute(
      anchorRect: anchorRect,
      task: task,
      barrierColor: palette.scrim.withValues(alpha: 0.42),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      reduceMotion: reduceMotion,
    ),
  );
}

class _TaskQuickMenuRoute extends PopupRoute<TaskQuickAction> {
  _TaskQuickMenuRoute({
    required this.anchorRect,
    required this.task,
    required this.barrierColor,
    required this.barrierLabel,
    required this.reduceMotion,
  });

  final Rect anchorRect;
  final Task task;
  @override
  final Color barrierColor;
  @override
  final String barrierLabel;
  final bool reduceMotion;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 140);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    const double margin = AppSpacing.pageMargin;
    final double menuWidth = math.min(
      348.0,
      math.max(240.0, screenSize.width - margin * 2),
    );
    final double left = (anchorRect.center.dx - menuWidth / 2).clamp(
      margin,
      math.max(margin, screenSize.width - margin - menuWidth),
    );

    const double estimatedHeight = 148.0;
    final double roomBelow =
        screenSize.height - safe.bottom - AppSpacing.sm - (anchorRect.bottom + 8);
    final bool placeBelow =
        roomBelow >= estimatedHeight || anchorRect.top < screenSize.height * 0.42;

    final double? top = placeBelow
        ? (anchorRect.bottom + 8).clamp(
            safe.top + AppSpacing.sm,
            math.max(
              safe.top + AppSpacing.sm,
              screenSize.height - safe.bottom - estimatedHeight,
            ),
          )
        : null;
    final double? bottom = placeBelow
        ? null
        : (screenSize.height - anchorRect.top + 8).clamp(
            safe.bottom + AppSpacing.sm,
            math.max(
              safe.bottom + AppSpacing.sm,
              screenSize.height - safe.top - estimatedHeight,
            ),
          );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned(
            top: top,
            bottom: bottom,
            left: left,
            width: menuWidth,
            child: _QuickMenuSurface(
              task: task,
              animation: animation,
              placeBelow: placeBelow,
              reduceMotion: reduceMotion,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMenuSurface extends StatelessWidget {
  const _QuickMenuSurface({
    required this.task,
    required this.animation,
    required this.placeBelow,
    required this.reduceMotion,
  });

  final Task task;
  final Animation<double> animation;
  final bool placeBelow;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isHigh =
        TaskPriority.fromValue(task.priority) == TaskPriority.high;
    final DateTime tomorrow = addDays(startOfDay(DateTime.now()), 1);
    final bool alreadyTomorrow = isSameDay(task.dueDate, tomorrow);

    final List<_QuickActionSpec> actions = <_QuickActionSpec>[
      _QuickActionSpec(
        action: TaskQuickAction.priority,
        icon: Symbols.flag,
        label: isHigh
            ? context.tr('Normal', 'Sedang')
            : context.tr('High prio', 'Prioritas'),
        tint: isHigh ? palette.onPrimarySoft : palette.danger,
        badgeColor: isHigh ? palette.primarySoft : palette.dangerSoft,
      ),
      _QuickActionSpec(
        action: TaskQuickAction.tomorrow,
        icon: Symbols.event,
        label: alreadyTomorrow
            ? context.tr('Next week', 'Minggu dpn')
            : context.tr('Tomorrow', 'Besok'),
        tint: palette.onPrimarySoft,
        badgeColor: palette.primarySoft,
      ),
      _QuickActionSpec(
        action: TaskQuickAction.focus,
        icon: Symbols.timer,
        label: context.tr('Focus', 'Fokus'),
        tint: palette.onSuccessSoft,
        badgeColor: palette.successSoft,
      ),
      _QuickActionSpec(
        action: TaskQuickAction.delete,
        icon: Symbols.delete,
        label: context.tr('Delete', 'Hapus'),
        tint: palette.onDangerSoft,
        badgeColor: palette.dangerSoft,
      ),
    ];

    final Animation<double> curve = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.16, 1, 0.3, 1),
      reverseCurve: Curves.easeInCubic,
    );

    final Widget card = RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: AppRadii.xlAll,
          border: Border.all(color: palette.outlineCard),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatTimeHm(task.dueDate),
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.onSurfaceVariant,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (int i = 0; i < actions.length; i++)
                    Expanded(
                      child: _StaggeredActionButton(
                        spec: actions[i],
                        index: i,
                        animation: animation,
                        placeBelow: placeBelow,
                        reduceMotion: reduceMotion,
                        onTap: () => Navigator.of(context).pop(actions[i].action),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (reduceMotion) {
      return card;
    }

    return FadeTransition(
      opacity: curve,
      child: ScaleTransition(
        alignment: placeBelow ? Alignment.topCenter : Alignment.bottomCenter,
        scale: Tween<double>(begin: 0.90, end: 1.0).animate(curve),
        child: card,
      ),
    );
  }
}

class _QuickActionSpec {
  const _QuickActionSpec({
    required this.action,
    required this.icon,
    required this.label,
    required this.tint,
    required this.badgeColor,
  });

  final TaskQuickAction action;
  final IconData icon;
  final String label;
  final Color tint;
  final Color badgeColor;
}

class _StaggeredActionButton extends StatelessWidget {
  const _StaggeredActionButton({
    required this.spec,
    required this.index,
    required this.animation,
    required this.placeBelow,
    required this.reduceMotion,
    required this.onTap,
  });

  final _QuickActionSpec spec;
  final int index;
  final Animation<double> animation;
  final bool placeBelow;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final Widget button = Semantics(
      button: true,
      label: spec.label,
      child: InkWell(
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: spec.badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(spec.icon, size: 19, color: spec.tint),
                ),
                const SizedBox(height: AppSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    spec.label,
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) {
      return button;
    }

    final double start = (index * 0.08).clamp(0.0, 0.5);
    final double end = (0.56 + index * 0.11).clamp(0.1, 1.0);
    final Animation<double> step = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
      reverseCurve: Curves.easeInCubic,
    );

    return FadeTransition(
      opacity: step,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, placeBelow ? -0.14 : 0.14),
          end: Offset.zero,
        ).animate(step),
        child: button,
      ),
    );
  }
}
