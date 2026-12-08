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
import '../../providers/app_providers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/task_card.dart';

/// Search and filter tasks without leaving the offline-first data model.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  String _status = 'all';
  String? _categoryId;
  DateTime? _from;
  DateTime? _to;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  List<Task> _filter(List<Task> tasks) {
    final String query = _queryController.text.trim().toLowerCase();
    final DateTime? from = _from == null ? null : startOfDay(_from!);
    final DateTime? toExclusive = _to == null
        ? null
        : addDays(startOfDay(_to!), 1);

    final List<Task> result = tasks.where((Task task) {
      if (query.isNotEmpty) {
        final String title = task.title.toLowerCase();
        final String description = (task.description ?? '').toLowerCase();
        if (!title.contains(query) && !description.contains(query)) {
          return false;
        }
      }
      if (_status == 'active' && task.isCompleted) {
        return false;
      }
      if (_status == 'done' && !task.isCompleted) {
        return false;
      }
      if (_categoryId != null && task.categoryId != _categoryId) {
        return false;
      }
      if (from != null && task.dueDate.isBefore(from)) {
        return false;
      }
      if (toExclusive != null && !task.dueDate.isBefore(toExclusive)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((Task a, Task b) => a.dueDate.compareTo(b.dueDate));

    return result;
  }

  Future<void> _pickDate({required bool from}) async {
    final DateTime initial = from
        ? (_from ?? DateTime.now())
        : (_to ?? DateTime.now());
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Task> allTasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final List<Task> results = _filter(allTasks);
    final Map<String, Category> categoryById = <String, Category>{
      for (final Category category in categories) category.id: category,
    };

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        title: Text(context.tr('Search tasks', 'Cari tugas')),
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.pageMargin,
                AppSpacing.sm,
              ),
              child: TextField(
                controller: _queryController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.tr(
                    'Search title or description',
                    'Cari judul atau deskripsi',
                  ),
                  prefixIcon: Icon(Symbols.search, color: palette.onSurfaceVariant),
                  suffixIcon: _queryController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.tr('Clear search', 'Hapus pencarian'),
                          onPressed: () {
                            _queryController.clear();
                            setState(() {});
                          },
                          icon: Icon(
                            Symbols.close,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final (String value, String label) in [
                    ('all', context.tr('All', 'Semua')),
                    ('active', context.tr('Active', 'Aktif')),
                    ('done', context.tr('Done', 'Selesai')),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _status == value,
                      onSelected: (_) => setState(() => _status = value),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.sm,
                AppSpacing.pageMargin,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _categoryId,
                      decoration: InputDecoration(
                        labelText: context.tr('Category', 'Kategori'),
                        isDense: true,
                      ),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            context.tr('All categories', 'Semua kategori'),
                          ),
                        ),
                        for (final Category category in categories)
                          DropdownMenuItem<String?>(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: (String? value) =>
                          setState(() => _categoryId = value),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(from: true),
                            child: Text(
                              _from == null
                                  ? context.tr('From', 'Dari')
                                  : formatShortDate(_from!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(from: false),
                            child: Text(
                              _to == null
                                  ? context.tr('To', 'Sampai')
                                  : formatShortDate(_to!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_from != null || _to != null || _categoryId != null || _status != 'all')
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageMargin,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      _status = 'all';
                      _categoryId = null;
                      _from = null;
                      _to = null;
                    }),
                    icon: Icon(Symbols.filter_alt_off, size: 18),
                    label: Text(context.tr('Clear filters', 'Hapus filter')),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.xs,
                AppSpacing.pageMargin,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Text(
                    context.tr(
                      '${results.length} result${results.length == 1 ? '' : 's'}',
                      '${results.length} hasil',
                    ),
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? EmptyState(
                      title: context.tr('No matching tasks', 'Tidak ada tugas cocok'),
                      message: context.tr(
                        'Try a different search or clear filters.',
                        'Coba pencarian lain atau hapus filter.',
                      ),
                      icon: Symbols.search_off,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.section,
                      ),
                      itemCount: results.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Task task = results[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: TaskCard(
                            task: task,
                            category: categoryById[task.categoryId],
                            onTap: () =>
                                context.push(AppRoutes.task(task.id)),
                            onToggleComplete: () => ref
                                .read(taskRepositoryProvider)
                                .setTaskCompleted(
                                  task.id,
                                  completed: !task.isCompleted,
                                ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
