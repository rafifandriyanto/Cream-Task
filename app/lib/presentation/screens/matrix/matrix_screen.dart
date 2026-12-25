import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/entities/eisenhower_quadrant.dart';
import '../../../domain/entities/recurrence_rule.dart';
import '../../../domain/entities/task_priority.dart';
import '../../providers/app_providers.dart';
import '../../widgets/cream_toast.dart';

/// Eisenhower matrix: open tasks split by importance (priority) and urgency
/// (due today or overdue). Works entirely off the loaded task stream.
class MatrixScreen extends ConsumerWidget {
  const MatrixScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    final Map<EisenhowerQuadrant, List<Task>> grouped = groupByQuadrant(
      allTasks,
      now: DateTime.now(),
    );
    final int openCount = grouped.values.fold<int>(
      0,
      (int total, List<Task> tasks) => total + tasks.length,
    );

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        title: Text(context.tr('Priority matrix', 'Matriks prioritas')),
        leading: IconButton(
          tooltip: context.tr('Back', 'Kembali'),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
          icon: Icon(Symbols.arrow_back, color: palette.onSurface),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            AppSpacing.section,
          ),
          children: [
            Text(
              openCount == 0
                  ? context.tr('No open tasks to sort.', 'Tidak ada tugas terbuka untuk diurutkan.')
                  : context.tr(
                      '$openCount open ${openCount == 1 ? 'task' : 'tasks'} sorted by importance and urgency.',
                      '$openCount tugas terbuka diurutkan berdasarkan penting dan mendesak.',
                    ),
              style: textTheme.bodyMedium?.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final EisenhowerQuadrant quadrant in EisenhowerQuadrant.values)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _QuadrantCard(
                  quadrant: quadrant,
                  tasks: grouped[quadrant]!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuadrantCard extends ConsumerStatefulWidget {
  const _QuadrantCard({required this.quadrant, required this.tasks});

  final EisenhowerQuadrant quadrant;
  final List<Task> tasks;

  @override
  ConsumerState<_QuadrantCard> createState() => _QuadrantCardState();
}

class _QuadrantCardState extends ConsumerState<_QuadrantCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final EisenhowerQuadrant quadrant = widget.quadrant;
    final List<Task> tasks = widget.tasks;
    final Color accent = switch (quadrant) {
      EisenhowerQuadrant.doFirst => palette.danger,
      EisenhowerQuadrant.schedule => palette.primary,
      EisenhowerQuadrant.delegate => palette.tagLavender,
      EisenhowerQuadrant.eliminate => palette.success,
    };

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            label: '${quadrant.title}, ${tasks.length}',
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quadrant.title,
                              style: textTheme.titleSmall?.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                            Text(
                              quadrant.hint,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${tasks.length}',
                        style: textTheme.titleSmall?.copyWith(
                          color: quadrant == EisenhowerQuadrant.delegate
                              ? palette.onTagLavender
                              : accent,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AnimatedRotation(
                        turns: _expanded ? 0 : -0.25,
                        duration: AppDurations.resolve(
                          context,
                          AppDurations.stateChange,
                        ),
                        child: Icon(
                          Symbols.expand_more,
                          size: 20,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: AppDurations.resolve(
              context,
              AppDurations.progressFill,
            ),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox.shrink()
                : tasks.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Text(
                      context.tr('Nothing here', 'Kosong'),
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final Task task in tasks)
                        _MatrixTaskRow(quadrant: quadrant, task: task),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _MatrixTaskRow extends ConsumerWidget {
  const _MatrixTaskRow({required this.quadrant, required this.task});

  final EisenhowerQuadrant quadrant;
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: () => context.push(AppRoutes.task(task.id)),
        onLongPress: () => _openTriageSheet(context, ref),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: context.tr(
                    'Mark ${task.title} as done',
                    'Tandai ${task.title} selesai',
                  ),
                  child: IconButton(
                    tooltip: context.tr('Mark as done', 'Tandai selesai'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(taskRepositoryProvider)
                          .setTaskCompleted(task.id, completed: true);
                      showTaskCompletionToast(
                        context,
                        title: task.title,
                        completed: true,
                        onUndo: () => ref
                            .read(taskRepositoryProvider)
                            .setTaskCompleted(task.id, completed: false),
                      );
                    },
                    icon: Icon(
                      Symbols.radio_button_unchecked,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        _dueLabel(task.dueDate, now),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: task.dueDate.isBefore(startOfDay(now))
                              ? palette.danger
                              : palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Quick actions', 'Aksi cepat'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => _openTriageSheet(context, ref),
                  icon: Icon(
                    Symbols.tune,
                    size: 18,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateTask(
    BuildContext context,
    WidgetRef ref, {
    DateTime? dueDate,
    TaskPriority? priority,
    required String feedback,
  }) async {
    await ref.read(taskRepositoryProvider).editTask(
          task.id,
          title: task.title,
          dueDate: dueDate ?? task.dueDate,
          description: task.description,
          priority: priority ?? TaskPriority.fromValue(task.priority),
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
    showCreamToast(context, message: feedback);
  }

  Future<void> _openTriageSheet(BuildContext context, WidgetRef ref) async {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TaskPriority currentPriority = TaskPriority.fromValue(task.priority);
    final DateTime today = startOfDay(DateTime.now());
    DateTime withTime(DateTime day) => DateTime(
      day.year,
      day.month,
      day.day,
      task.dueDate.hour,
      task.dueDate.minute,
    );

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surfaceCard,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              0,
              AppSpacing.pageMargin,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  context.tr('Priority', 'Prioritas'),
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final (TaskPriority p, String label) in [
                      (TaskPriority.high, context.tr('High', 'Tinggi')),
                      (TaskPriority.medium, context.tr('Medium', 'Sedang')),
                      (TaskPriority.low, context.tr('Low', 'Rendah')),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: currentPriority == p,
                        onSelected: (_) {
                          Navigator.of(sheetContext).pop();
                          _updateTask(
                            context,
                            ref,
                            priority: p,
                            feedback: context.tr(
                              'Priority set to $label',
                              'Prioritas diubah ke $label',
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  context.tr('Reschedule', 'Jadwalkan ulang'),
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final (String label, DateTime target) in [
                      (context.tr('Today', 'Hari ini'), withTime(today)),
                      (
                        context.tr('Tomorrow', 'Besok'),
                        withTime(addDays(today, 1)),
                      ),
                      (
                        context.tr('Next week', 'Minggu depan'),
                        withTime(addDays(today, 7)),
                      ),
                    ])
                      ActionChip(
                        avatar: Icon(
                          Symbols.event,
                          size: 16,
                          color: palette.onPrimarySoft,
                        ),
                        label: Text(label),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _updateTask(
                            context,
                            ref,
                            dueDate: target,
                            feedback: context.tr(
                              'Moved to $label',
                              'Dipindahkan ke $label',
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.task(task.id));
                  },
                  icon: const Icon(Symbols.open_in_new, size: 18),
                  label: Text(context.tr('Open details', 'Buka detail')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _dueLabel(DateTime due, DateTime now) {
    final DateTime today = startOfDay(now);
    final String time = formatTimeHm(due);
    if (due.isBefore(today)) {
      return AppLanguage.tr(
        'Overdue · ${due.day} ${monthShort(due.month)}, $time',
        'Terlambat · ${due.day} ${monthShort(due.month)}, $time',
      );
    }
    return '${formatShortDate(due, now: now)}, $time';
  }
}
