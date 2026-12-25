import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/entities/task_priority.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_timer_provider.dart';
import '../../widgets/animated_checkmark.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/interactive_focus_ring.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/task_card.dart';

/// Task detail with a checklist and a focus-mode header.
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId, this.heroTag});

  final String taskId;
  final String? heroTag;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final TextEditingController _newSubtask = TextEditingController();
  bool _focusMode = false;

  @override
  void dispose() {
    _newSubtask.dispose();
    super.dispose();
  }

  Future<void> _addSubtask() async {
    final String title = _newSubtask.text.trim();
    if (title.isEmpty) {
      return;
    }
    await ref
        .read(taskRepositoryProvider)
        .addSubtask(taskId: widget.taskId, title: title);
    _newSubtask.clear();
  }

  Future<void> _deleteTask(Task task) async {
    final AppPalette palette = context.palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(context.tr('Delete task?', 'Hapus tugas?')),
          content: Text(
            context.tr(
              'Delete "${task.title}" and all its subtasks?',
              'Hapus "${task.title}" dan semua subtugasnya?',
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
    if (confirmed != true || !mounted) {
      return;
    }
    await ref.read(taskRepositoryProvider).deleteTask(task.id);
    if (!mounted) {
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _toggleComplete(Task task) async {
    final bool next = !task.isCompleted;
    await ref
        .read(taskRepositoryProvider)
        .setTaskCompleted(widget.taskId, completed: next);
    if (!mounted || !next) {
      return;
    }
    final DateTime today = startOfDay(DateTime.now());
    if (!isSameDay(task.dueDate, today)) {
      return;
    }
    final List<Task> allTasks = await ref.read(taskRepositoryProvider).allTasks();
    final List<Task> todayTasks = allTasks
        .where((Task t) => isSameDay(t.dueDate, today))
        .toList();
    final bool allDone =
        todayTasks.isNotEmpty && todayTasks.every((Task t) => t.isCompleted);
    if (allDone && mounted && GoRouter.maybeOf(context) != null) {
      context.push(AppRoutes.review);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final AsyncValue<Task?> taskAsync = ref.watch(taskProvider(widget.taskId));
    final Task? task = taskAsync.value;
    final List<Subtask> subtasks =
        ref.watch(subtasksProvider(widget.taskId)).value ??
        const <Subtask>[];
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final Category? category = _categoryFor(task, categories);
    final double progress = task?.isCompleted == true
        ? 1
        : TaskRepository.progressFor(subtasks);

    if (taskAsync.isLoading && task == null) {
      return Scaffold(
        backgroundColor: palette.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (task == null) {
      return Scaffold(
        backgroundColor: palette.surface,
        appBar: AppBar(),
        body: Center(
          child: Text(
            context.tr('This task no longer exists.', 'Tugas ini sudah tidak ada.'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        backgroundColor: palette.surface,
        title: Text(
          _focusMode
              ? context.tr('Focus', 'Fokus')
              : context.tr('Task Detail', 'Detail tugas'),
        ),
        actions: [
          IconButton(
            tooltip: _focusMode
                ? context.tr('Exit focus', 'Keluar fokus')
                : context.tr('Focus mode', 'Mode fokus'),
            onPressed: () => setState(() => _focusMode = !_focusMode),
            icon: Icon(
              _focusMode
                  ? Symbols.center_focus_weak
                  : Symbols.center_focus_strong,
              color: palette.onSurfaceVariant,
            ),
          ),
          IconButton(
            tooltip: context.tr('Edit task', 'Edit tugas'),
            onPressed: () => context.push(AppRoutes.taskNew, extra: task),
            icon: Icon(Symbols.edit, color: palette.onSurfaceVariant),
          ),
          IconButton(
            tooltip: context.tr('Delete task', 'Hapus tugas'),
            onPressed: () => _deleteTask(task),
            icon: Icon(Symbols.delete, color: palette.danger),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.sm,
          AppSpacing.pageMargin,
          AppSpacing.section,
        ),
        children: [
          _HeaderCard(
            task: task,
            category: category,
            progress: progress,
            focusMode: _focusMode,
            heroTag: widget.heroTag,
            done: subtasks.where((Subtask s) => s.isCompleted).length,
            total: subtasks.length,
          ),
          const SizedBox(height: AppSpacing.section),
          Row(
            children: [
              Text(
                context.tr('Subtasks', 'Subtugas'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: palette.onSurface,
                ),
              ),
              const Spacer(),
              if (subtasks.isNotEmpty)
                Text(
                  '${subtasks.where((Subtask s) => s.isCompleted).length}'
                  ' / ${subtasks.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (subtasks.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                context.tr(
                  'Break this task into smaller steps.',
                  'Pecah tugas ini jadi langkah kecil.',
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            )
          else
            RepaintBoundary(
              child: Column(
                children: [
                  for (final Subtask subtask in subtasks)
                    _SubtaskRow(
                      subtask: subtask,
                      onToggle: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(taskRepositoryProvider)
                            .setSubtaskCompleted(
                              subtask.id,
                              completed: !subtask.isCompleted,
                            );
                      },
                      onDelete: () => ref
                          .read(taskRepositoryProvider)
                          .deleteSubtask(subtask.id),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newSubtask,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addSubtask(),
                  decoration: InputDecoration(
                    hintText: context.tr('Add a subtask', 'Tambah subtugas'),
                    prefixIcon: Icon(Symbols.add_task),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                onPressed: _addSubtask,
                icon: const Icon(Symbols.add),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          FilledButton.icon(
            onPressed: () => _toggleComplete(task),
            icon: Icon(
              task.isCompleted ? Symbols.undo : Symbols.check_circle,
            ),
            label: Text(
              task.isCompleted
                  ? context.tr('Mark as not done', 'Tandai belum selesai')
                  : context.tr('Mark as done', 'Tandai selesai'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.taskNew, extra: task),
            icon: const Icon(Symbols.edit),
            label: Text(context.tr('Edit task', 'Edit tugas')),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () {
              ref.read(focusTimerProvider.notifier).startForTask(task.id);
              showFocusSessionSheet(context);
            },
            icon: const Icon(Symbols.timer),
            label: Text(context.tr('Focus on this task', 'Fokus pada tugas ini')),
          ),
        ],
      ),
    );
  }

  static Category? _categoryFor(Task? task, List<Category> categories) {
    final String? id = task?.categoryId;
    if (id == null) {
      return null;
    }
    for (final Category category in categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }
}

class _HeaderCard extends ConsumerWidget {
  const _HeaderCard({
    required this.task,
    required this.category,
    required this.progress,
    required this.focusMode,
    required this.done,
    required this.total,
    this.heroTag,
  });

  final Task task;
  final Category? category;
  final double progress;
  final bool focusMode;
  final int done;
  final int total;
  final String? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FocusTimerState focus = ref.watch(focusTimerProvider);
    final bool focusingThisTask = focus.activeTaskId == task.id;
    final TaskPriority priority = TaskPriority.fromValue(task.priority);
    final Color priorityColor = switch (priority) {
      TaskPriority.high => palette.danger,
      TaskPriority.medium => palette.primary,
      TaskPriority.low => palette.success,
    };

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget card = Material(
      color: palette.surfaceCard,
      borderRadius: AppRadii.xlAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: AppRadii.xlAll,
          border: Border.all(color: palette.outlineCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (focusMode) ...[
              Center(
                child: ProgressRing(
                  progress: progress,
                  size: 160,
                  strokeWidth: 12,
                  color: palette.primary,
                  trackColor: palette.trackNeutral,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(progress * 100).round()}%',
                        style: AppTypography.headlineLg.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        context.tr('complete', 'selesai'),
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    if (focusingThisTask) {
                      ref.read(focusTimerProvider.notifier).toggle();
                    } else {
                      ref
                          .read(focusTimerProvider.notifier)
                          .startForTask(task.id);
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(160, 48),
                    backgroundColor: palette.primarySoft,
                    foregroundColor: palette.onPrimarySoft,
                  ),
                  icon: Icon(
                    focusingThisTask && focus.running
                        ? Symbols.pause
                        : Symbols.play_arrow,
                    size: 18,
                  ),
                  label: Text(
                    focusingThisTask
                        ? '${focus.running ? context.tr('Pause', 'Jeda') : context.tr('Resume', 'Lanjut')} · ${focus.formatted}'
                        : context.tr('Start focus', 'Mulai fokus'),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: textTheme.headlineSmall?.copyWith(
                      color: palette.onSurface,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                  child: Text(
                    priority.name[0].toUpperCase() + priority.name.substring(1),
                    style: textTheme.labelSmall?.copyWith(
                      color: priorityColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (task.description != null && task.description!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                task.description!,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Info(
                  icon: Symbols.calendar_month,
                  label: formatShortDate(task.dueDate),
                ),
                _Info(
                  icon: Symbols.schedule,
                  label: formatTimeHm(task.dueDate),
                ),
                if (category != null) CategoryChip(category: category!),
                if (total > 0 && !focusMode)
                  _Info(
                    icon: Symbols.checklist,
                    label: context.tr(
                      '$done/$total subtasks',
                      '$done/$total subtugas',
                    ),
                  ),
              ],
            ),
            if (!focusMode && total > 0) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: progress, end: progress),
                  duration: AppDurations.resolve(
                    context,
                    AppDurations.progressFill,
                  ),
                  curve: AppDurations.progressCurve,
                  builder: (BuildContext context, double value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: palette.trackNeutral,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        palette.primary,
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return HeroMode(
      enabled: !reduceMotion,
      child: Hero(
        tag: heroTag ?? 'task-hero-home-${task.id}',
        flightShuttleBuilder: taskCardHeroShuttle,
        child: card,
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: palette.onSurfaceVariant),
        const SizedBox(width: 4),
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

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({
    required this.subtask,
    required this.onToggle,
    required this.onDelete,
  });

  final Subtask subtask;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: AppRadii.mdAll,
          border: Border.all(color: palette.outlineSubtle),
        ),
        child: AnimatedOpacity(
          opacity: subtask.isCompleted ? 0.68 : 1.0,
          duration: AppDurations.resolve(context, AppDurations.stateChange),
          curve: AppDurations.stateCurve,
          child: Row(
            children: [
              CheckmarkToggleBadge(
                checked: subtask.isCompleted,
                roundedSquare: true,
                boxSize: 22,
                onToggle: onToggle,
                semanticLabel: subtask.isCompleted
                    ? context.tr(
                        'Mark "${subtask.title}" not done',
                        'Tandai "${subtask.title}" belum selesai',
                      )
                    : context.tr(
                        'Mark "${subtask.title}" done',
                        'Tandai "${subtask.title}" selesai',
                      ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  subtask.title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.onSurface,
                    decoration: subtask.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: palette.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Symbols.delete,
                  size: 18,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
