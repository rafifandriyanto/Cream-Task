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
import '../../../domain/entities/habit_streak.dart';
import '../../providers/app_providers.dart';

/// Daily habit checklist with a rolling week and per-habit streaks.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  static const int visibleDays = 7;

  Future<void> _addHabit(BuildContext context, WidgetRef ref) async {
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => const _AddHabitDialog(),
    );
    if (name == null || name.trim().isEmpty) {
      return;
    }
    await ref.read(habitRepositoryProvider).createHabit(name);
  }

  Future<void> _deleteHabit(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
  ) async {
    final AppPalette palette = context.palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(context.tr('Delete habit?', 'Hapus kebiasaan?')),
        content: Text(
          context.tr(
            'Delete "${habit.name}" and its history? This cannot be undone.',
            'Hapus "${habit.name}" dan riwayatnya? Tidak bisa dibatalkan.',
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
      ),
    );
    if (confirmed != true) {
      return;
    }
    await ref.read(habitRepositoryProvider).deleteHabit(habit.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AsyncValue<List<Habit>> habitsAsync = ref.watch(habitsProvider);
    final List<Habit> habits = habitsAsync.value ?? const <Habit>[];
    final List<HabitEntry> entries =
        ref.watch(habitEntriesProvider).value ?? const <HabitEntry>[];
    final DateTime today = startOfDay(DateTime.now());

    final Map<String, Set<DateTime>> doneByHabit = <String, Set<DateTime>>{};
    for (final HabitEntry entry in entries) {
      (doneByHabit[entry.habitId] ??= <DateTime>{}).add(startOfDay(entry.day));
    }

    final List<DateTime> days = <DateTime>[
      for (int offset = visibleDays - 1; offset >= 0; offset--)
        addDays(today, -offset),
    ];

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        title: Text(context.tr('Habits', 'Kebiasaan')),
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
        actions: [
          IconButton(
            tooltip: context.tr('Add habit', 'Tambah kebiasaan'),
            onPressed: () => _addHabit(context, ref),
            icon: Icon(Symbols.add, color: palette.onSurface),
          ),
        ],
      ),
      body: SafeArea(
        child: habitsAsync.isLoading && habits.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : habits.isEmpty
            ? _EmptyHabits(onAdd: () => _addHabit(context, ref))
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  0,
                  AppSpacing.pageMargin,
                  AppSpacing.section,
                ),
                children: [
                  Text(
                    context.tr(
                      'Tap a day to check it off. Streaks count back from today.',
                      'Ketuk hari untuk centang. Streak dihitung mundur dari hari ini.',
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final Habit habit in habits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _HabitCard(
                        habit: habit,
                        days: days,
                        doneDays: doneByHabit[habit.id] ?? <DateTime>{},
                        onToggleDay: (DateTime day, bool done) => ref
                            .read(habitRepositoryProvider)
                            .setDone(
                              habitId: habit.id,
                              day: day,
                              done: done,
                            ),
                        onDelete: () => _deleteHabit(context, ref, habit),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.days,
    required this.doneDays,
    required this.onToggleDay,
    required this.onDelete,
  });

  final Habit habit;
  final List<DateTime> days;
  final Set<DateTime> doneDays;
  final void Function(DateTime day, bool done) onToggleDay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int streak = habitStreak(doneDays, today: days.last);
    final int weekDone = days.where(doneDays.contains).length;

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Symbols.local_fire_department,
                          size: 14,
                          color: streak > 0
                              ? palette.primary
                              : palette.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            streak == 0
                                ? context.tr('No streak yet', 'Belum ada streak')
                                : context.tr(
                                    '$streak day${streak == 1 ? '' : 's'} streak',
                                    'Streak $streak hari',
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            context.tr(
                              '· $weekDone/${days.length} this week',
                              '· $weekDone/${days.length} minggu ini',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('Delete habit', 'Hapus kebiasaan'),
                onPressed: onDelete,
                icon: Icon(
                  Symbols.delete_outline,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final DateTime day in days)
                Expanded(
                  child: _DayToggle(
                    day: day,
                    done: doneDays.contains(day),
                    isToday: isSameDay(day, days.last),
                    onTap: () =>
                        onToggleDay(day, !doneDays.contains(day)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.day,
    required this.done,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final bool done;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      checked: done,
      label:
          '${weekdayShort(day.weekday)} ${day.day} '
          '${monthShort(day.month)}, ${done ? context.tr('done', 'selesai') : context.tr('not done', 'belum')}',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.mdAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  weekdayShort(day.weekday).substring(0, 1),
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: AppDurations.resolve(
                    context,
                    AppDurations.stateChange,
                  ),
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? palette.success : AppColors.transparent,
                    border: Border.all(
                      color: done
                          ? palette.success
                          : (isToday ? palette.primary : palette.outlineCard),
                      width: isToday && !done ? 1.5 : 1,
                    ),
                  ),
                  child: done
                      ? Icon(
                          Symbols.check,
                          size: 18,
                          color: palette.onSuccess,
                        )
                      : Text(
                          '${day.day}',
                          style: textTheme.labelSmall?.copyWith(
                            color: isToday
                                ? palette.onPrimarySoft
                                : palette.onSurfaceVariant,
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

class _EmptyHabits extends StatelessWidget {
  const _EmptyHabits({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.primarySoft,
                borderRadius: AppRadii.lgAll,
              ),
              child: Icon(
                Symbols.eco,
                color: palette.onPrimarySoft,
                size: 26,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.tr('No habits yet', 'Belum ada kebiasaan'),
              style: textTheme.titleMedium?.copyWith(
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr(
                'Small daily wins add up. Start with one habit.',
                'Kebiasaan kecil setiap hari berarti. Mulai dengan satu.',
              ),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Symbols.add, size: 18),
              label: Text(context.tr('Add habit', 'Tambah kebiasaan')),
              style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddHabitDialog extends StatefulWidget {
  const _AddHabitDialog();

  @override
  State<_AddHabitDialog> createState() => _AddHabitDialogState();
}

class _AddHabitDialogState extends State<_AddHabitDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String value = _controller.text.trim();
    if (value.isEmpty) {
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('New habit', 'Kebiasaan baru')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 40,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: context.tr('Habit name', 'Nama kebiasaan'),
          hintText: context.tr('Read 10 pages', 'Baca 10 halaman'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Cancel', 'Batal')),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size(96, 48),
          ),
          child: Text(context.tr('Save', 'Simpan')),
        ),
      ],
    );
  }
}
