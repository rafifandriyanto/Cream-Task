import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/task_repository.dart';
import '../../domain/entities/recurrence_rule.dart';
import '../../domain/entities/task_priority.dart';
import '../providers/app_providers.dart';
import '../providers/focus_timer_provider.dart';
import 'animated_checkmark.dart';
import 'category_chip.dart';
import 'cream_toast.dart';
import 'interactive_focus_ring.dart';
import 'progress_ring.dart';
import 'task_quick_menu.dart';

/// Shared Hero shuttle builder morphing a [TaskCard] into its detail header
/// without overflowing mid-flight when source and target heights differ.
Widget taskCardHeroShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection flightDirection,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final AppPalette palette = flightContext.palette;
  final Widget fromChild = (fromHeroContext.widget as Hero).child;
  final Widget toChild = (toHeroContext.widget as Hero).child;
  final Animation<double> curved = CurvedAnimation(
    parent: animation,
    curve: const Cubic(0.2, 0, 0, 1),
  );

  return Material(
    type: MaterialType.transparency,
    child: AnimatedBuilder(
      animation: curved,
      builder: (BuildContext context, _) {
        final double t = curved.value;
        final BorderRadius radius = BorderRadius.lerp(
          AppRadii.lgAll,
          AppRadii.xlAll,
          t,
        )!;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: radius,
            border: Border.all(color: palette.outlineCard),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Opacity(
                    opacity: (1 - t * 2.2).clamp(0.0, 1.0),
                    child: fromChild,
                  ),
                ),
                OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Opacity(
                    opacity: ((t - 0.15) / 0.85).clamp(0.0, 1.0),
                    child: toChild,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Task row used on Home, matching the Stitch 4 px priority-bar card.
class TaskCard extends ConsumerWidget {
  const TaskCard({
    super.key,
    required this.task,
    this.category,
    this.heroTag,
    this.enableQuickMenu = true,
    this.onTap,
    this.onToggleComplete,
  });

  final Task task;
  final Category? category;
  final String? heroTag;
  final bool enableQuickMenu;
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

    final Widget card = Material(
      color: palette.surfaceCard,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        onTap: onTap,
        onLongPress: enableQuickMenu ? () => _openQuickMenu(context, ref) : null,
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
              AnimatedOpacity(
                opacity: done ? 0.72 : 1.0,
                duration: AppDurations.resolve(
                  context,
                  AppDurations.stateChange,
                ),
                curve: AppDurations.stateCurve,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(width: AppSpacing.md),
                    CheckmarkToggleBadge(
                      checked: done,
                      onToggle: toggle,
                      semanticLabel: done
                          ? context.tr('Mark as not done', 'Tandai belum selesai')
                          : context.tr('Mark as done', 'Tandai selesai'),
                    ),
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
              ),
            ],
          ),
        ),
      ),
    );

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: heroTag == null
          ? card
          : HeroMode(
              enabled: !reduceMotion,
              child: Hero(
                tag: heroTag!,
                flightShuttleBuilder: taskCardHeroShuttle,
                child: card,
              ),
            ),
    );
  }

  Future<void> _openQuickMenu(BuildContext context, WidgetRef ref) async {
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) {
      return;
    }
    HapticFeedback.mediumImpact();
    final Rect anchorRect =
        renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final TaskRepository repo = ref.read(taskRepositoryProvider);
    final FocusTimerNotifier focusNotifier =
        ref.read(focusTimerProvider.notifier);

    final TaskQuickAction? action = await showTaskQuickMenu(
      context: context,
      anchorRect: anchorRect,
      task: task,
    );
    if (!context.mounted || action == null) {
      return;
    }

    switch (action) {
      case TaskQuickAction.priority:
        final TaskPriority current = TaskPriority.fromValue(task.priority);
        final TaskPriority next = current == TaskPriority.high
            ? TaskPriority.medium
            : TaskPriority.high;
        await repo.editTask(
          task.id,
          title: task.title,
          dueDate: task.dueDate,
          description: task.description,
          priority: next,
          categoryId: task.categoryId,
          recurrence: RecurrenceRule.fromValue(task.recurrenceRule),
          recurrenceDays: task.recurrenceDays,
          recurrenceMonthDay: task.recurrenceMonthDay,
          reminderOffsetMinutes: task.reminderOffsetMinutes,
          labels: task.labels,
        );
        if (!context.mounted) {
          return;
        }
        final String label = next == TaskPriority.high
            ? context.tr('High', 'Tinggi')
            : context.tr('Normal', 'Sedang');
        showCreamToast(
          context,
          message: context.tr(
            'Priority set to $label',
            'Prioritas diubah ke $label',
          ),
        );
      case TaskQuickAction.tomorrow:
        final DateTime today = startOfDay(DateTime.now());
        final DateTime tomorrow = addDays(today, 1);
        final DateTime targetDay = isSameDay(task.dueDate, tomorrow)
            ? addDays(today, 7)
            : tomorrow;
        final DateTime nextDue = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          task.dueDate.hour,
          task.dueDate.minute,
        );
        await repo.editTask(
          task.id,
          title: task.title,
          dueDate: nextDue,
          description: task.description,
          priority: TaskPriority.fromValue(task.priority),
          categoryId: task.categoryId,
          recurrence: RecurrenceRule.fromValue(task.recurrenceRule),
          recurrenceDays: task.recurrenceDays,
          recurrenceMonthDay: task.recurrenceMonthDay,
          reminderOffsetMinutes: task.reminderOffsetMinutes,
          labels: task.labels,
        );
        if (!context.mounted) {
          return;
        }
        final String whenLabel = isSameDay(targetDay, tomorrow)
            ? context.tr('Tomorrow', 'Besok')
            : context.tr('Next week', 'Minggu depan');
        showCreamToast(
          context,
          message: context.tr(
            'Moved to $whenLabel',
            'Dipindahkan ke $whenLabel',
          ),
        );
      case TaskQuickAction.focus:
        focusNotifier.startForTask(task.id);
        await showFocusSessionSheet(context);
      case TaskQuickAction.delete:
        final AppPalette palette = context.palette;
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: Text(context.tr('Delete task?', 'Hapus tugas?')),
              content: Text(
                context.tr(
                  'Delete "${task.title}"?',
                  'Hapus "${task.title}"?',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.tr('Cancel', 'Batal')),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.danger,
                    foregroundColor: palette.onDanger,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(context.tr('Delete', 'Hapus')),
                ),
              ],
            );
          },
        );
        if (confirmed == true && context.mounted) {
          await repo.deleteTask(task.id);
          if (context.mounted) {
            showCreamToast(
              context,
              message: context.tr(
                'Deleted "${task.title}"',
                'Tugas "${task.title}" dihapus',
              ),
            );
          }
        }
    }
  }

  static Color _priorityColor(AppPalette palette, int rawPriority) {
    return switch (TaskPriority.fromValue(rawPriority)) {
      TaskPriority.high => palette.danger,
      TaskPriority.medium => palette.primary,
      TaskPriority.low => palette.success,
    };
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
