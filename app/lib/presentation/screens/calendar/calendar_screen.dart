import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/calendar_grid.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/cream_toast.dart';
import '../../widgets/sliding_segmented_control.dart';
import '../../widgets/task_card.dart';

enum _CalendarScale { month, week }

/// Month calendar with a day timeline, built from the already-loaded task
/// stream so it stays offline-first and adds no queries.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;
  _CalendarScale _scale = _CalendarScale.month;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _selectedDay = startOfDay(ref.read(selectedDateProvider));
    _visibleMonth = monthStart(_selectedDay);
  }

  void _selectDay(DateTime day) {
    final DateTime normalized = startOfDay(day);
    setState(() {
      _selectedDay = normalized;
      _visibleMonth = monthStart(normalized);
    });
    ref.read(selectedDateProvider.notifier).select(normalized);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _slideDirection = delta >= 0 ? 1 : -1;
      _visibleMonth = addMonths(_visibleMonth, delta);
    });
  }

  void _shiftWeek(int delta) {
    final DateTime next = addDays(_selectedDay, delta * 7);
    setState(() {
      _slideDirection = delta >= 0 ? 1 : -1;
      _selectedDay = next;
      _visibleMonth = monthStart(next);
    });
    ref.read(selectedDateProvider.notifier).select(next);
  }

  void _goToToday() {
    final DateTime today = startOfDay(DateTime.now());
    setState(() {
      _slideDirection = today.isBefore(_selectedDay) ? -1 : 1;
      _selectedDay = today;
      _visibleMonth = monthStart(today);
    });
    ref.read(selectedDateProvider.notifier).select(today);
  }

  Future<void> _toggleDayTask(Task task) async {
    final bool nextCompleted = !task.isCompleted;
    await ref
        .read(taskRepositoryProvider)
        .setTaskCompleted(task.id, completed: nextCompleted);
    if (!mounted) {
      return;
    }
    showTaskCompletionToast(
      context,
      title: task.title,
      completed: nextCompleted,
      onUndo: () => ref
          .read(taskRepositoryProvider)
          .setTaskCompleted(task.id, completed: !nextCompleted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final Map<String, Category> categoryById = <String, Category>{
      for (final Category category in categories) category.id: category,
    };

    final Map<DateTime, List<Task>> tasksByDay = <DateTime, List<Task>>{};
    for (final Task task in allTasks) {
      final DateTime day = startOfDay(task.dueDate);
      (tasksByDay[day] ??= <Task>[]).add(task);
    }

    final List<Task> dayTasks = <Task>[
      ...?tasksByDay[_selectedDay],
    ]..sort((Task a, Task b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });
    final int dayDone = dayTasks.where((Task task) => task.isCompleted).length;
    final bool showingToday = isSameDay(_selectedDay, startOfDay(DateTime.now()));
    final DateTime weekStartDay = addDays(
      _selectedDay,
      -(_selectedDay.weekday - 1),
    );
    final ValueKey<String> gridKey = ValueKey<String>(
      _scale == _CalendarScale.month
          ? 'm-${_visibleMonth.year}-${_visibleMonth.month}'
          : 'w-${weekStartDay.year}-${weekStartDay.month}-${weekStartDay.day}',
    );

    final bool canPop = GoRouter.maybeOf(context)?.canPop() ?? false;
    return Scaffold(
      backgroundColor: palette.surface,
      extendBody: true,
      bottomNavigationBar: const CreamBottomNav(activeIndex: 1),
      appBar: AppBar(
        title: Text(context.tr('Calendar', 'Kalender')),
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                tooltip: context.tr('Back', 'Kembali'),
                onPressed: () => context.pop(),
                icon: Icon(Symbols.arrow_back, color: palette.onSurface),
              )
            : null,
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            CreamBottomNav.scrollClearance,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatMonthYear(_visibleMonth),
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
                if (!showingToday)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ActionChip(
                      label: Text(context.tr('Today', 'Hari ini')),
                      onPressed: _goToToday,
                    ),
                  ),
                IconButton(
                  tooltip: _scale == _CalendarScale.month
                      ? context.tr('Previous month', 'Bulan sebelumnya')
                      : context.tr('Previous week', 'Minggu sebelumnya'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => _scale == _CalendarScale.month
                      ? _shiftMonth(-1)
                      : _shiftWeek(-1),
                  icon: Icon(
                    Symbols.chevron_left,
                    size: 20,
                    color: palette.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: _scale == _CalendarScale.month
                      ? context.tr('Next month', 'Bulan berikutnya')
                      : context.tr('Next week', 'Minggu berikutnya'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => _scale == _CalendarScale.month
                      ? _shiftMonth(1)
                      : _shiftWeek(1),
                  icon: Icon(
                    Symbols.chevron_right,
                    size: 20,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: _ScaleToggle(
                scale: _scale,
                onChanged: (_CalendarScale next) {
                  if (next == _scale) {
                    return;
                  }
                  setState(() => _scale = next);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (int weekday = 1; weekday <= 7; weekday++)
                  Expanded(
                    child: Center(
                      child: Text(
                        weekdayShort(weekday),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            GestureDetector(
              onHorizontalDragEnd: (DragEndDetails details) {
                final double velocity = details.primaryVelocity ?? 0;
                if (velocity.abs() < 160) {
                  return;
                }
                final int delta = velocity < 0 ? 1 : -1;
                if (_scale == _CalendarScale.month) {
                  _shiftMonth(delta);
                } else {
                  _shiftWeek(delta);
                }
              },
              child: AnimatedSize(
                duration: AppDurations.resolve(
                  context,
                  AppDurations.progressFill,
                ),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: AppDurations.resolve(
                    context,
                    const Duration(milliseconds: 220),
                  ),
                  transitionBuilder: (
                    Widget child,
                    Animation<double> animation,
                  ) {
                    if (MediaQuery.disableAnimationsOf(context)) {
                      return child;
                    }
                    final Offset begin = Offset(0.06 * _slideDirection, 0);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: begin,
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: gridKey,
                    child: _scale == _CalendarScale.month
                        ? _MonthGrid(
                            month: _visibleMonth,
                            selectedDay: _selectedDay,
                            tasksByDay: tasksByDay,
                            onSelectDay: _selectDay,
                          )
                        : _WeekRowGrid(
                            weekStart: weekStartDay,
                            selectedDay: _selectedDay,
                            tasksByDay: tasksByDay,
                            onSelectDay: _selectDay,
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            Row(
              children: [
                Text(
                  formatShortDate(_selectedDay),
                  style: textTheme.titleLarge?.copyWith(
                    color: palette.onSurface,
                  ),
                ),
                const Spacer(),
                if (dayTasks.isNotEmpty)
                  Text(
                    context.tr(
                      '$dayDone / ${dayTasks.length} done',
                      '$dayDone / ${dayTasks.length} selesai',
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (dayTasks.isEmpty)
              _EmptyDay(onAddTask: () => context.push(AppRoutes.taskNew))
            else
              for (final Task task in dayTasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 48,
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.lg),
                          child: Text(
                            formatTimeHm(task.dueDate),
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.onSurfaceVariant,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Dismissible(
                          key: ValueKey<String>('cal-${task.id}'),
                          direction: DismissDirection.startToEnd,
                          dismissThresholds: const <DismissDirection, double>{
                            DismissDirection.startToEnd: 0.35,
                          },
                          confirmDismiss: (_) async {
                            HapticFeedback.mediumImpact();
                            await _toggleDayTask(task);
                            return false;
                          },
                          background: Container(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: palette.successSoft,
                              borderRadius: AppRadii.lgAll,
                              border: Border.all(color: palette.success),
                            ),
                            child: Icon(
                              task.isCompleted
                                  ? Symbols.undo
                                  : Symbols.check_circle,
                              color: palette.onSuccessSoft,
                            ),
                          ),
                          child: TaskCard(
                            task: task,
                            category: categoryById[task.categoryId],
                            heroTag: 'task-hero-cal-${task.id}',
                            onTap: () => context.push(
                              AppRoutes.task(task.id),
                              extra: 'task-hero-cal-${task.id}',
                            ),
                            onToggleComplete: () => _toggleDayTask(task),
                          ),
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
}

class _ScaleToggle extends StatelessWidget {
  const _ScaleToggle({required this.scale, required this.onChanged});

  final _CalendarScale scale;
  final ValueChanged<_CalendarScale> onChanged;

  @override
  Widget build(BuildContext context) {
    return SlidingSegmentedControl<_CalendarScale>(
      expand: false,
      minSegmentWidth: 74,
      value: scale,
      segments: <SlidingSegment<_CalendarScale>>[
        SlidingSegment<_CalendarScale>(
          value: _CalendarScale.month,
          label: context.tr('Month', 'Bulan'),
        ),
        SlidingSegment<_CalendarScale>(
          value: _CalendarScale.week,
          label: context.tr('Week', 'Minggu'),
        ),
      ],
      onChanged: onChanged,
    );
  }
}

class _WeekRowGrid extends StatelessWidget {
  const _WeekRowGrid({
    required this.weekStart,
    required this.selectedDay,
    required this.tasksByDay,
    required this.onSelectDay,
  });

  final DateTime weekStart;
  final DateTime selectedDay;
  final Map<DateTime, List<Task>> tasksByDay;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int offset = 0; offset < 7; offset++)
          Expanded(
            child: Builder(
              builder: (BuildContext context) {
                final DateTime day = addDays(weekStart, offset);
                return _DayCell(
                  day: day,
                  selected: isSameDay(day, selectedDay),
                  tasks: tasksByDay[startOfDay(day)] ?? const <Task>[],
                  onSelectDay: onSelectDay,
                );
              },
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selectedDay,
    required this.tasksByDay,
    required this.onSelectDay,
  });

  final DateTime month;
  final DateTime selectedDay;
  final Map<DateTime, List<Task>> tasksByDay;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final List<DateTime?> cells = monthGridCells(month);
    return Column(
      children: [
        for (int row = 0; row < cells.length; row += 7)
          Row(
            children: [
              for (int column = 0; column < 7; column++)
                Expanded(
                  child: _DayCell(
                    day: cells[row + column],
                    selected: cells[row + column] != null &&
                        isSameDay(cells[row + column]!, selectedDay),
                    tasks: cells[row + column] == null
                        ? const <Task>[]
                        : tasksByDay[startOfDay(cells[row + column]!)] ??
                              const <Task>[],
                    onSelectDay: onSelectDay,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.tasks,
    required this.onSelectDay,
  });

  final DateTime? day;
  final bool selected;
  final List<Task> tasks;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime? date = day;
    if (date == null) {
      return const SizedBox(height: 52);
    }

    final bool today = isSameDay(date, startOfDay(DateTime.now()));
    final int pending = tasks.where((Task task) => !task.isCompleted).length;
    final int dots = tasks.length > 3 ? 3 : tasks.length;
    final String countLabel = tasks.isEmpty
        ? context.tr('no tasks', 'tidak ada tugas')
        : context.tr(
            '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'}',
            '${tasks.length} tugas',
          );

    return Semantics(
      button: true,
      selected: selected,
      label: '${weekdayShort(date.weekday)}, ${date.day} '
          '${monthShort(date.month)}, $countLabel',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: () => onSelectDay(date),
          borderRadius: AppRadii.mdAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            margin: const EdgeInsets.all(1),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: selected ? palette.primary : AppColors.transparent,
              borderRadius: AppRadii.mdAll,
              border: Border.all(
                color: selected
                    ? palette.primary
                    : (today ? palette.primary : AppColors.transparent),
                width: today && !selected ? 1.5 : 0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${date.day}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? palette.onPrimary
                        : (today ? palette.onPrimarySoft : palette.onSurface),
                    fontWeight: selected || today
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 4,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int index = 0; index < dots; index++)
                        Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? palette.onPrimary
                                : (pending > 0
                                      ? palette.primary
                                      : palette.success),
                          ),
                        ),
                    ],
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

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onAddTask});

  final VoidCallback onAddTask;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Nothing scheduled', 'Tidak ada jadwal'),
            style: textTheme.titleSmall?.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.tr(
              'Pick another day, or add a task for this one.',
              'Pilih hari lain, atau tambah tugas untuk hari ini.',
            ),
            style: textTheme.bodySmall?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton.icon(
            onPressed: onAddTask,
            icon: const Icon(Symbols.add, size: 18),
            label: Text(context.tr('Add task', 'Tambah tugas')),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
