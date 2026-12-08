import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../providers/app_providers.dart';

enum _PreviewState { pending, markedDone, snoozed }

/// Interactive banner preview (`heads_up_notification`).
class HeadsUpPreviewScreen extends ConsumerStatefulWidget {
  const HeadsUpPreviewScreen({super.key});

  @override
  ConsumerState<HeadsUpPreviewScreen> createState() =>
      _HeadsUpPreviewScreenState();
}

class _HeadsUpPreviewScreenState extends ConsumerState<HeadsUpPreviewScreen> {
  _PreviewState _state = _PreviewState.pending;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int snoozeMinutes = ref.watch(
      appSettingsProvider.select((s) => s.snoozeMinutes),
    );
    final List<Task> tasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    final String taskTitle = tasks.isNotEmpty
        ? tasks.first.title
        : context.tr('Design mobile app dashboard', 'Rancang dasbor aplikasi');

    return Scaffold(
      backgroundColor: palette.surface,
      body: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
              child: const _DimmedHomeBackdrop(),
            ),
          ),
          Positioned.fill(
            child: ColoredBox(color: palette.scrim.withValues(alpha: 0.2)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  AnimatedOpacity(
                    duration: AppDurations.resolve(
                      context,
                      AppDurations.progressFill,
                    ),
                    opacity: _state == _PreviewState.markedDone ? 0.55 : 1,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: AppRadii.xlAll,
                        border: Border.all(color: palette.outlineCard),
                        boxShadow: [
                          BoxShadow(
                            color: palette.shadow,
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: palette.primary,
                                  borderRadius: AppRadii.smAll,
                                ),
                                child: Icon(
                                  Symbols.wb_sunny,
                                  fill: 1,
                                  size: 14,
                                  color: palette.onPrimary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                context.tr(
                                  'CreamTask • now',
                                  'CreamTask • sekarang',
                                ),
                                style: textTheme.labelMedium?.copyWith(
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            taskTitle,
                            style: textTheme.titleMedium?.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          _DueStatus(
                            state: _state,
                            snoozeMinutes: snoozeMinutes,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _ActionPill(
                                icon: Symbols.check,
                                label: context.tr(
                                  'Mark Done',
                                  'Tandai selesai',
                                ),
                                background: palette.success,
                                foreground: palette.onSuccess,
                                onTap: () => setState(
                                  () => _state = _PreviewState.markedDone,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              _ActionPill(
                                icon: Symbols.snooze,
                                label: context.tr('Snooze', 'Tunda'),
                                background: palette.primary,
                                foreground: palette.onPrimary,
                                onTap: () => setState(
                                  () => _state = _PreviewState.snoozed,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.settings);
                      }
                    },
                    icon: const Icon(Symbols.close),
                    label: Text(context.tr('Close preview', 'Tutup pratinjau')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DueStatus extends StatelessWidget {
  const _DueStatus({required this.state, required this.snoozeMinutes});

  final _PreviewState state;
  final int snoozeMinutes;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final (IconData icon, Color color, String label) = switch (state) {
      _PreviewState.pending => (
        Symbols.schedule,
        palette.danger,
        context.tr('Due in 5 minutes', 'Jatuh tempo dalam 5 menit'),
      ),
      _PreviewState.markedDone => (
        Symbols.check_circle,
        palette.onSuccessSoft,
        context.tr('Marked as done', 'Ditandai selesai'),
      ),
      _PreviewState.snoozed => (
        Symbols.snooze,
        palette.onPrimarySoft,
        context.tr(
          'Snoozed for $snoozeMinutes minutes',
          'Ditunda $snoozeMinutes menit',
        ),
      ),
    };

    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: textTheme.bodySmall?.copyWith(color: color)),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DimmedHomeBackdrop extends StatelessWidget {
  const _DimmedHomeBackdrop();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('Welcome back', 'Selamat datang kembali'),
              style: textTheme.headlineMedium?.copyWith(
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: Border.all(color: palette.outlineCard),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            for (int i = 0; i < 2; i++) ...[
              Container(
                height: 76,
                decoration: BoxDecoration(
                  color: palette.surfaceCard,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(color: palette.outlineCard),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}
