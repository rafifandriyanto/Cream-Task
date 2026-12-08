import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/hex_color.dart';
import '../../../data/database/app_database.dart';
import '../../../data/services/ai_task_parser.dart';
import '../../../domain/entities/stats_snapshot.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/focus_timer_provider.dart';
import '../../widgets/ai_input_bar.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/date_strip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/task_card.dart';
import '../../widgets/user_avatar.dart';

/// Home: greeting, streak, AI capture, date strip, tasks and milestones.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _parsingAi = false;

  Future<void> _submitAiPrompt(
    String input,
    List<Category> categories,
  ) async {
    setState(() => _parsingAi = true);
    try {
      final AiParseResult result = await ref
          .read(aiTaskParserProvider)
          .parseTask(
            input,
            categoryNames: categories.map((Category c) => c.name).toList(),
          );
      if (!mounted) {
        return;
      }
      context.push(AppRoutes.taskNew, extra: result.task);
    } finally {
      if (mounted) {
        setState(() => _parsingAi = false);
      }
    }
  }

  Future<void> _toggleTask(
    Task task,
    List<Task> selectedDayTasks,
    DateTime selectedDate,
  ) async {
    final bool nextCompleted = !task.isCompleted;
    await ref
        .read(taskRepositoryProvider)
        .setTaskCompleted(task.id, completed: nextCompleted);
    if (!mounted || !nextCompleted) {
      return;
    }
    final bool isToday = isSameDay(selectedDate, startOfDay(DateTime.now()));
    final int remainingBefore = selectedDayTasks
        .where((Task t) => !t.isCompleted && t.id != task.id)
        .length;
    if (isToday &&
        remainingBefore == 0 &&
        GoRouter.maybeOf(context) != null) {
      context.push(AppRoutes.review);
    }
  }

  Future<bool> _confirmDelete(Task task) async {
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
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime selected = ref.watch(selectedDateProvider);
    final DateTime today = startOfDay(DateTime.now());
    final AppUser? user = ref.watch(authControllerProvider).user;
    final String localName = ref.watch(
      appSettingsProvider.select((s) => s.localDisplayName),
    );
    final String localProfileImagePath = ref.watch(
      appSettingsProvider.select((s) => s.localProfileImagePath),
    );

    final StatsSnapshot stats =
        ref.watch(statsProvider).value ??
        const StatsSnapshot(totalCompleted: 0, streak: 0);
    final AsyncValue<List<Task>> tasksAsync = ref.watch(
      tasksForSelectedDayProvider,
    );
    final List<Task> tasks = tasksAsync.value ?? const <Task>[];
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];

    final Map<String, Category> categoryById = <String, Category>{
      for (final Category category in categories) category.id: category,
    };
    final Task? upcoming = _nextUpcoming(allTasks, selectedDay: selected);
    final List<_Milestone> milestones = _milestones(categories, allTasks);
    final int pendingCount = tasks.where((Task t) => !t.isCompleted).length;
    final DateTime weekStart = addDays(today, -6);
    final DateTime weekEndExclusive = addDays(today, 1);
    final int completedThisWeek = allTasks
        .where(
          (Task task) =>
              task.isCompleted &&
              task.completedAt != null &&
              !task.completedAt!.isBefore(weekStart) &&
              task.completedAt!.isBefore(weekEndExclusive),
        )
        .length;

    return Scaffold(
      backgroundColor: palette.surface,
      bottomNavigationBar: CreamBottomNav(
        activeIndex: 0,
        onHomeTap: () {},
        onAddTap: () => context.push(AppRoutes.taskNew),
        onSettingsTap: () => context.push(AppRoutes.settings),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tasksForSelectedDayProvider);
            ref.invalidate(allTasksProvider);
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.md,
                  AppSpacing.pageMargin,
                  0,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
              _Header(
                name: _firstName(user, localName),
                pendingCount: pendingCount,
                hasTasksToday: tasks.isNotEmpty,
                stats: stats,
                photoUrl: user?.photoURL,
                profileImagePath: localProfileImagePath,
                onReviewTap: () => context.push(AppRoutes.review),
                onProfileTap: user == null
                    ? null
                    : () => context.push(AppRoutes.profile),
              ),
              const SizedBox(height: AppSpacing.xl),
              AiInputBar(
                isLoading: _parsingAi,
                onSubmit: (String input) => _submitAiPrompt(input, categories),
              ),
              const SizedBox(height: AppSpacing.md),
              _ReviewShortcut(
                completedThisWeek: completedThisWeek,
                streak: stats.streak,
                onTap: () => context.push(AppRoutes.review),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Tooltip(
                    message: context.tr('Open calendar', 'Buka kalender'),
                    child: Semantics(
                      button: true,
                      label: context.tr(
                        'Open calendar, ${formatMonthYear(selected)}',
                        'Buka kalender, ${formatMonthYear(selected)}',
                      ),
                      child: InkWell(
                        borderRadius: AppRadii.mdAll,
                        onTap: () => context.push(AppRoutes.calendar),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Symbols.calendar_today,
                                size: 16,
                                color: palette.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                formatMonthYear(selected),
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (!isSameDay(selected, today))
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ActionChip(
                        label: Text(context.tr('Today', 'Hari ini')),
                        onPressed: () => ref
                            .read(selectedDateProvider.notifier)
                            .selectToday(),
                      ),
                    ),
                  IconButton(
                    tooltip: context.tr('Previous week', 'Minggu sebelumnya'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => ref
                        .read(selectedDateProvider.notifier)
                        .select(addDays(selected, -7)),
                    icon: Icon(
                      Symbols.chevron_left,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Next week', 'Minggu berikutnya'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => ref
                        .read(selectedDateProvider.notifier)
                        .select(addDays(selected, 7)),
                    icon: Icon(
                      Symbols.chevron_right,
                      size: 20,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DateStrip(
                selected: selected,
                onSelect: (DateTime day) => ref
                    .read(selectedDateProvider.notifier)
                    .select(day),
              ),
              const SizedBox(height: AppSpacing.section),
              Row(
                children: [
                  Text(
                    formatShortDate(selected),
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const Spacer(),
                  if (tasks.isNotEmpty)
                    Text(
                      context.tr(
                        '${tasks.where((Task t) => t.isCompleted).length}'
                            ' / ${tasks.length} done',
                        '${tasks.where((Task t) => t.isCompleted).length}'
                            ' / ${tasks.length} selesai',
                      ),
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ]),
          ),
        ),
        if (tasksAsync.isLoading && tasks.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.section),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (tasks.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
            sliver: SliverToBoxAdapter(child: EmptyState()),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            sliver: SliverList.builder(
              itemCount: tasks.length,
              itemBuilder: (BuildContext context, int index) {
                final Task task = tasks[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _TaskEntrance(
                    index: index,
                    child: Dismissible(
                      key: ValueKey<String>(task.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) => _confirmDelete(task),
                      onDismissed: (_) =>
                          ref.read(taskRepositoryProvider).deleteTask(task.id),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: palette.dangerSoft,
                          borderRadius: AppRadii.lgAll,
                          border: Border.all(color: palette.danger),
                        ),
                        child: Icon(
                          Symbols.delete,
                          color: palette.onDangerSoft,
                        ),
                      ),
                      child: TaskCard(
                        task: task,
                        category: categoryById[task.categoryId],
                        onTap: () => context.push(AppRoutes.task(task.id)),
                        onToggleComplete: () =>
                            _toggleTask(task, tasks, selected),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            AppSpacing.section,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (upcoming != null) ...[
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    context.tr('Up next', 'Berikutnya'),
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _UpcomingCard(
                    task: upcoming,
                    onTap: () => context.push(AppRoutes.task(upcoming.id)),
                  ),
                ],
                if (milestones.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    context.tr('Milestones', 'Pencapaian'),
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _MilestoneList(milestones: milestones),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  ),
),
);
}
  static String _firstName(AppUser? user, String localDisplayName) {
    final String? signedInName = user?.displayName?.trim();
    final String candidate = (signedInName != null && signedInName.isNotEmpty)
        ? signedInName
        : localDisplayName.trim();
    if (candidate.isEmpty) {
      return AppLanguage.tr('there', 'kamu');
    }
    return candidate.split(RegExp(r'\s+')).first;
  }

  static Task? _nextUpcoming(
    List<Task> tasks, {
    required DateTime selectedDay,
  }) {
    final DateTime now = DateTime.now();
    final List<Task> candidates = tasks
        .where(
          (Task t) =>
              !t.isCompleted &&
              t.dueDate.isAfter(now) &&
              !isSameDay(t.dueDate, selectedDay),
        )
        .toList()
      ..sort((Task a, Task b) => a.dueDate.compareTo(b.dueDate));
    return candidates.isEmpty ? null : candidates.first;
  }

  static List<_Milestone> _milestones(
    List<Category> categories,
    List<Task> tasks,
  ) {
    final List<_Milestone> result = <_Milestone>[];
    for (final Category category in categories) {
      final List<Task> owned = tasks
          .where((Task t) => t.categoryId == category.id)
          .toList();
      if (owned.isEmpty) {
        continue;
      }
      final int done = owned.where((Task t) => t.isCompleted).length;
      result.add(
        _Milestone(
          category: category,
          done: done,
          total: owned.length,
        ),
      );
    }
    result.sort((_Milestone a, _Milestone b) => b.total.compareTo(a.total));
    return result.take(3).toList();
  }
}

class _TaskEntrance extends StatelessWidget {
  const _TaskEntrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || index > 5) {
      return child;
    }
    final int step = index.clamp(0, 5);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 160 + step * 30),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _ReviewShortcut extends StatelessWidget {
  const _ReviewShortcut({
    required this.completedThisWeek,
    required this.streak,
    required this.onTap,
  });

  final int completedThisWeek;
  final int streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: context.tr(
        'Weekly review, $completedThisWeek tasks completed this week, $streak day streak',
        'Tinjauan mingguan, $completedThisWeek tugas selesai minggu ini, streak $streak hari',
      ),
      child: Material(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.lgAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: palette.outlineCard),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: AppRadii.mdAll,
                  ),
                  child: Icon(
                    Symbols.insights,
                    size: 22,
                    color: palette.onPrimarySoft,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.tr('Weekly review', 'Tinjauan mingguan'),
                        style: textTheme.titleSmall?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          '$completedThisWeek done this week · $streak day streak',
                          '$completedThisWeek selesai minggu ini · streak $streak hari',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Symbols.chevron_right,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewPill extends StatelessWidget {
  const _ReviewPill({required this.streak, required this.onTap});

  final int streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Material(
      color: palette.primarySoft,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Symbols.local_fire_department,
                  size: 16,
                  color: palette.onPrimarySoft,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$streak',
                  style: textTheme.labelMedium?.copyWith(
                    color: palette.onPrimarySoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.name,
    required this.pendingCount,
    required this.hasTasksToday,
    required this.stats,
    required this.onReviewTap,
    required this.onProfileTap,
    this.photoUrl,
    this.profileImagePath = '',
  });

  final String name;
  final int pendingCount;
  final bool hasTasksToday;
  final StatsSnapshot stats;
  final VoidCallback onReviewTap;
  final VoidCallback? onProfileTap;
  final String? photoUrl;
  final String profileImagePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FocusTimerState focusTimer = ref.watch(focusTimerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tooltip(
              message: onProfileTap != null
                  ? context.tr('Open profile', 'Buka profil')
                  : context.tr('Open weekly review', 'Buka tinjauan mingguan'),
          child: Semantics(
            button: true,
            label: onProfileTap != null
                ? context.tr('Open profile', 'Buka profil')
                : context.tr('Open weekly review', 'Buka tinjauan mingguan'),
            child: Material(
            color: palette.surfaceCard,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onProfileTap ?? onReviewTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: ClipOval(
                  child: UserAvatar(
                    photoUrl: (photoUrl != null && photoUrl!.isNotEmpty)
                        ? photoUrl
                        : (profileImagePath.isNotEmpty
                            ? 'file://$profileImagePath'
                            : null),
                    displayName: name,
                    fallbackIcon: onProfileTap != null
                        ? Symbols.person
                        : Symbols.insights,
                    fallbackFontSize: 22,
                  ),
                ),
              ),
                          ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(context),
                style: textTheme.bodySmall?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineMedium?.copyWith(
                  color: palette.onSurface,
                ),
              ),

            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Tooltip(
          message: context.tr('Priority matrix', 'Matriks prioritas'),
          child: Semantics(
            button: true,
            label: context.tr('Open priority matrix', 'Buka matriks prioritas'),
            child: IconButton(
              tooltip: context.tr('Priority matrix', 'Matriks prioritas'),
              onPressed: () => context.push(AppRoutes.matrix),
              icon: Icon(
                Symbols.grid_view,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Tooltip(
          message: context.tr('Search tasks', 'Cari tugas'),
          child: Semantics(
            button: true,
            label: context.tr('Search tasks', 'Cari tugas'),
            child: IconButton(
              tooltip: context.tr('Search tasks', 'Cari tugas'),
              onPressed: () => context.push(AppRoutes.search),
              icon: Icon(
                Symbols.search,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Tooltip(
          message: context.tr('Open weekly review', 'Buka tinjauan mingguan'),
          child: Semantics(
            button: true,
            label: context.tr(
              'Open weekly review, ${stats.streak} day streak',
              'Buka tinjauan mingguan, streak ${stats.streak} hari',
            ),
            child: _ReviewPill(
              streak: stats.streak,
              onTap: onReviewTap,
            ),
          ),
        ),
         ],
       ),
         if (hasTasksToday || !focusTimer.isDefault) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (hasTasksToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(color: palette.outlineCard),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: palette.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        pendingCount > 0
                            ? context.tr(
                                '$pendingCount ${pendingCount == 1 ? 'task' : 'tasks'} pending',
                                '$pendingCount tugas menunggu',
                              )
                            : context.tr(
                                'All tasks done today',
                                'Semua tugas hari ini selesai',
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              if (!focusTimer.isDefault)
                Tooltip(
                  message: focusTimer.running
                      ? context.tr('Pause focus timer', 'Jeda timer fokus')
                      : context.tr('Resume focus timer', 'Lanjutkan timer fokus'),
                  child: Semantics(
                    button: true,
                    label: context.tr(
                      'Focus timer ${focusTimer.formatted}',
                      'Timer fokus ${focusTimer.formatted}',
                    ),
                    child: Material(
                      color: palette.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        onTap: () =>
                            ref.read(focusTimerProvider.notifier).toggle(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                focusTimer.running
                                    ? Symbols.pause
                                    : Symbols.play_arrow,
                                size: 16,
                                color: palette.onPrimarySoft,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                focusTimer.formatted,
                                style: textTheme.labelSmall?.copyWith(
                                  color: palette.onPrimarySoft,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static String _greeting(BuildContext context) {
    final int hour = DateTime.now().hour;
    if (hour < 12) {
      return context.tr('Good morning,', 'Selamat pagi,');
    }
    if (hour < 18) {
      return context.tr('Good afternoon,', 'Selamat siang,');
    }
    return context.tr('Good evening,', 'Selamat malam,');
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.task, required this.onTap});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Material(
      color: palette.surfaceContainerLow,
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
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: AppRadii.mdAll,
                ),
                child: Icon(
                  Symbols.event,
                  color: palette.onPrimarySoft,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${task.dueDate.day} ${monthShort(task.dueDate.month)}'
                      ' · ${formatTimeHm(task.dueDate)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Symbols.chevron_right,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Milestone {
  const _Milestone({
    required this.category,
    required this.done,
    required this.total,
  });

  final Category category;
  final int done;
  final int total;

  double get progress => total == 0 ? 0 : done / total;
}

class _MilestoneList extends StatelessWidget {
  const _MilestoneList({required this.milestones});

  final List<_Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Column(
        children: [
          for (int index = 0; index < milestones.length; index++) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            _MilestoneRow(milestone: milestones[index]),
          ],
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.milestone});

  final _Milestone milestone;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color accent =
        colorFromHex(milestone.category.colorHex) ?? palette.primarySoft;
    final int percent = (milestone.progress * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                milestone.category.name,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.onSurface,
                ),
              ),
            ),
            Text(
              '${milestone.done}/${milestone.total} · $percent%',
              style: textTheme.labelSmall?.copyWith(
                color: palette.onSuccessSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: milestone.progress,
            minHeight: 8,
            backgroundColor: palette.trackNeutral,
            valueColor: AlwaysStoppedAnimation<Color>(palette.success),
          ),
        ),
      ],
    );
  }
}
