import 'dart:math' as math;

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
import '../../../core/utils/hex_color.dart';
import '../../../data/database/app_database.dart';
import '../../../data/services/ai_task_parser.dart';
import '../../../data/services/app_settings_service.dart';
import '../../../domain/entities/stats_snapshot.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/focus_timer_provider.dart';
import '../../widgets/ai_input_bar.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/cream_toast.dart';
import '../../widgets/date_strip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feature_discovery.dart';
import '../../widgets/interactive_focus_ring.dart';
import '../../widgets/task_card.dart';
import '../../widgets/user_avatar.dart';

/// Home: greeting, streak, AI capture, date strip, tasks and milestones.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _pullTriggerExtent = 64;

  final ValueNotifier<double> _pullExtent = ValueNotifier<double>(0);
  final ValueNotifier<bool> _navCompact = ValueNotifier<bool>(false);
  final GlobalKey _aiBarKey = GlobalKey();
  final GlobalKey _quickToolsKey = GlobalKey();
  final GlobalKey _monthHeaderKey = GlobalKey();
  final GlobalKey _addButtonKey = GlobalKey();
  double _lastScrollPixels = 0;
  bool _parsingAi = false;
  int _celebrationBurstKey = 0;
  bool _pullTriggered = false;
  bool _checkedDiscovery = false;
  bool _showcaseRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowDiscovery();
    });
  }

  Future<void> _maybeShowDiscovery() async {
    if (!mounted || !ref.read(autoDiscoveryEnabledProvider)) {
      return;
    }
    await _maybeHandlePendingReplay();
    if (!mounted) {
      return;
    }
    if (_checkedDiscovery) {
      return;
    }
    _checkedDiscovery = true;
    final AppSettings settings = ref.read(appSettingsProvider);
    if (settings.seenWhatsNewVersion == AppSettings.currentWhatsNewVersion) {
      return;
    }
    final bool startTour = await showWhatsNewSheet(context);
    if (!mounted) {
      return;
    }
    await ref.read(appSettingsProvider.notifier).markWhatsNewSeen();
    if (startTour && mounted) {
      await _runProductTour();
    }
  }

  Future<void> _maybeHandlePendingReplay() async {
    if (!mounted || _showcaseRunning) {
      return;
    }
    final TourReplayController replay = ref.read(
      tourReplayRequestProvider.notifier,
    );
    if (!replay.hasPendingReplay) {
      return;
    }
    replay.markReplayHandled();
    await ref.read(appSettingsProvider.notifier).markWhatsNewSeen();
    if (!mounted) {
      return;
    }
    await _runProductTour();
  }

  Future<void> _runProductTour() async {
    if (!mounted || _showcaseRunning) {
      return;
    }
    _showcaseRunning = true;
    try {
      final List<CoachMarkStep> steps = <CoachMarkStep>[
        CoachMarkStep(
          targetKey: _aiBarKey,
          icon: Symbols.auto_awesome,
          padding: const EdgeInsets.all(8),
          radius: 22,
          title: context.tr('Capture with AI', 'Tulis cepat dengan AI'),
          description: context.tr(
            'Describe a task naturally, like "Pay bills tomorrow 9am", or pull down Home to add one.',
            'Tulis tugas dengan bahasa sehari-hari, misalnya "Bayar listrik besok jam 9", atau tarik Beranda ke bawah.',
          ),
        ),
        CoachMarkStep(
          targetKey: _quickToolsKey,
          icon: Symbols.bolt,
          padding: const EdgeInsets.all(6),
          radius: 20,
          title: context.tr('Quick tools', 'Pintasan cepat'),
          description: context.tr(
            'Jump straight into Focus, log your daily energy, or open the Eisenhower Matrix.',
            'Langsung buka Fokus, catat energi harian, atau buka Matriks Eisenhower.',
          ),
        ),
        CoachMarkStep(
          targetKey: _monthHeaderKey,
          icon: Symbols.calendar_month,
          padding: const EdgeInsets.all(6),
          radius: 14,
          title: context.tr('Date & calendar', 'Tanggal & kalender'),
          description: context.tr(
            'Tap the month label for the full calendar, or use the arrows to move between weeks.',
            'Ketuk nama bulan untuk membuka kalender lengkap, atau pakai panah untuk ganti minggu.',
          ),
        ),
        CoachMarkStep(
          targetKey: _addButtonKey,
          icon: Symbols.add_circle,
          padding: const EdgeInsets.all(8),
          radius: 24,
          title: context.tr('New task & hold +', 'Tugas baru & tahan +'),
          description: context.tr(
            'Tap + to add a task, or hold it to quickly create a habit or start Focus.',
            'Ketuk + untuk menambah tugas, atau tahan untuk membuat Kebiasaan atau mulai Fokus.',
          ),
        ),
      ];
      await showProductTourOverlay(context: context, steps: steps);
      if (!mounted) {
        return;
      }
      await ref.read(appSettingsProvider.notifier).markTourCompleted();
    } finally {
      _showcaseRunning = false;
    }
  }

  @override
  void dispose() {
    _pullExtent.dispose();
    _navCompact.dispose();
    super.dispose();
  }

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
    DateTime selectedDate, {
    bool showFeedback = false,
  }) async {
    final bool nextCompleted = !task.isCompleted;
    await ref
        .read(taskRepositoryProvider)
        .setTaskCompleted(task.id, completed: nextCompleted);
    if (!mounted) {
      return;
    }

    final int remainingBefore = selectedDayTasks
        .where((Task t) => !t.isCompleted && t.id != task.id)
        .length;
    if (nextCompleted && remainingBefore == 0) {
      setState(() => _celebrationBurstKey++);
      showCreamToast(
        context,
        message: context.tr(
          'All tasks done for ${formatShortDate(selectedDate)}!',
          'Semua tugas untuk ${formatShortDate(selectedDate)} selesai!',
        ),
        actionLabel: context.tr('Review', 'Tinjauan'),
        onAction: () {
          if (GoRouter.maybeOf(context) != null) {
            context.push(AppRoutes.review);
          }
        },
      );
      return;
    }

    if (showFeedback) {
      showTaskCompletionToast(
        context,
        title: task.title,
        completed: nextCompleted,
        onUndo: () => ref
            .read(taskRepositoryProvider)
            .setTaskCompleted(task.id, completed: !nextCompleted),
      );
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
    final bool autoDiscovery = ref.watch(autoDiscoveryEnabledProvider);
    final bool showAddHotspot =
        autoDiscovery &&
        !ref.watch(
          appSettingsProvider.select(
            (AppSettings s) => s.isHotspotSeen('add_button'),
          ),
        );
    final bool showMonthHotspot =
        autoDiscovery &&
        !ref.watch(
          appSettingsProvider.select(
            (AppSettings s) => s.isHotspotSeen('month_header'),
          ),
        );
    ref.listen<int>(tourReplayRequestProvider, (int? previous, int next) {
      if (previous == null || next == previous) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeHandlePendingReplay();
      });
    });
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

    return Scaffold(
      backgroundColor: palette.surface,
      // Let task cards scroll under the floating split dock; the body carries
      // matching bottom clearance.
      extendBody: true,
      bottomNavigationBar: CreamBottomNav(
        activeIndex: 0,
        compactListenable: _navCompact,
        addButtonKey: _addButtonKey,
        showAddHotspot: showAddHotspot,
        onHotspotDismissed: () => ref
            .read(appSettingsProvider.notifier)
            .markHotspotSeen('add_button'),
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification notification) {
                if (notification.metrics.axis != Axis.vertical) {
                  return false;
                }
                final double pixels = notification.metrics.pixels;
                if (notification is ScrollUpdateNotification) {
                  final double delta = pixels - _lastScrollPixels;
                  if (pixels > 56 && delta > 3 && !_navCompact.value) {
                    _navCompact.value = true;
                  } else if ((pixels <= 16 || delta < -6) && _navCompact.value) {
                    _navCompact.value = false;
                  }
                }
                _lastScrollPixels = pixels;
                if (pixels < 0) {
                  final double extent = (-pixels).clamp(0.0, 96.0);
                  if (_pullExtent.value != extent) {
                    _pullExtent.value = extent;
                  }
                  if (extent >= _pullTriggerExtent && !_pullTriggered) {
                    _pullTriggered = true;
                    HapticFeedback.selectionClick();
                  }
                  if (notification is ScrollEndNotification && _pullTriggered) {
                    _pullTriggered = false;
                    _pullExtent.value = 0;
                    if (mounted) {
                      HapticFeedback.mediumImpact();
                      context.push(AppRoutes.taskNew);
                    }
                  }
                } else {
                  if (_pullExtent.value != 0) {
                    _pullExtent.value = 0;
                  }
                  if (notification is ScrollEndNotification) {
                    if (_pullTriggered && mounted) {
                      _pullTriggered = false;
                      HapticFeedback.mediumImpact();
                      context.push(AppRoutes.taskNew);
                    } else {
                      _pullTriggered = false;
                    }
                  }
                }
                return false;
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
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
                stats: stats,
                photoUrl: user?.photoURL,
                profileImagePath: localProfileImagePath,
                onReviewTap: () => context.push(AppRoutes.review),
                onProfileTap: user == null
                    ? null
                    : () => context.push(AppRoutes.profile),
              ),
              const SizedBox(height: AppSpacing.md),
              KeyedSubtree(
                key: _aiBarKey,
                child: AiInputBar(
                  isLoading: _parsingAi,
                  onSubmit: (String input) =>
                      _submitAiPrompt(input, categories),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              KeyedSubtree(
                key: _quickToolsKey,
                child: _QuickToolsRow(
                  energyLevel: ref.watch(
                    appSettingsProvider.select(
                      (AppSettings s) => s.energyForDate(today),
                    ),
                  ),
                  onFocusTap: () => showFocusSessionSheet(context),
                  onEnergyTap: () => _showEnergySheet(context, ref, today),
                  onMatrixTap: () => context.push(AppRoutes.matrix),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  SpotlightHotspot(
                    key: _monthHeaderKey,
                    active: showMonthHotspot,
                    offset: const Offset(-1, 0),
                    child: Tooltip(
                      message: context.tr('Open calendar', 'Buka kalender'),
                      child: Semantics(
                        button: true,
                        label: context.tr(
                          'Open calendar, ${formatMonthYear(selected)}',
                          'Buka kalender, ${formatMonthYear(selected)}',
                        ),
                        child: InkWell(
                          borderRadius: AppRadii.mdAll,
                          onTap: () {
                            if (showMonthHotspot) {
                              ref
                                  .read(appSettingsProvider.notifier)
                                  .markHotspotSeen('month_header');
                            }
                            context.push(AppRoutes.calendar);
                          },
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
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Symbols.keyboard_arrow_down,
                                  size: 16,
                                  color: palette.onSurfaceVariant,
                                ),
                              ],
                            ),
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
              const SizedBox(height: AppSpacing.xs),
              DateStrip(
                selected: selected,
                onSelect: (DateTime day) => ref
                    .read(selectedDateProvider.notifier)
                    .select(day),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatShortDate(selected),
                      style: textTheme.titleLarge?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  if (tasks.isNotEmpty && pendingCount == 0)
                    _InlineAllDoneChip(
                      burstKey: _celebrationBurstKey,
                      doneCount: tasks.length,
                      onReviewTap: () => context.push(AppRoutes.review),
                    )
                  else if (tasks.isNotEmpty)
                    AnimatedSwitcher(
                      duration: AppDurations.resolve(
                        context,
                        const Duration(milliseconds: 200),
                      ),
                      transitionBuilder: (
                        Widget child,
                        Animation<double> animation,
                      ) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.35),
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
                      child: Text(
                        context.tr(
                          '${tasks.where((Task t) => t.isCompleted).length}'
                              ' / ${tasks.length} done',
                          '${tasks.where((Task t) => t.isCompleted).length}'
                              ' / ${tasks.length} selesai',
                        ),
                        key: ValueKey<int>(
                          tasks.where((Task t) => t.isCompleted).length,
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSurfaceVariant,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ]),
          ),
        ),
        if (tasks.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(
              child: ContextualHintBanner(
                hintId: 'home_gestures',
                message: context.tr(
                  'Swipe right to finish, swipe left to delete, or hold a task for quick actions.',
                  'Geser kanan untuk selesai, geser kiri untuk hapus, atau tahan tugas untuk aksi cepat.',
                ),
              ),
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
            sliver: _AnimatedDayTaskSliver(
              tasks: tasks,
              categoryById: categoryById,
              onToggleSwipe: (Task task) => _toggleTask(
                task,
                tasks,
                selected,
                showFeedback: true,
              ),
              onToggleButton: (Task task) =>
                  _toggleTask(task, tasks, selected),
              onConfirmDelete: _confirmDelete,
              onDelete: (Task task) {
                ref.read(taskRepositoryProvider).deleteTask(task.id);
                showCreamToast(
                  context,
                  message: context.tr(
                    'Deleted "${task.title}"',
                    'Tugas "${task.title}" dihapus',
                  ),
                );
              },
              onTapTask: (Task task) => context.push(AppRoutes.task(task.id)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            CreamBottomNav.scrollClearance,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (upcoming != null) ...[
                  const SizedBox(height: AppSpacing.lg),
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
                  const SizedBox(height: AppSpacing.lg),
                  _CollapsibleMilestones(milestones: milestones),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  ),
            _PullToAddPill(pullExtent: _pullExtent, threshold: _pullTriggerExtent),
          ],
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
  Future<void> _showEnergySheet(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
  ) async {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String current = ref
        .read(appSettingsProvider)
        .energyForDate(today);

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
                  context.tr('How is your energy today?', 'Bagaimana energimu hari ini?'),
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(
                    'Pace your tasks gently without pressure.',
                    'Sesuaikan ritme tugas hari ini dengan nyaman.',
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (String value, IconData icon, String title, String hint) in [
                  (
                    'low',
                    Symbols.bedtime,
                    context.tr('Low · Take it gentle', 'Pelan · Utamakan yang penting'),
                    context.tr('Focus on 1–2 essentials today', 'Fokus 1–2 tugas utama saja'),
                  ),
                  (
                    'steady',
                    Symbols.wb_twilight,
                    context.tr('Steady · Balanced pace', 'Stabil · Ritme seimbang'),
                    context.tr('Good rhythm for deep work blocks', 'Cocok untuk blok fokus bertahap'),
                  ),
                  (
                    'high',
                    Symbols.bolt,
                    context.tr('High · Ready to roll', 'Prima · Siap gas'),
                    context.tr('Great time to tackle overdue items', 'Waktu pas tuntaskan tugas berat'),
                  ),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Material(
                      color: current == value
                          ? palette.primarySoft
                          : palette.surfaceContainerLow,
                      borderRadius: AppRadii.lgAll,
                      child: InkWell(
                        borderRadius: AppRadii.lgAll,
                        onTap: () {
                          ref
                              .read(appSettingsProvider.notifier)
                              .setDailyEnergy(
                                current == value ? '' : value,
                                today,
                              );
                          Navigator.of(sheetContext).pop();
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.lgAll,
                            border: Border.all(
                              color: current == value
                                  ? palette.primary
                                  : palette.outlineSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                color: current == value
                                    ? palette.onPrimarySoft
                                    : palette.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: textTheme.titleSmall?.copyWith(
                                        color: current == value
                                            ? palette.onPrimarySoft
                                            : palette.onSurface,
                                      ),
                                    ),
                                    Text(
                                      hint,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: current == value
                                            ? palette.onPrimarySoft
                                            : palette.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (current == value)
                                Icon(
                                  Symbols.check_circle,
                                  fill: 1,
                                  color: palette.onPrimarySoft,
                                ),
                            ],
                          ),
                        ),
                      ),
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

class _QuickToolsRow extends StatelessWidget {
  const _QuickToolsRow({
    required this.energyLevel,
    required this.onFocusTap,
    required this.onEnergyTap,
    required this.onMatrixTap,
  });

  final String energyLevel;
  final VoidCallback onFocusTap;
  final VoidCallback onEnergyTap;
  final VoidCallback onMatrixTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final (IconData energyIcon, String energyLabel) = switch (energyLevel) {
      'low' => (Symbols.bedtime, context.tr('Low energy', 'Energi pelan')),
      'steady' => (Symbols.wb_twilight, context.tr('Steady', 'Stabil')),
      'high' => (Symbols.bolt, context.tr('High energy', 'Energi prima')),
      _ => (Symbols.mood, context.tr('Check energy', 'Cek energi')),
    };

    return Row(
      children: [
        for (final (int i, IconData icon, String label, VoidCallback onTap, bool highlight) in [
          (0, Symbols.timer, context.tr('Focus', 'Fokus'), onFocusTap, false),
          (1, energyIcon, energyLabel, onEnergyTap, energyLevel.isNotEmpty),
          (2, Symbols.grid_view, context.tr('Matrix', 'Matriks'), onMatrixTap, false),
        ]) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Material(
              color: highlight ? palette.primarySoft : palette.surfaceCard,
              borderRadius: BorderRadius.circular(AppRadii.full),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.full),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: highlight ? palette.primary : palette.outlineCard,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 16,
                        color: highlight
                            ? palette.onPrimarySoft
                            : palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: textTheme.labelSmall?.copyWith(
                              color: highlight
                                  ? palette.onPrimarySoft
                                  : palette.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Animated day task sliver (`open-ui Clear 1939126436`): when a task completes
/// and sorts down, open tasks above glide smoothly into place without jumps.
class _AnimatedDayTaskSliver extends StatefulWidget {
  const _AnimatedDayTaskSliver({
    required this.tasks,
    required this.categoryById,
    required this.onToggleSwipe,
    required this.onToggleButton,
    required this.onConfirmDelete,
    required this.onDelete,
    required this.onTapTask,
  });

  final List<Task> tasks;
  final Map<String, Category> categoryById;
  final Future<void> Function(Task task) onToggleSwipe;
  final Future<void> Function(Task task) onToggleButton;
  final Future<bool> Function(Task task) onConfirmDelete;
  final void Function(Task task) onDelete;
  final void Function(Task task) onTapTask;

  @override
  State<_AnimatedDayTaskSliver> createState() => _AnimatedDayTaskSliverState();
}

class _AnimatedDayTaskSliverState extends State<_AnimatedDayTaskSliver> {
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  late List<Task> _items = List<Task>.of(widget.tasks);

  @override
  void didUpdateWidget(covariant _AnimatedDayTaskSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    final SliverAnimatedListState? list = _listKey.currentState;
    if (list == null) {
      _items = List<Task>.of(widget.tasks);
      return;
    }

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration removeDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 190);
    final Duration insertDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final Map<String, int> nextIndexById = <String, int>{
      for (int i = 0; i < widget.tasks.length; i++) widget.tasks[i].id: i,
    };

    // 1. Remove deleted tasks from the old snapshot.
    for (int i = _items.length - 1; i >= 0; i--) {
      final Task old = _items[i];
      if (!nextIndexById.containsKey(old.id)) {
        final Task removed = _items.removeAt(i);
        list.removeItem(
          i,
          (BuildContext context, Animation<double> animation) =>
              _buildRemovedItem(context, removed, animation),
          duration: removeDur,
        );
      }
    }

    // 2. Reconcile moved or updated items cleanly to match widget.tasks.
    for (int targetIndex = 0; targetIndex < widget.tasks.length; targetIndex++) {
      final Task targetTask = widget.tasks[targetIndex];
      final int existingIndex = _items.indexWhere(
        (Task item) => item.id == targetTask.id,
      );
      if (existingIndex < 0) {
        _items.insert(targetIndex, targetTask);
        list.insertItem(targetIndex, duration: insertDur);
      } else if (existingIndex == targetIndex) {
        _items[targetIndex] = targetTask;
      } else {
        final Task moved = _items.removeAt(existingIndex);
        list.removeItem(
          existingIndex,
          (BuildContext context, Animation<double> animation) =>
              _buildRemovedItem(context, moved, animation),
          duration: removeDur,
        );
        _items.insert(targetIndex, targetTask);
        list.insertItem(targetIndex, duration: insertDur);
      }
    }
  }

  Widget _buildRemovedItem(
    BuildContext context,
    Task task,
    Animation<double> animation,
  ) {
    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubic,
    );
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: curved,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: IgnorePointer(
            child: TaskCard(
              task: task,
              category: widget.categoryById[task.categoryId],
              enableQuickMenu: false,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskRow(
    BuildContext context,
    int index,
    Animation<double> animation,
  ) {
    if (index >= _items.length) {
      return const SizedBox.shrink();
    }
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Task task = _items[index];

    final Widget tile = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Dismissible(
        key: ValueKey<String>(task.id),
        direction: DismissDirection.horizontal,
        dismissThresholds: const <DismissDirection, double>{
          DismissDirection.startToEnd: 0.35,
          DismissDirection.endToStart: 0.45,
        },
        confirmDismiss: (DismissDirection direction) async {
          if (direction == DismissDirection.startToEnd) {
            HapticFeedback.mediumImpact();
            await widget.onToggleSwipe(task);
            return false;
          }
          return widget.onConfirmDelete(task);
        },
        onDismissed: (_) => widget.onDelete(task),
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: AppSpacing.lg),
          decoration: BoxDecoration(
            color: palette.successSoft,
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.success),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                task.isCompleted ? Symbols.undo : Symbols.check_circle,
                color: palette.onSuccessSoft,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                task.isCompleted
                    ? context.tr('Undo', 'Batal')
                    : context.tr('Done', 'Selesai'),
                style: textTheme.labelLarge?.copyWith(
                  color: palette.onSuccessSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        secondaryBackground: Container(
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
          category: widget.categoryById[task.categoryId],
          heroTag: 'task-hero-home-${task.id}',
          onTap: () => widget.onTapTask(task),
          onToggleComplete: () => widget.onToggleButton(task),
        ),
      ),
    );

    if (MediaQuery.disableAnimationsOf(context)) {
      return tile;
    }

    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: curved, child: tile),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverAnimatedList(
      key: _listKey,
      initialItemCount: _items.length,
      itemBuilder: _buildTaskRow,
    );
  }
}

class _ReviewPill extends StatefulWidget {
  const _ReviewPill({required this.streak, required this.onTap});

  final int streak;
  final VoidCallback onTap;

  @override
  State<_ReviewPill> createState() => _ReviewPillState();
}

class _ReviewPillState extends State<_ReviewPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.streak > 0 && !_glow.isCompleted && !_glow.isAnimating) {
      _pulseOnce();
    }
  }

  @override
  void didUpdateWidget(covariant _ReviewPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.streak > oldWidget.streak) {
      _pulseOnce();
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  void _pulseOnce() {
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _glow.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Material(
      color: palette.primarySoft,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: InkWell(
        onTap: widget.onTap,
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
                AnimatedBuilder(
                  animation: _glow,
                  builder: (BuildContext context, Widget? child) {
                    final double wave = math.sin(_glow.value * math.pi);
                    final double scale =
                        widget.streak > 0 ? 1.0 + 0.16 * wave : 1.0;
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Icon(
                    Symbols.local_fire_department,
                    size: 16,
                    fill: widget.streak > 0 ? 1 : 0,
                    color: widget.streak > 0
                        ? palette.primary
                        : palette.onPrimarySoft,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AnimatedSwitcher(
                  duration: AppDurations.resolve(
                    context,
                    const Duration(milliseconds: 180),
                  ),
                  transitionBuilder: (
                    Widget child,
                    Animation<double> animation,
                  ) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.35),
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
                  child: Text(
                    '${widget.streak}',
                    key: ValueKey<int>(widget.streak),
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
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

/// Elastic pull-down pill (Clear `1243747108`) isolated inside
/// [ValueListenableBuilder] so overscrolling at 90Hz triggers zero Home rebuilds.
class _PullToAddPill extends StatelessWidget {
  const _PullToAddPill({required this.pullExtent, required this.threshold});

  final ValueNotifier<double> pullExtent;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ValueListenableBuilder<double>(
      valueListenable: pullExtent,
      builder: (BuildContext context, double extent, _) {
        if (extent < 12) {
          return const SizedBox.shrink();
        }
        final double t = (extent / threshold).clamp(0.0, 1.0);
        final bool ready = extent >= threshold;
        return Positioned(
          top: AppSpacing.sm,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, reduceMotion ? 0 : (1 - t) * -14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: ready ? palette.primary : palette.surfaceCard,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      border: Border.all(
                        color: ready ? palette.primary : palette.outlineCard,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Symbols.add,
                          size: 16,
                          color: ready
                              ? palette.onPrimary
                              : palette.onPrimarySoft,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          ready
                              ? context.tr(
                                  'Release to add task',
                                  'Lepas untuk tambah tugas',
                                )
                              : context.tr(
                                  'Pull to add task',
                                  'Tarik untuk tambah tugas',
                                ),
                          style: textTheme.labelSmall?.copyWith(
                            color: ready
                                ? palette.onPrimary
                                : palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact inline celebration badge kept on the section header row so
/// completed days don't push the task list down the viewport.
class _InlineAllDoneChip extends StatelessWidget {
  const _InlineAllDoneChip({
    required this.burstKey,
    required this.doneCount,
    required this.onReviewTap,
  });

  final int burstKey;
  final int doneCount;
  final VoidCallback onReviewTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Duration duration = AppDurations.resolve(
      context,
      const Duration(milliseconds: 580),
    );

    return Tooltip(
      message: context.tr(
        'Open weekly review',
        'Buka tinjauan mingguan',
      ),
      child: Semantics(
        button: true,
        label: context.tr(
          '$doneCount/$doneCount cleared, open review',
          '$doneCount/$doneCount tuntas, buka tinjauan',
        ),
        child: Material(
          color: palette.successSoft,
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.full),
            onTap: onReviewTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: Border.all(color: palette.success),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey<int>(burstKey),
                    tween: Tween<double>(
                      begin: burstKey > 0 ? 0.0 : 1.0,
                      end: 1.0,
                    ),
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    builder: (
                      BuildContext context,
                      double progress,
                      Widget? child,
                    ) {
                      return SizedBox(
                        width: 24,
                        height: 24,
                        child: CustomPaint(
                          painter: _StarburstPainter(
                            progress: progress,
                            rayColor: palette.primary,
                            accentColor: palette.success,
                          ),
                          child: Center(
                            child: Transform.scale(
                              scale: burstKey > 0
                                  ? (0.85 +
                                        0.15 *
                                            Curves.elasticOut.transform(
                                              progress,
                                            ))
                                  : 1.0,
                              child: child,
                            ),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: palette.success,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Symbols.check,
                        size: 13,
                        color: palette.onSuccess,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    context.tr(
                      '$doneCount/$doneCount cleared',
                      '$doneCount/$doneCount tuntas',
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onSuccessSoft,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Symbols.chevron_right,
                    size: 16,
                    color: palette.onSuccessSoft,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarburstPainter extends CustomPainter {
  const _StarburstPainter({
    required this.progress,
    required this.rayColor,
    required this.accentColor,
  });

  final double progress;
  final Color rayColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) {
      return;
    }
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double opacity = (1 - progress).clamp(0.0, 1.0);
    final Paint paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const int rays = 8;
    for (int i = 0; i < rays; i++) {
      final double angle = (2 * math.pi * i) / rays;
      final double inner = 14 + 4 * progress;
      final double outer = inner + 6 * (1 - progress * 0.4);
      paint.color = (i.isEven ? rayColor : accentColor).withValues(
        alpha: opacity * 0.9,
      );
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarburstPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.rayColor != rayColor ||
        oldDelegate.accentColor != accentColor;
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.name,
    required this.stats,
    required this.onReviewTap,
    required this.onProfileTap,
    this.photoUrl,
    this.profileImagePath = '',
  });

  final String name;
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
          crossAxisAlignment: CrossAxisAlignment.center,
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
            const SizedBox(width: AppSpacing.sm),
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
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineSmall?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: context.tr('Search tasks', 'Cari tugas'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.push(AppRoutes.search),
              icon: Icon(
                Symbols.search,
                color: palette.onSurfaceVariant,
              ),
            ),
            IconButton(
              tooltip: context.tr('Settings', 'Pengaturan'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.push(AppRoutes.settings),
              icon: Icon(
                Symbols.settings,
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Tooltip(
              message: context.tr(
                'Open weekly review',
                'Buka tinjauan mingguan',
              ),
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
        if (!focusTimer.isDefault) ...[
          const SizedBox(height: AppSpacing.sm),
          _ActiveFocusPulsePill(
            focusTimer: focusTimer,
            onTap: () => showFocusSessionSheet(context),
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

/// Breathing pill (`open-ui Gentler Streak 1611720064`) shown only while a
/// focus timer is active, pausing animation automatically when stopped or
/// under system Reduced Motion.
class _ActiveFocusPulsePill extends StatefulWidget {
  const _ActiveFocusPulsePill({
    required this.focusTimer,
    required this.onTap,
  });

  final FocusTimerState focusTimer;
  final VoidCallback onTap;

  @override
  State<_ActiveFocusPulsePill> createState() => _ActiveFocusPulsePillState();
}

class _ActiveFocusPulsePillState extends State<_ActiveFocusPulsePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _ActiveFocusPulsePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final bool shouldPulse =
        widget.focusTimer.running && !MediaQuery.disableAnimationsOf(context);
    if (shouldPulse && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!shouldPulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Tooltip(
      message: widget.focusTimer.running
          ? context.tr('Pause focus timer', 'Jeda timer fokus')
          : context.tr('Resume focus timer', 'Lanjutkan timer fokus'),
      child: Semantics(
        button: true,
        label: context.tr(
          'Focus timer ${widget.focusTimer.formatted}',
          'Timer fokus ${widget.focusTimer.formatted}',
        ),
        child: Material(
          color: palette.primarySoft,
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.full),
            onTap: widget.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (BuildContext context, _) {
                        final double scale = widget.focusTimer.running
                            ? 0.9 + 0.3 * _pulse.value
                            : 1.0;
                        final double alpha = widget.focusTimer.running
                            ? 0.65 + 0.35 * _pulse.value
                            : 0.7;
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: palette.primary.withValues(alpha: alpha),
                              shape: BoxShape.circle,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      widget.focusTimer.running
                          ? Symbols.pause
                          : Symbols.play_arrow,
                      size: 16,
                      color: palette.onPrimarySoft,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      widget.focusTimer.formatted,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.onPrimarySoft,
                        fontWeight: FontWeight.w700,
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
    );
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

/// Collapsible milestones accordion (`open-ui Amie 1317709420`) keeping the
/// Home viewport airy until the user wants per-category progress.
class _CollapsibleMilestones extends StatefulWidget {
  const _CollapsibleMilestones({required this.milestones});

  final List<_Milestone> milestones;

  @override
  State<_CollapsibleMilestones> createState() => _CollapsibleMilestonesState();
}

class _CollapsibleMilestonesState extends State<_CollapsibleMilestones> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int totalDone = widget.milestones.fold<int>(
      0,
      (int sum, _Milestone m) => sum + m.done,
    );
    final int totalAll = widget.milestones.fold<int>(
      0,
      (int sum, _Milestone m) => sum + m.total,
    );
    final int pct = totalAll == 0 ? 0 : ((totalDone / totalAll) * 100).round();

    return Material(
      color: palette.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.lgAll,
        side: BorderSide(color: palette.outlineCard),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            label: context.tr(
              'Milestones, $totalDone of $totalAll completed, $pct percent',
              'Pencapaian, $totalDone dari $totalAll selesai, $pct persen',
            ),
            child: InkWell(
              borderRadius: _expanded
                  ? const BorderRadius.vertical(
                      top: Radius.circular(AppRadii.lg),
                    )
                  : AppRadii.lgAll,
              onTap: () => setState(() => _expanded = !_expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Symbols.flag,
                        size: 18,
                        color: palette.onPrimarySoft,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          context.tr('Milestones', 'Pencapaian'),
                          style: textTheme.titleSmall?.copyWith(
                            color: palette.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '$totalDone/$totalAll · $pct%',
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.onSuccessSoft,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: AppDurations.resolve(
                          context,
                          AppDurations.stateChange,
                        ),
                        curve: Curves.easeOutCubic,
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
              const Duration(milliseconds: 220),
            ),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Divider(color: palette.outlineSubtle, height: 16),
                        for (int index = 0;
                            index < widget.milestones.length;
                            index++) ...[
                          if (index > 0) const SizedBox(height: AppSpacing.md),
                          _MilestoneRow(milestone: widget.milestones[index]),
                        ],
                      ],
                    ),
                  ),
          ),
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
