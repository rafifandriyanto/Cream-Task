import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/hex_color.dart';
import '../../../data/database/app_database.dart';
import '../../../data/services/app_settings_service.dart';
import '../../../domain/entities/stats_snapshot.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_timer_provider.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/cream_toast.dart';
import '../../widgets/feature_discovery.dart';
import '../../widgets/interactive_focus_ring.dart';
import '../../widgets/progress_ring.dart';

/// Weekly progress review: completion, seven-day activity, category balance,
/// and overdue carry-over. Replaces the old XP/trophy celebration screen.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  bool _rescheduling = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _rescheduleOverdue(DateTime targetDay) async {
    if (_rescheduling) {
      return;
    }
    final List<Task> tasks = ref.read(allTasksProvider).value ?? const <Task>[];
    final DateTime today = startOfDay(DateTime.now());
    final int count = tasks
        .where((Task task) => !task.isCompleted && task.dueDate.isBefore(today))
        .length;
    if (count == 0) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            context.tr('Move overdue tasks?', 'Pindahkan tugas terlambat?'),
          ),
          content: Text(
            context.tr(
              'Move $count overdue ${count == 1 ? 'task' : 'tasks'} to '
                  '${formatShortDate(targetDay)}?',
              'Pindahkan $count tugas yang terlambat ke '
                  '${formatShortDate(targetDay)}?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('Cancel', 'Batal')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.tr('Move', 'Pindahkan')),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _rescheduling = true);
    try {
      final int moved = await ref
          .read(taskRepositoryProvider)
          .rescheduleOverdue(targetDay: targetDay);
      if (!mounted) {
        return;
      }
      showCreamToast(
        context,
        message: context.tr(
          'Moved $moved overdue ${moved == 1 ? 'task' : 'tasks'} to '
              '${formatShortDate(targetDay)}.',
          '$moved tugas yang lewat dipindahkan ke ${formatShortDate(targetDay)}.',
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _rescheduling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Animation<double> entrance = MediaQuery.disableAnimationsOf(context)
        ? const AlwaysStoppedAnimation<double>(1)
        : _entrance;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final StatsSnapshot stats =
        ref.watch(statsProvider).value ??
        const StatsSnapshot(totalCompleted: 0, streak: 0);
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final FocusTimerState focus = ref.watch(focusTimerProvider);
    final DateTime now = DateTime.now();
    final DateTime today = startOfDay(now);
    final String todayEnergy = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.energyForDate(today)),
    );
    final List<DateTime> days = List<DateTime>.generate(
      7,
      (int index) => addDays(today, index - 6),
    );
    final DateTime weekStart = days.first;
    final DateTime weekEndExclusive = addDays(today, 1);

    final List<Task> dueThisWeek = allTasks
        .where(
          (Task task) =>
              !task.dueDate.isBefore(weekStart) &&
              task.dueDate.isBefore(weekEndExclusive),
        )
        .toList();
    final List<Task> completedThisWeek = allTasks
        .where(
          (Task task) =>
              task.isCompleted &&
              task.completedAt != null &&
              !task.completedAt!.isBefore(weekStart) &&
              task.completedAt!.isBefore(weekEndExclusive),
        )
        .toList();
    final int dueDone = dueThisWeek
        .where((Task task) => task.isCompleted)
        .length;
    final double completion = dueThisWeek.isEmpty
        ? 0
        : (dueDone / dueThisWeek.length).clamp(0.0, 1.0);

    final Map<String, int> categoryCounts = <String, int>{};
    for (final Task task in completedThisWeek) {
      final String key = task.categoryId ?? '';
      categoryCounts[key] = (categoryCounts[key] ?? 0) + 1;
    }
    final List<_CategorySlice> slices = <_CategorySlice>[
      for (final MapEntry<String, int> entry in categoryCounts.entries)
        _CategorySlice(
          name: _categoryName(entry.key, categories),
          count: entry.value,
          color: _categoryAccent(
            colorFromHex(_categoryColor(entry.key, categories)) ??
                palette.primary,
          ),
        ),
    ]..sort((_CategorySlice a, _CategorySlice b) => b.count.compareTo(a.count));

    final List<Task> overdue =
        allTasks
            .where(
              (Task task) => !task.isCompleted && task.dueDate.isBefore(today),
            )
            .toList()
          ..sort((Task a, Task b) => a.dueDate.compareTo(b.dueDate));

    final List<FocusSession> focusSessions =
        ref.watch(focusSessionsProvider).value ?? const <FocusSession>[];
    final List<FocusSession> focusThisWeek = focusSessions
        .where(
          (FocusSession session) =>
              !session.startedAt.isBefore(weekStart) &&
              session.startedAt.isBefore(weekEndExclusive),
        )
        .toList();
    final int focusSessionCount = focusThisWeek.length;
    final int focusSecondCount = focusThisWeek.fold<int>(
      0,
      (int total, FocusSession session) => total + session.durationSeconds,
    );
    final int focusMinuteCount = (focusSecondCount / 60).round();
    final Map<String, int> focusMinutesByTask = <String, int>{};
    for (final FocusSession session in focusThisWeek) {
      final String? taskId = session.taskId;
      if (taskId == null) {
        continue;
      }
      focusMinutesByTask[taskId] =
          (focusMinutesByTask[taskId] ?? 0) + session.durationSeconds;
    }
    final List<_FocusTaskTotal> focusTaskTotals =
        <_FocusTaskTotal>[
          for (final MapEntry<String, int> entry in focusMinutesByTask.entries)
            for (final Task task in allTasks)
              if (task.id == entry.key)
                _FocusTaskTotal(
                  title: task.title,
                  minutes: (entry.value / 60).ceil(),
                ),
        ]..sort(
          (_FocusTaskTotal a, _FocusTaskTotal b) =>
              b.minutes.compareTo(a.minutes),
        );

    final bool isEmpty =
        dueThisWeek.isEmpty && completedThisWeek.isEmpty && overdue.isEmpty;

    final bool canPop = GoRouter.maybeOf(context)?.canPop() ?? false;
    return Scaffold(
      backgroundColor: palette.surface,
      extendBody: true,
      bottomNavigationBar: const CreamBottomNav(activeIndex: 3),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  if (canPop)
                    IconButton(
                      tooltip: context.tr('Back', 'Kembali'),
                      onPressed: () => context.pop(),
                      icon: Icon(Symbols.chevron_left, color: palette.onSurface),
                    )
                  else
                    const SizedBox(width: 48),
                  Expanded(
                    child: Text(
                      context.tr('Weekly review', 'Tinjauan mingguan'),
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                  AppSpacing.pageMargin,
                  CreamBottomNav.scrollClearance,
                ),
                children: [
                  _Reveal(
                    animation: entrance,
                    start: 0,
                    end: 0.55,
                    child: _SummaryCard(
                      completion: completion,
                      dueDone: dueDone,
                      dueTotal: dueThisWeek.length,
                      streak: stats.streak,
                      totalCompleted: stats.totalCompleted,
                      weekStart: weekStart,
                      weekEnd: today,
                      onShareRecap: () => _showRecapCardSheet(
                        context,
                        completion: completion,
                        dueDone: dueDone,
                        dueTotal: dueThisWeek.length,
                        streak: stats.streak,
                        focusMinutes: focusMinuteCount,
                        topCategory: slices.isEmpty ? null : slices.first.name,
                        energyLevel: todayEnergy,
                        weekStart: weekStart,
                        weekEnd: today,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _Reveal(
                    animation: entrance,
                    start: 0.12,
                    end: 0.7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionTitle(
                          title: context.tr('Last 7 days', '7 hari terakhir'),
                          caption: context.tr(
                            'Tasks completed each day',
                            'Tugas selesai per hari',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _WeekChart(
                          days: days,
                          completedThisWeek: completedThisWeek,
                          animation: entrance,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _Reveal(
                    animation: entrance,
                    start: 0.28,
                    end: 0.84,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionTitle(
                          title: context.tr('By category', 'Per kategori'),
                          caption: context.tr(
                            'Completed this week',
                            'Selesai minggu ini',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (slices.isEmpty)
                          _QuietEmpty(
                            message: context.tr(
                              'No completed tasks yet this week.',
                              'Belum ada tugas selesai minggu ini.',
                            ),
                          )
                        else
                          _CategoryBreakdown(
                            slices: slices,
                            animation: entrance,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _Reveal(
                    animation: entrance,
                    start: 0.4,
                    end: 0.94,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionTitle(
                          title: context.tr('Carry-over', 'Tertunda'),
                          caption: overdue.isEmpty
                              ? context.tr(
                                  'Nothing overdue',
                                  'Tidak ada yang terlambat',
                                )
                              : context.tr(
                                  '${overdue.length} task${overdue.length == 1 ? '' : 's'} need a new date',
                                  '${overdue.length} tugas perlu tanggal baru',
                                ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (overdue.isEmpty)
                          _QuietEmpty(
                            message: context.tr(
                              'You are caught up.',
                              'Semua tuntas.',
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _rescheduling
                                      ? null
                                      : () => _rescheduleOverdue(today),
                                  icon: _rescheduling
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(Symbols.today),
                                  label: Text(
                                    _rescheduling
                                        ? context.tr(
                                            'Moving...',
                                            'Memindahkan...',
                                          )
                                        : context.tr(
                                            'Move to today',
                                            'Pindahkan ke hari ini',
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _rescheduling
                                      ? null
                                      : () => _rescheduleOverdue(
                                          addDays(today, 1),
                                        ),
                                  icon: Icon(Symbols.event),
                                  label: Text(
                                    context.tr(
                                      'Move to tomorrow',
                                      'Pindah ke besok',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _OverdueList(tasks: overdue),
                        ],
                        if (isEmpty) ...[
                          const SizedBox(height: AppSpacing.xl),
                          Center(
                            child: Text(
                              context.tr(
                                'Complete a task to start your first review.',
                                'Selesaikan satu tugas untuk memulai tinjauan pertama.',
                              ),
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _Reveal(
                    animation: entrance,
                    start: 0.52,
                    end: 1,
                    child: _FocusCard(
                      focus: focus,
                      sessionCount: focusSessionCount,
                      minuteCount: focusMinuteCount,
                      secondCount: focusSecondCount,
                      taskTotals: focusTaskTotals.take(3).toList(),
                      onToggle: () =>
                          ref.read(focusTimerProvider.notifier).toggle(),
                      onReset: () =>
                          ref.read(focusTimerProvider.notifier).reset(),
                      onFinishEarly: () {
                        ref.read(focusTimerProvider.notifier).completeNow();
                        showCreamToast(
                          context,
                          message: context.tr(
                            'Focus session saved!',
                            'Sesi fokus tersimpan!',
                          ),
                        );
                      },
                      onSelectPreset: (int minutes, bool isBreak) => ref
                          .read(focusTimerProvider.notifier)
                          .setPreset(minutes, isBreak: isBreak),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Color _categoryAccent(Color color) {
    final HSLColor hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation(hsl.saturation.clamp(0.45, 0.7))
        .withLightness(0.58)
        .toColor();
  }

  static String _categoryName(String id, List<Category> categories) {
    for (final Category category in categories) {
      if (category.id == id) {
        return category.name;
      }
    }
    return AppLanguage.tr('Uncategorized', 'Tanpa kategori');
  }

  static String _categoryColor(String id, List<Category> categories) {
    for (final Category category in categories) {
      if (category.id == id) {
        return category.colorHex;
      }
    }
    return '#EFE8FF';
  }

  Future<void> _showRecapCardSheet(
    BuildContext context, {
    required double completion,
    required int dueDone,
    required int dueTotal,
    required int streak,
    required int focusMinutes,
    required String? topCategory,
    required String energyLevel,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int percent = (completion * 100).round();
    final String summaryText = context.tr(
      'CreamTask Weekly Recap (${formatShortDate(weekStart)} - ${formatShortDate(weekEnd)}): '
          '$percent% done ($dueDone/$dueTotal tasks), $streak day streak, $focusMinutes focus min'
          '${topCategory != null ? ', top focus: $topCategory' : ''}.',
      'Rekap Mingguan CreamTask (${formatShortDate(weekStart)} - ${formatShortDate(weekEnd)}): '
          '$percent% selesai ($dueDone/$dueTotal tugas), streak $streak hari, $focusMinutes mnt fokus'
          '${topCategory != null ? ', teratas: $topCategory' : ''}.',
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
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerLow,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(color: palette.outlineCard),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Weekly recap card', 'Kartu rekap mingguan'),
                        style: textTheme.titleMedium?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${formatShortDate(weekStart)} – ${formatShortDate(weekEnd)}',
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _RecapStat(
                              label: context.tr('Completion', 'Tuntas'),
                              value: '$percent%',
                            ),
                          ),
                          Expanded(
                            child: _RecapStat(
                              label: context.tr('Streak', 'Beruntun'),
                              value: context.tr('$streak d', '$streak hr'),
                            ),
                          ),
                          Expanded(
                            child: _RecapStat(
                              label: context.tr('Focus', 'Fokus'),
                              value: context.tr(
                                '$focusMinutes min',
                                '$focusMinutes mnt',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (topCategory != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          context.tr(
                            'Top category: $topCategory',
                            'Kategori teratas: $topCategory',
                          ),
                          style: textTheme.labelMedium?.copyWith(
                            color: palette.onPrimarySoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (energyLevel.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          switch (energyLevel) {
                            'low' => context.tr(
                              'Today\'s energy: Low',
                              'Energi hari ini: Pelan',
                            ),
                            'high' => context.tr(
                              'Today\'s energy: High',
                              'Energi hari ini: Prima',
                            ),
                            _ => context.tr(
                              'Today\'s energy: Steady',
                              'Energi hari ini: Stabil',
                            ),
                          },
                          style: textTheme.labelSmall?.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    Clipboard.setData(ClipboardData(text: summaryText));
                    if (context.mounted) {
                      showCreamToast(
                        context,
                        message: context.tr(
                          'Weekly summary copied',
                          'Ringkasan mingguan disalin',
                        ),
                      );
                    }
                  },
                  icon: const Icon(Symbols.content_copy, size: 18),
                  label: Text(
                    context.tr('Copy summary', 'Salin ringkasan'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecapStat extends StatelessWidget {
  const _RecapStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: textTheme.titleLarge?.copyWith(
            color: palette.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.completion,
    required this.dueDone,
    required this.dueTotal,
    required this.streak,
    required this.totalCompleted,
    required this.weekStart,
    required this.weekEnd,
    required this.onShareRecap,
  });

  final double completion;
  final int dueDone;
  final int dueTotal;
  final int streak;
  final int totalCompleted;
  final DateTime weekStart;
  final DateTime weekEnd;
  final VoidCallback onShareRecap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int percent = (completion * 100).round();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                progress: completion,
                size: 72,
                strokeWidth: 7,
                color: palette.primary,
                trackColor: palette.outlineSubtle,
                child: Text(
                  '$percent%',
                  style: textTheme.labelMedium?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatShortDate(weekStart)} – ${formatShortDate(weekEnd)}',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dueTotal == 0
                          ? context.tr(
                              'No tasks due this week',
                              'Tidak ada tugas minggu ini',
                            )
                          : context.tr(
                              '$dueDone of $dueTotal tasks done',
                              '$dueDone dari $dueTotal tugas selesai',
                            ),
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.tr(
                        '$totalCompleted completed all time',
                        '$totalCompleted selesai sepanjang waktu',
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _Pill(
                icon: Symbols.local_fire_department,
                label: context.tr(
                  '$streak day streak',
                  '$streak hari beruntun',
                ),
              ),
              _Pill(
                icon: Symbols.task_alt,
                label: context.tr(
                  '$dueDone done this week',
                  '$dueDone selesai minggu ini',
                ),
              ),
              ActionChip(
                avatar: Icon(
                  Symbols.share,
                  size: 16,
                  color: palette.onPrimarySoft,
                ),
                label: Text(context.tr('Recap card', 'Kartu rekap')),
                onPressed: onShareRecap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: palette.primarySoft,
          borderRadius: BorderRadius.circular(AppRadii.full),
          border: Border.all(color: palette.outlineCard),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: palette.onPrimarySoft),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: palette.onPrimarySoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
  });

  final Animation<double> animation;
  final double start;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Animation<double> progress = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.caption});

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(color: palette.onSurface),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: textTheme.bodySmall?.copyWith(color: palette.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({
    required this.days,
    required this.completedThisWeek,
    required this.animation,
  });

  final List<DateTime> days;
  final List<Task> completedThisWeek;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final Map<DateTime, int> counts = <DateTime, int>{};
    for (final DateTime day in days) {
      counts[day] = completedThisWeek
          .where(
            (Task task) =>
                task.completedAt != null && isSameDay(task.completedAt!, day),
          )
          .length;
    }
    final int maxCount = counts.values.fold<int>(
      1,
      (int max, int value) => value > max ? value : max,
    );

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: palette.outlineCard),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int index = 0; index < days.length; index++)
              Expanded(
                child: Semantics(
                  label: context.tr(
                    '${weekdayShort(days[index].weekday)}, '
                        '${counts[days[index]]} tasks completed',
                    '${weekdayShort(days[index].weekday)}, '
                        '${counts[days[index]]} tugas selesai',
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${counts[days[index]]}',
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _GrowingBar(
                        animation: animation,
                        start: 0.16 + index * 0.045,
                        end: (0.48 + index * 0.045).clamp(0.0, 1.0),
                        height: 8 + (counts[days[index]]! / maxCount) * 72,
                        color: counts[days[index]] == 0
                            ? palette.outlineSubtle
                            : palette.primary,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        weekdayShort(days[index].weekday),
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GrowingBar extends StatelessWidget {
  const _GrowingBar({
    required this.animation,
    required this.start,
    required this.end,
    required this.height,
    required this.color,
  });

  final Animation<double> animation;
  final double start;
  final double end;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final Animation<double> progress = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: progress,
      builder: (BuildContext context, Widget? child) {
        return Transform.scale(
          scaleY: progress.value,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    );
  }
}

class _CategorySlice {
  const _CategorySlice({
    required this.name,
    required this.count,
    required this.color,
  });

  final String name;
  final int count;
  final Color color;
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({
    required this.slices,
    required this.animation,
  });

  final List<_CategorySlice> slices;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int total = slices.fold<int>(
      0,
      (int sum, _CategorySlice slice) => sum + slice.count,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        children: [
          for (int index = 0; index < slices.length; index++) ...[
            Builder(
              builder: (BuildContext context) {
                final _CategorySlice slice = slices[index];
                final double fraction = total == 0 ? 0 : slice.count / total;
                final double start = (0.30 + index * 0.05).clamp(0.0, 0.85);
                final double end = (start + 0.35).clamp(0.0, 1.0);
                final Animation<double> progress = CurvedAnimation(
                  parent: animation,
                  curve: Interval(start, end, curve: Curves.easeOutCubic),
                );
                return Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: slice.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            slice.name,
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          '${slice.count}',
                          style: textTheme.labelMedium?.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: AnimatedBuilder(
                        animation: progress,
                        builder: (BuildContext context, _) {
                          return LinearProgressIndicator(
                            value: fraction * progress.value,
                            minHeight: 6,
                            backgroundColor: palette.outlineSubtle,
                            color: slice.color,
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            if (index != slices.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _OverdueList extends StatelessWidget {
  const _OverdueList({required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        children: [
          for (final Task task in tasks.take(4)) ...[
            Row(
              children: [
                Icon(
                  Symbols.schedule,
                  size: 18,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  formatShortDate(task.dueDate),
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (task != tasks.take(4).last)
              const SizedBox(height: AppSpacing.sm),
          ],
          if (tasks.length > 4) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                context.tr(
                  '+${tasks.length - 4} more',
                  '+${tasks.length - 4} lagi',
                ),
                style: textTheme.labelSmall?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.focus,
    required this.sessionCount,
    required this.minuteCount,
    required this.secondCount,
    required this.taskTotals,
    required this.onToggle,
    required this.onReset,
    required this.onFinishEarly,
    required this.onSelectPreset,
  });

  final FocusTimerState focus;
  final int sessionCount;
  final int minuteCount;
  final int secondCount;
  final List<_FocusTaskTotal> taskTotals;
  final VoidCallback onToggle;
  final VoidCallback onReset;
  final VoidCallback onFinishEarly;
  final void Function(int minutes, bool isBreak) onSelectPreset;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String minuteLabel = secondCount > 0 && minuteCount == 0
        ? '< 1'
        : '$minuteCount';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Pomodoro Focus', 'Fokus Pomodoro'),
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FocusPresetStrip(focus: focus, onSelectPreset: onSelectPreset),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: InteractiveFocusDial(
              focus: focus,
              size: 184,
              onToggle: onToggle,
              onStop: onReset,
              onFinishEarly: onFinishEarly,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ContextualHintBanner(
            hintId: 'focus_dial',
            message: context.tr(
              'Tip: Tap a task from Today to start timer linked directly to it.',
              'Tips: Ketuk tugas di Beranda lalu Fokus untuk menghitung waktu khusus tugas itu.',
            ),
          ),
          if (sessionCount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr(
                '$sessionCount session${sessionCount == 1 ? '' : 's'} · '
                    '$minuteLabel min this week',
                '$sessionCount sesi · $minuteLabel menit minggu ini',
              ),
              style: textTheme.labelMedium?.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            for (final _FocusTaskTotal total in taskTotals) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      total.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    context.tr('${total.minutes} min', '${total.minutes} mnt'),
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _FocusTaskTotal {
  const _FocusTaskTotal({required this.title, required this.minutes});

  final String title;
  final int minutes;
}

class _QuietEmpty extends StatelessWidget {
  const _QuietEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Text(
        message,
        style: textTheme.bodySmall?.copyWith(color: palette.onSurfaceVariant),
      ),
    );
  }
}
