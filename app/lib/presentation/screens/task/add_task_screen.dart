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
import '../../../data/services/ai_task_parser.dart';
import '../../../data/services/notification_service.dart';
import '../../../domain/entities/parsed_task.dart';
import '../../../domain/entities/recurrence_rule.dart';
import '../../../domain/entities/task_priority.dart';
import '../../providers/app_providers.dart';
import '../../widgets/circular_reminder_dial.dart';
import '../../widgets/cream_bottom_nav.dart';
import '../../widgets/cream_toast.dart';
import '../../widgets/feature_discovery.dart';
import '../../widgets/tap_ripple.dart';

/// Create or edit a task. Presented as a bottom sheet over Home.
class AddTaskScreen extends ConsumerStatefulWidget {
  const AddTaskScreen({
    super.key,
    this.initial,
    this.editing,
    this.usedOfflineFallback = false,
    this.initialDueDate,
  });

  /// Values pre-filled from the natural-language bar.
  final ParsedTask? initial;

  /// Task being edited, if any.
  final Task? editing;

  /// Whether [initial] came from the deterministic offline fallback.
  final bool usedOfflineFallback;

  /// Due date used when there is no [editing] task or [initial] parse result.
  /// Production leaves this null and falls back to [_defaultDueDate]; tests pin
  /// it so weekday-specific assertions do not depend on the wall clock.
  final DateTime? initialDueDate;

  @override
  ConsumerState<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends ConsumerState<AddTaskScreen> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  final TextEditingController _ai = TextEditingController();
  final FocusNode _titleFocus = FocusNode();

  late DateTime _dueDate;
  late TaskPriority _priority;
  late RecurrenceRule _recurrence;
  late int _recurrenceDays;
  late int _recurrenceMonthDay;
  String? _categoryId;
  List<String> _labels = <String>[];
  int? _reminderMinutes;
  bool _saving = false;
  bool _parsingAi = false;
  bool? _usedGeminiResult;
  bool _categoryResolved = false;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final Task? editing = widget.editing;
    final ParsedTask? initial = widget.initial;

    _title = TextEditingController(
      text: editing?.title ?? initial?.title ?? '',
    );
    _description = TextEditingController(text: editing?.description ?? '');
    _dueDate =
        editing?.dueDate ??
        initial?.dueDate ??
        widget.initialDueDate ??
        _defaultDueDate();
    _priority = editing != null
        ? TaskPriority.fromValue(editing.priority)
        : (initial?.priority ?? TaskPriority.medium);
    _categoryId = editing?.categoryId;
    _labels =
        editing?.labels
            ?.split(',')
            .map((String value) => value.trim())
            .where((String value) => value.isNotEmpty)
            .toList() ??
        List<String>.from(initial?.labels ?? const <String>[]);
    _recurrence = editing != null
        ? RecurrenceRule.fromValue(editing.recurrenceRule)
        : (initial?.recurrence ?? RecurrenceRule.none);
    _recurrenceDays = editing?.recurrenceDays ?? 0;
    _recurrenceMonthDay = editing?.recurrenceMonthDay ?? 0;
    if (_recurrence == RecurrenceRule.weeklyDays && _recurrenceDays == 0) {
      _recurrenceDays = 1 << (_dueDate.weekday - 1);
    }
    if (_recurrence == RecurrenceRule.monthly && _recurrenceMonthDay == 0) {
      _recurrenceMonthDay = _dueDate.day;
    }
    _reminderMinutes =
        editing?.reminderOffsetMinutes ?? initial?.reminderOffsetMinutes;

