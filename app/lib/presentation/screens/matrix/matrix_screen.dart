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
import '../../providers/app_providers.dart';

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

class _QuadrantCard extends ConsumerWidget {
  const _QuadrantCard({required this.quadrant, required this.tasks});

  final EisenhowerQuadrant quadrant;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color accent = switch (quadrant) {
      EisenhowerQuadrant.doFirst => palette.danger,
      EisenhowerQuadrant.schedule => palette.primary,
      EisenhowerQuadrant.delegate => palette.tagLavender,
      EisenhowerQuadrant.eliminate => palette.success,
    };

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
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
                  style: textTheme.titleSmall?.copyWith(color: accent),
                ),
              ],
            ),
          ),
          if (tasks.isEmpty)
            Padding(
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
          else
            for (final Task task in tasks)
              _MatrixTaskRow(quadrant: quadrant, task: task),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.md,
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
                    onPressed: () => ref
                        .read(taskRepositoryProvider)
                        .setTaskCompleted(task.id, completed: true),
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
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Symbols.chevron_right,
                  size: 18,
                  color: palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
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
