import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/entities/stats_snapshot.dart';
import '../../providers/app_providers.dart';

/// Celebration & daily progress summary (`success_goals`).
class SuccessScreen extends ConsumerStatefulWidget {
  const SuccessScreen({super.key, this.onShareSummary});

  /// Optional test hook overriding the OS share sheet.
  final Future<void> Function(String summary)? onShareSummary;

  @override
  ConsumerState<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends ConsumerState<SuccessScreen> {
  static const int _pomodoroSeconds = 25 * 60;

  int _remainingSeconds = _pomodoroSeconds;
  Timer? _timer;

  bool get _running => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }
    if (_remainingSeconds == 0) {
      _remainingSeconds = _pomodoroSeconds;
    }
    setState(() {
      _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_remainingSeconds > 1) {
          setState(() => _remainingSeconds--);
        } else {
          timer.cancel();
          setState(() {
            _remainingSeconds = 0;
            _timer = null;
          });
        }
      });
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _remainingSeconds = _pomodoroSeconds;
    });
  }

  Future<void> _shareSummary({
    required StatsSnapshot stats,
    required int tasksDone,
    required int xpEarned,
  }) async {
    final String summary =
        'CreamTask Progress: ${stats.streak} Day Streak, '
        '$tasksDone Tasks Done ($xpEarned XP earned today), '
        'Level ${stats.level} (${stats.totalXp} XP total)!';
    final Future<void> Function(String)? custom = widget.onShareSummary;
    if (custom != null) {
      await custom(summary);
      return;
    }
    try {
      await SharePlus.instance.share(
        ShareParams(text: summary, subject: 'My CreamTask Progress'),
      );
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not open share sheet.')),
        );
    }
  }

  String _formatTimer(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final StatsSnapshot stats =
        ref.watch(statsProvider).value ??
        const StatsSnapshot(
          totalXp: 0,
          level: 1,
          xpIntoLevel: 0,
          streak: 0,
        );
    final DailyStat? todayStat = ref.watch(todayStatProvider).value;
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];

    final DateTime today = startOfDay(DateTime.now());
    final List<Task> dueToday = allTasks
        .where((Task t) => isSameDay(t.dueDate, today))
        .toList();
    final int dueTodayDone = dueToday.where((Task t) => t.isCompleted).length;
    final bool allTodayDone =
        dueToday.isNotEmpty && dueTodayDone == dueToday.length;

    final int tasksDoneToday =
        todayStat?.tasksCompleted ??
        allTasks
            .where(
              (Task t) =>
                  t.isCompleted &&
                  t.completedAt != null &&
                  isSameDay(t.completedAt!, today),
            )
            .length;
    final int xpEarnedToday = todayStat?.xpEarned ?? 0;

    final String headline = allTodayDone
        ? 'Congratulations!'
        : (tasksDoneToday > 0 ? 'Great momentum!' : 'Your daily goals');
    final String subtitle = allTodayDone
        ? 'You have completed all the tasks today'
        : dueToday.isNotEmpty
        ? '$dueTodayDone of ${dueToday.length} tasks due today completed'
        : 'Level ${stats.level} · ${stats.totalXp} XP lifetime';

    return Scaffold(
      backgroundColor: palette.surface,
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
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                    icon: Icon(
                      Symbols.chevron_left,
                      color: palette.onSurface,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Goals',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: Icon(
                      Symbols.settings,
                      color: palette.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                ),
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        border: Border.all(color: palette.outlineCard),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Symbols.local_fire_department,
                            fill: 1,
                            size: 16,
                            color: palette.onPrimarySoft,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${stats.streak} Day Streak',
                            style: textTheme.labelMedium?.copyWith(
                              color: palette.onPrimarySoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Image.asset(
                      'assets/images/trophy.png',
                      height: 176,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        width: 128,
                        height: 128,
                        decoration: BoxDecoration(
                          color: palette.primarySoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.outlineCard),
                        ),
                        child: Icon(
                          Symbols.emoji_events,
                          fill: 1,
                          size: 64,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium?.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _StatBox(
                            icon: Symbols.check_circle,
                            iconBg: palette.successSoft,
                            iconColor: palette.onSuccessSoft,
                            label: '$tasksDoneToday Tasks Done',
                            caption: 'Today',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _StatBox(
                            icon: Symbols.star,
                            iconBg: palette.primarySoft,
                            iconColor: palette.onPrimarySoft,
                            label: '$xpEarnedToday XP Earned',
                            caption: 'Lv ${stats.level} · ${stats.totalXp} XP',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      borderRadius: AppRadii.lgAll,
                      border: Border.all(color: palette.outlineCard),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pomodoro Focus',
                                style: textTheme.labelMedium?.copyWith(
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                _formatTimer(_remainingSeconds),
                                style: AppTypography.headlineLgMobile.copyWith(
                                  color: palette.onSurface,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_remainingSeconds != _pomodoroSeconds)
                          IconButton(
                            tooltip: 'Reset timer',
                            onPressed: _resetTimer,
                            icon: Icon(
                              Symbols.refresh,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        Material(
                          color: palette.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _toggleTimer,
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                _running ? Symbols.pause : Symbols.play_arrow,
                                fill: 1,
                                color: palette.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.outlineSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _shareSummary(
                      stats: stats,
                      tasksDone: tasksDoneToday,
                      xpEarned: xpEarnedToday,
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: palette.surfaceCard,
                      side: BorderSide(color: palette.primary),
                    ),
                    child: const Text('Share'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () => context.push(AppRoutes.taskNew),
                    child: const Text('Create New Task'),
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

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.caption,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String caption;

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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, fill: 1, size: 22, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
