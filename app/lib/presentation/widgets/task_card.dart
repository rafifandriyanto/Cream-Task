import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/task_repository.dart';
import '../../domain/entities/task_priority.dart';
import '../providers/app_providers.dart';
import 'category_chip.dart';
import 'progress_ring.dart';

/// Task row used on Home, matching the Stitch 4 px priority-bar card.
class TaskCard extends ConsumerWidget {
  const TaskCard({
    super.key,
    required this.task,
    this.category,
    this.onTap,
    this.onToggleComplete,
  });

  final Task task;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onToggleComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Subtask> subtasks =
        ref.watch(subtasksProvider(task.id)).value ?? const <Subtask>[];
    final double progress = TaskRepository.progressFor(subtasks);
    final bool hasSubtasks = subtasks.isNotEmpty;
    final bool done = task.isCompleted;
    final Color priorityColor = _priorityColor(palette, task.priority);

    void toggle() {
      if (onToggleComplete != null) {
        onToggleComplete!();
        return;
      }
      ref
          .read(taskRepositoryProvider)
          .setTaskCompleted(task.id, completed: !done);
    }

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
            // The priority stripe is drawn as a positioned fill instead of
            // IntrinsicHeight (which costs an extra layout pass per card and
            // shows up as jank in long task lists).
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: done
                          ? priorityColor.withValues(alpha: 0.62)
                          : priorityColor,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                  ),
                ),
                Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: AppSpacing.md),
                  _CompletionButton(done: done, onToggle: toggle),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: done
                                ? palette.onSurface.withValues(alpha: 0.62)
                                : palette.onSurface,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: palette.onSurfaceVariant,
                          ),
                        ),
                        if (task.description != null &&
                            task.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            task.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: done
                                  ? palette.onSurfaceVariant.withValues(
                                      alpha: 0.62,
                                    )
                                  : palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _MetaChip(
                              icon: Symbols.schedule,
                              label: formatTimeHm(task.dueDate),
                            ),
                            if (category != null)
                              CategoryChip(category: category!),
                            if (task.recurrenceRule != 0)
                              _MetaChip(
                                icon: Symbols.repeat,
                                label: context.tr('Repeats', 'Berulang'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (hasSubtasks && !done) ...[
                    const SizedBox(width: AppSpacing.md),
                    ProgressRing(
                      progress: progress,
                      size: 48,
                      strokeWidth: 4.5,
                      color: palette.primary,
                      trackColor: palette.trackNeutral,
                      animate: false,
                      child: Text(
                        '${(progress * 100).round()}%',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ],
                ),
              ],
            ),
          ),
        ),
    );
  }

  static Color _priorityColor(AppPalette palette, int rawPriority) {
    return switch (TaskPriority.fromValue(rawPriority)) {
      TaskPriority.high => palette.danger,
      TaskPriority.medium => palette.primary,
      TaskPriority.low => palette.success,
    };
  }
}

class _CompletionButton extends StatelessWidget {
  const _CompletionButton({required this.done, required this.onToggle});

  final bool done;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Semantics(
      button: true,
      checked: done,
      label: done
          ? context.tr('Mark as not done', 'Tandai belum selesai')
          : context.tr('Mark as done', 'Tandai selesai'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: SizedBox(
          width: 48,
          height: 48,
          child: AnimatedContainer(
            duration: AppDurations.resolve(context, AppDurations.stateChange),
            curve: AppDurations.stateCurve,
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? palette.success : AppColors.transparent,
              border: Border.all(
                color: done ? palette.success : palette.outlineCard,
                width: 2,
              ),
            ),
            child: AnimatedSwitcher(
              duration: AppDurations.resolve(
                context,
                AppDurations.stateChange,
              ),
              transitionBuilder: (Widget child, Animation<double> animation) {
                final Animation<double> curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.72, end: 1).animate(curved),
                    child: child,
                  ),
                );
              },
              child: done
                  ? Icon(
                      Symbols.check,
                      key: const ValueKey<String>('done'),
                      size: 16,
                      color: palette.onSuccess,
                    )
                  : const SizedBox.shrink(
                      key: ValueKey<String>('not-done'),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: palette.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