    if (widget.usedOfflineFallback || (initial?.usedOfflineFallback ?? false)) {
      _usedGeminiResult = false;
    } else if (initial != null) {
      _usedGeminiResult = true;
    }
  }

  /// Picks a sensible upcoming default hour so afternoon/evening tasks don't
  /// silently default to 09:00 in the past.
  static DateTime _defaultDueDate() {
    final DateTime now = DateTime.now();
    if (now.hour < 9) {
      return DateTime(now.year, now.month, now.day, 9);
    }
    if (now.hour < 23) {
      return DateTime(now.year, now.month, now.day, now.hour + 1);
    }
    final DateTime tomorrow = addDays(startOfDay(now), 1);
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _ai.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _applyParsed(String input) async {
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      showCreamToast(
        context,
        message: context.tr(
          "Describe a task first, e.g. 'Meeting besok jam 3 sore'.",
          "Jelaskan dulu tugasnya, mis. 'Meeting besok jam 3 sore'.",
        ),
      );
      return;
    }

    final List<Category> categories =
        ref.read(categoriesProvider).value ?? const <Category>[];
    setState(() => _parsingAi = true);
    try {
      final AiParseResult result = await ref
          .read(aiTaskParserProvider)
          .parseTask(
            trimmed,
            categoryNames: categories.map((Category c) => c.name).toList(),
          );
      if (!mounted) {
        return;
      }
      final ParsedTask parsed = result.task;
      setState(() {
        _usedGeminiResult = result.usedGemini;
        _titleError = null;
        if (parsed.title.isNotEmpty) {
          _title.text = parsed.title;
        }
        if (parsed.dueDate != null) {
          _dueDate = parsed.dueDate!;
        }
        _priority = parsed.priority;
        _recurrence = parsed.recurrence;
        _reminderMinutes = parsed.reminderOffsetMinutes;
        _categoryResolved = true;
        final String? name = parsed.categoryName;
        if (name != null) {
          for (final Category category in categories) {
            if (category.name.toLowerCase() == name.toLowerCase()) {
              _categoryId = category.id;
              break;
            }
          }
        }
        _labels = List<String>.from(parsed.labels);
      });
    } finally {
      if (mounted) {
        setState(() => _parsingAi = false);
      }
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _dueDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dueDate.hour,
        _dueDate.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _dueDate = DateTime(
        _dueDate.year,
        _dueDate.month,
        _dueDate.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  /// Shows the in-app rationale before the OS notification prompt, but only
  /// while reminders are still disabled.
  Future<void> _ensureReminderPermission() async {
    final NotificationService notifications = ref.read(
      notificationServiceProvider,
    );
    if (await notifications.notificationsAllowed()) {
      return;
    }
    if (!mounted) {
      return;
    }
    final bool allow =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => const _ReminderPermissionDialog(),
        ) ??
        false;
    if (allow) {
      await notifications.requestPermissions();
    }
  }

  bool get _isReminderInPast {
    final int? offset = _reminderMinutes;
    if (offset == null) {
      return false;
    }
    final DateTime fireAt = _dueDate.subtract(Duration(minutes: offset));
    return !fireAt.isAfter(DateTime.now());
  }

  Future<void> _save() async {
    final String title = _title.text.trim();
    if (title.isEmpty) {
      setState(
        () => _titleError = context.tr(
          'Give the task a title.',
          'Beri judul tugas.',
        ),
      );
      _titleFocus.requestFocus();
      showCreamToast(
        context,
        message: context.tr('Give the task a title.', 'Beri judul tugas.'),
        isError: true,
      );
      return;
    }

    if (_reminderMinutes != null) {
      await _ensureReminderPermission();
      if (!mounted) {
        return;
      }
    }

    setState(() => _saving = true);
    final repo = ref.read(taskRepositoryProvider);
    try {
      if (widget.editing != null) {
        await repo.editTask(
          widget.editing!.id,
          title: title,
          dueDate: _dueDate,
          description: _description.text,
          priority: _priority,
          categoryId: _categoryId,
          recurrence: _recurrence,
          recurrenceDays: _recurrence == RecurrenceRule.weeklyDays
              ? _recurrenceDays
              : 0,
          recurrenceMonthDay: _recurrence == RecurrenceRule.monthly
              ? _recurrenceMonthDay
              : 0,
          reminderOffsetMinutes: _reminderMinutes,
          labels: _labels.isEmpty ? null : _labels.join(','),
        );
      } else {
        await repo.createTask(
          title: title,
          dueDate: _dueDate,
          description: _description.text,
          priority: _priority,
          categoryId: _categoryId,
          recurrence: _recurrence,
          recurrenceDays: _recurrence == RecurrenceRule.weeklyDays
              ? _recurrenceDays
              : 0,
          recurrenceMonthDay: _recurrence == RecurrenceRule.monthly
              ? _recurrenceMonthDay
              : 0,
          reminderOffsetMinutes: _reminderMinutes,
          labels: _labels.isEmpty ? null : _labels.join(','),
        );
      }
      if (mounted) {
        context.pop();
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    if (!_categoryResolved && categories.isNotEmpty) {
      _categoryResolved = true;
      final String? name = widget.initial?.categoryName;
      if (name != null) {
        for (final Category category in categories) {
          if (category.name.toLowerCase() == name.toLowerCase()) {
            _categoryId = category.id;
            break;
          }
        }
      }
    }

    Category? selectedCategory;
    for (final Category category in categories) {
      if (category.id == _categoryId) {
        selectedCategory = category;
        break;
      }
    }

    return Scaffold(
      backgroundColor: palette.scrim.withValues(alpha: 0.72),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.90,
              ),
            child: HeroMode(
              enabled:
                  widget.editing == null &&
                  !MediaQuery.disableAnimationsOf(context),
              child: Hero(
                tag: newTaskHeroTag,
                child: Material(
                  color: palette.surface,
                  borderRadius: AppRadii.sheetTop,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.surfaceContainerLow,
                      borderRadius: AppRadii.sheetTop,
                      border: Border(
                        bottom: BorderSide(color: palette.outlineSubtle),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: palette.outlineSubtle,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageMargin,
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.editing != null
                                      ? context.tr('Edit task', 'Edit tugas')
                                      : context.tr(
                                          'New task',
                                          'Tugas baru',
                                        ),
                                  style: textTheme.titleLarge?.copyWith(
                                    color: palette.onSurface,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => context.pop(),
                                icon: Icon(
                                  Symbols.close,
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AiBox(
                            controller: _ai,
                            isLoading: _parsingAi,
                            usedGemini: _usedGeminiResult,
                            onParse: _applyParsed,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            controller: _title,
                            focusNode: _titleFocus,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (String value) {
                              if (_titleError != null &&
                                  value.trim().isNotEmpty) {
                                setState(() => _titleError = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: context.tr('Title', 'Judul'),
                              hintText: context.tr(
                                'What needs doing?',
                                'Apa yang perlu dilakukan?',
                              ),
                              errorText: _titleError,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            controller: _description,
                            minLines: 1,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: context.tr('Notes', 'Catatan'),
                              hintText: context.tr(
                                'Optional details',
                                'Detail opsional',
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: _PickerButton(
                                  icon: Symbols.calendar_month,
                                  label: formatShortDate(_dueDate),
                                  onTap: _pickDate,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _PickerButton(
                                  icon: Symbols.schedule,
                                  label: formatTimeHm(_dueDate),
                                  onTap: _pickTime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _FieldLabel(context.tr('Priority', 'Prioritas')),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            children:
                                <TaskPriority>[
                                  TaskPriority.low,
                                  TaskPriority.medium,
                                  TaskPriority.high,
                                ].map((TaskPriority value) {
                                  return _PriorityPill(
                                    priority: value,
                                    label: _priorityLabel(value),
                                    selected: _priority == value,
                                    onTap: () =>
                                        setState(() => _priority = value),
                                  );
                                }).toList(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _FieldLabel(context.tr('Category', 'Kategori')),
                          const SizedBox(height: AppSpacing.sm),
                          ContextualHintBanner(
                            hintId: 'add_task_category',
                            message: context.tr(
                              'Tip: tap Category to pick or clear one, or tap New to create your own.',
                              'Tips: ketuk Kategori untuk memilih atau menghapus, atau ketuk Baru untuk membuat kategori sendiri.',
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _CategorySelector(
                                  label:
                                      selectedCategory?.name ??
                                      context.tr(
                                        'No category',
                                        'Tanpa kategori',
                                      ),
                                  swatchColor: selectedCategory == null
                                      ? null
                                      : colorFromHex(
                                          selectedCategory.colorHex,
                                        ),
                                  onTap: _openCategoryPicker,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              OutlinedButton.icon(
                                key: const ValueKey<String>(
                                  'category-new-button',
                                ),
                                onPressed: _openNewCategorySheet,
                                icon: const Icon(Symbols.add, size: 18),
                                label: Text(context.tr('New', 'Baru')),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(64, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  foregroundColor: palette.onSurface,
                                  side: BorderSide(color: palette.outlineCard),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadii.mdAll,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_labels.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _FieldLabel(context.tr('Labels', 'Label')),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: _labels.map((String label) {
                                return _Pill(
                                  label: label,
                                  selected: true,
                                  onTap: () =>
                                      setState(() => _labels.remove(label)),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          _FieldLabel(context.tr('Repeat', 'Ulangi')),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            // Five pills wrap to a second row on phones; without
                            // runSpacing "Bulanan"/"Monthly" touches the row above.
                            runSpacing: AppSpacing.sm,
                            children: RecurrenceRule.values.map((
                              RecurrenceRule value,
                            ) {
                              return _Pill(
                                label: _recurrenceLabel(value),
                                selected: _recurrence == value,
                                onTap: () => setState(() {
                                  _recurrence = value;
                                  if (value == RecurrenceRule.weeklyDays &&
                                      _recurrenceDays == 0) {
                                    _recurrenceDays =
                                        1 << (_dueDate.weekday - 1);
                                  }
                                  if (value == RecurrenceRule.monthly &&
                                      _recurrenceMonthDay == 0) {
                                    _recurrenceMonthDay = _dueDate.day;
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          AnimatedSize(
                            duration: AppDurations.resolve(
                              context,
                              const Duration(milliseconds: 210),
                            ),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_recurrence == RecurrenceRule.weeklyDays) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    children: List<Widget>.generate(7, (
                                      int index,
                                    ) {
                                      final int bit = 1 << index;
                                      return Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            left: index == 0 ? 0 : 2,
                                            right: index == 6 ? 0 : 2,
                                          ),
                                          child: _WeekdayGridButton(
                                            label: _weekdayLabel(index + 1),
                                            selected:
                                                (_recurrenceDays & bit) != 0,
                                            onTap: () => setState(() {
                                              _recurrenceDays ^= bit;
                                              if (_recurrenceDays == 0) {
                                                _recurrenceDays =
                                                    1 << (_dueDate.weekday - 1);
                                              }
                                            }),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                                if (_recurrence == RecurrenceRule.monthly) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  _FieldLabel(
                                    context.tr('Day of month', 'Tanggal'),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.surface,
                                      borderRadius: AppRadii.mdAll,
                                      border: Border.all(
                                        color: palette.outlineSubtle,
                                      ),
                                    ),
                                    child: DropdownButton<int>(
                                      value: _recurrenceMonthDay.clamp(1, 31),
                                      isExpanded: true,
                                      underline: const SizedBox.shrink(),
                                      borderRadius: AppRadii.mdAll,
                                      items:
                                          List<DropdownMenuItem<int>>.generate(
                                            31,
                                            (int index) =>
                                                DropdownMenuItem<int>(
                                                  value: index + 1,
                                                  child: Text('${index + 1}'),
                                                ),
                                          ),
                                      onChanged: (int? value) {
                                        if (value == null) {
                                          return;
                                        }
                                        setState(
                                          () => _recurrenceMonthDay = value,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ContextualHintBanner(
                            hintId: 'add_task_dial',
                            icon: Symbols.timer,
                            message: context.tr(
                              'Tip: tap Custom... to pick a reminder on the circular dial or fine-tune with −5/+5.',
                              'Tips: ketuk Kustom... untuk atur pengingat lewat dial bulat atau pakai −5/+5.',
                            ),
                          ),
                          _FieldLabel(context.tr('Reminder', 'Pengingat')),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final int? value in _reminderPresets)
                                _Pill(
                                  label: _reminderLabel(value),
                                  selected: _reminderMinutes == value,
                                  onTap: () =>
                                      setState(() => _reminderMinutes = value),
                                ),
                              if (_hasCustomReminder)
                                _Pill(
                                  label: formatReminderDuration(
                                    _reminderMinutes!,
                                  ),
                                  selected: true,
                                  onTap: _pickCustomReminder,
                                ),
                              _Pill(
                                label: context.tr('Custom...', 'Kustom...'),
                                selected: false,
                                onTap: _pickCustomReminder,
                              ),
                            ],
                          ),
                          if (_isReminderInPast) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: palette.dangerSoft,
                                borderRadius: AppRadii.mdAll,
                                border: Border.all(color: palette.danger),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Symbols.warning,
                                    size: 16,
                                    color: palette.onDangerSoft,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                        'Reminder time has already passed. Pick a later date or time.',
                                        'Waktu pengingat sudah lewat. Pilih tanggal atau waktu yang lebih lambat.',
                                      ),
                                      style: textTheme.labelSmall?.copyWith(
                                        color: palette.onDangerSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      AppSpacing.md + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.onPrimary,
                              ),
                            )
                          : const Icon(Symbols.check),
                      label: Text(
                        widget.editing != null
                            ? context.tr('Save changes', 'Simpan perubahan')
                            : context.tr('Create task', 'Buat tugas'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
          ),
        ),
        ),
      ),
    );
  }

  static const List<int?> _reminderPresets = <int?>[
    null,
    0,
    15,
    30,
  ];

  bool get _hasCustomReminder =>
      _reminderMinutes != null && !_reminderPresets.contains(_reminderMinutes);

  String _reminderLabel(int? value) {
    if (value == null) {
      return context.tr('None', 'Tanpa');
    }
    if (value == 0) {
      return context.tr('At time', 'Saat jatuh tempo');
    }
    return formatReminderDuration(value);
  }

  Future<void> _pickCustomReminder() async {
    final int? picked = await showCircularReminderDial(
      context,
      initialMinutes: (_reminderMinutes != null && _reminderMinutes! > 0)
          ? _reminderMinutes!
          : 20,
    );
    if (picked != null && mounted) {
      setState(() => _reminderMinutes = picked);
    }
  }

  Future<void> _openNewCategorySheet() async {
    final Category? created = await showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.palette.surfaceCard,
      showDragHandle: true,
      builder: (_) => const _NewCategorySheet(),
    );
    if (created == null || !mounted) {
      return;
    }
    setState(() => _categoryId = created.id);
    showCreamToast(
      context,
      message: context.tr(
        'Added category "${created.name}"',
        'Kategori "${created.name}" ditambahkan',
      ),
    );
  }

  Future<void> _openCategoryPicker() async {
    final _CategoryPickerResult? result =
        await showModalBottomSheet<_CategoryPickerResult>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: context.palette.surfaceCard,
          showDragHandle: true,
          builder: (_) => _CategoryPickerSheet(selectedId: _categoryId),
        );
    if (result == null || !mounted) {
      return;
    }
    if (result.createNew) {
      await _openNewCategorySheet();
      return;
    }
    setState(() => _categoryId = result.categoryId);
  }

  static String _priorityLabel(TaskPriority value) {
    return switch (value) {
      TaskPriority.low => AppLanguage.tr('Low', 'Rendah'),
      TaskPriority.medium => AppLanguage.tr('Medium', 'Sedang'),
      TaskPriority.high => AppLanguage.tr('High', 'Tinggi'),
    };
  }

  static String _recurrenceLabel(RecurrenceRule value) {
    return switch (value) {
      RecurrenceRule.none => AppLanguage.tr('Never', 'Tidak pernah'),
      RecurrenceRule.daily => AppLanguage.tr('Daily', 'Harian'),
      RecurrenceRule.weekly => AppLanguage.tr('Weekly', 'Mingguan'),
      RecurrenceRule.weeklyDays => AppLanguage.tr(
        'Custom days',
        'Hari tertentu',
      ),
      RecurrenceRule.monthly => AppLanguage.tr('Monthly', 'Bulanan'),
    };
  }

  static String _weekdayLabel(int weekday) {
    return switch (weekday) {
      DateTime.monday => AppLanguage.tr('Mon', 'Sen'),
      DateTime.tuesday => AppLanguage.tr('Tue', 'Sel'),
      DateTime.wednesday => AppLanguage.tr('Wed', 'Rab'),
      DateTime.thursday => AppLanguage.tr('Thu', 'Kam'),
      DateTime.friday => AppLanguage.tr('Fri', 'Jum'),
      DateTime.saturday => AppLanguage.tr('Sat', 'Sab'),
      _ => AppLanguage.tr('Sun', 'Min'),
    };
  }
}

class _ReminderPermissionDialog extends StatelessWidget {
  const _ReminderPermissionDialog();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      backgroundColor: palette.surface,
      icon: Icon(Symbols.notifications_active, color: palette.primary),
      title: Text(
        context.tr('Turn on reminders', 'Nyalakan pengingat'),
        style: textTheme.titleLarge?.copyWith(color: palette.onSurface),
      ),
      content: Text(
        context.tr(
          'CreamTask can nudge you before a task is due, with Mark done and '
              'Snooze buttons right on the notification.\n\n'
              'You can turn reminders off at any time in your phone settings.',
          'CreamTask bisa mengingatkan sebelum tugas jatuh tempo, dengan '
              'tombol Tandai selesai dan Tunda langsung di notifikasi.\n\n'
              'Kamu bisa mematikan pengingat kapan saja di pengaturan ponsel.',
        ),
        style: textTheme.bodyMedium?.copyWith(color: palette.onSurfaceVariant),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            context.tr('Not now', 'Nanti saja'),
            style: textTheme.labelLarge?.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.tr('Allow reminders', 'Izinkan pengingat')),
        ),
      ],
    );
  }
}

class _AiBox extends StatelessWidget {
  const _AiBox({
    required this.controller,
    required this.isLoading,
    required this.usedGemini,
    required this.onParse,
  });

  final TextEditingController controller;
  final bool isLoading;
  final bool? usedGemini;
  final ValueChanged<String> onParse;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Symbols.auto_awesome,
                size: 18,
                color: palette.onPrimarySoft,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.tr(
                    'AI Magic — Describe it in one line',
                    'AI Magic — Tulis dalam satu baris',
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.onPrimarySoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (usedGemini != null)
                Tooltip(
                  message: usedGemini!
                      ? context.tr(
                          'Parsed online with Gemini',
                          'Diurai online dengan Gemini',
                        )
                      : context.tr(
                          'Gemini unavailable — parsed on-device',
                          'Gemini tidak tersedia — diurai di perangkat',
                        ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: usedGemini!
                          ? palette.primarySoft
                          : palette.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      border: Border.all(color: palette.outlineCard),
                    ),
                    child: Text(
                      usedGemini! ? 'Gemini' : context.tr('offline', 'luring'),
                      style: textTheme.labelSmall?.copyWith(
                        color: usedGemini!
                            ? palette.onPrimarySoft
                            : palette.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: controller,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              isDense: true,
              hintText: context.tr(
                'Dentist tomorrow at 3 PM #Health',
                'Kontrol dokter besok jam 3 sore #Kesehatan',
              ),
              hintStyle: textTheme.bodySmall?.copyWith(
                color: palette.onSurfaceVariant,
              ),
              filled: true,
              fillColor: palette.surface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: isLoading ? null : () => onParse(controller.text),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: palette.primarySoft,
                foregroundColor: palette.onPrimarySoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
              ),
              icon: isLoading
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.onPrimarySoft,
                      ),
                    )
                  : const Icon(Symbols.auto_fix_high, size: 16),
              label: Text(context.tr('Fill fields', 'Isi otomatis')),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        foregroundColor: palette.onSurface,
        side: BorderSide(color: palette.outlineCard),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.palette.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
    required this.priority,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final TaskPriority priority;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final (Color bg, Color fg, Color border, Color dot) = switch (priority) {
      TaskPriority.high => (
        palette.dangerSoft,
        palette.onDangerSoft,
        palette.danger,
        palette.danger,
      ),
      TaskPriority.medium => (
        palette.primarySoft,
        palette.onPrimarySoft,
        palette.primary,
        palette.primary,
      ),
      TaskPriority.low => (
        palette.successSoft,
        palette.onSuccessSoft,
        palette.success,
        palette.success,
      ),
    };

    return Semantics(
      button: true,
      selected: selected,
      label: context.tr('$label priority', 'prioritas $label'),
      child: TapRipple(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.resolve(context, AppDurations.stateChange),
          // Min height instead of a fixed one, so the pill grows with the
          // system font scale instead of clipping its label.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? bg : palette.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(
              color: selected ? border : palette.outlineSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected ? fg : palette.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekdayGridButton extends StatelessWidget {
  const _WeekdayGridButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: TapRipple(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.resolve(context, AppDurations.stateChange),
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? palette.primary : palette.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(
              color: selected ? palette.primary : palette.outlineSubtle,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? palette.onPrimary : palette.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.swatchColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? swatchColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: TapRipple(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.resolve(context, AppDurations.stateChange),
          // Min height instead of a fixed one, so the pill grows with the
          // system font scale instead of clipping its label.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.primary : palette.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(
              color: selected ? palette.primary : palette.outlineSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Symbols.check, size: 14, color: palette.onPrimary),
                const SizedBox(width: AppSpacing.xs),
              ] else if (swatchColor != null) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: swatchColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.outlineCard,
                      width: 0.75,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected
                      ? palette.onPrimary
                      : palette.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.label,
    required this.swatchColor,
    required this.onTap,
  });

  final String label;
  final Color? swatchColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: context.tr('Choose category: $label', 'Pilih kategori: $label'),
      child: TapRipple(
        key: const ValueKey<String>('category-selector'),
        borderRadius: AppRadii.mdAll,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: palette.outlineCard),
          ),
          child: Row(
            children: [
              if (swatchColor != null)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: swatchColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.outlineCard, width: 0.75),
                  ),
                ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: swatchColor == null
                        ? palette.onSurfaceVariant
                        : palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Symbols.expand_more,
                size: 20,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPickerResult {
  const _CategoryPickerResult.select(this.categoryId) : createNew = false;
  const _CategoryPickerResult.createNew()
    : categoryId = null,
      createNew = true;

  final String? categoryId;
  final bool createNew;
}

class _CategoryPickerSheet extends ConsumerWidget {
  const _CategoryPickerSheet({required this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('Choose category', 'Pilih kategori'),
              style: textTheme.titleMedium?.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _Pill(
                  label: context.tr('No category', 'Tanpa kategori'),
                  selected: selectedId == null,
                  onTap: () => Navigator.of(
                    context,
                  ).pop(const _CategoryPickerResult.select(null)),
                ),
                for (final Category category in categories)
                  _Pill(
                    label: category.name,
                    swatchColor: colorFromHex(category.colorHex),
                    selected: selectedId == category.id,
                    onTap: () => Navigator.of(
                      context,
                    ).pop(_CategoryPickerResult.select(category.id)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).pop(const _CategoryPickerResult.createNew()),
              icon: const Icon(Symbols.add, size: 18),
              label: Text(context.tr('New category', 'Kategori baru')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 48),
                foregroundColor: palette.onSurface,
                side: BorderSide(color: palette.outlineCard),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.mdAll,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewCategorySheet extends ConsumerStatefulWidget {
  const _NewCategorySheet();

  @override
  ConsumerState<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends ConsumerState<_NewCategorySheet> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedHex = AppColors.categorySwatches.first;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }
    setState(() => _saving = true);
    final Category item = await ref
        .read(taskRepositoryProvider)
        .createCategory(name: name, colorHex: _selectedHex);
    if (mounted) {
      Navigator.of(context).pop(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color activeColor = colorFromHex(_selectedHex) ?? palette.primary;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('New category', 'Kategori baru'),
              style: textTheme.titleMedium?.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nameController,
              autofocus: true,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.tr('Category name', 'Nama kategori'),
                hintText: context.tr('e.g. Errands', 'contoh: Belanja'),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadii.mdAll,
                  borderSide: BorderSide(color: activeColor, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadii.mdAll,
                  borderSide: BorderSide(color: activeColor, width: 2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.tr('Color swatch', 'Warna'),
              style: textTheme.labelSmall?.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final String hex in AppColors.categorySwatches)
                  Builder(
                    builder: (BuildContext context) {
                      final Color swatch =
                          colorFromHex(hex) ?? palette.primarySoft;
                      final bool active = _selectedHex == hex;
                      return Semantics(
                        button: true,
                        selected: active,
                        label: hex,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _selectedHex = hex),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: AnimatedScale(
                                scale: active ? 1.15 : 1.0,
                                duration: AppDurations.resolve(
                                  context,
                                  AppDurations.stateChange,
                                ),
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: active
                                          ? palette.onSurface
                                          : palette.outlineCard,
                                      width: active ? 2.5 : 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(context.tr('Save category', 'Simpan kategori')),
            ),
          ],
        ),
      ),
    );
  }
}
