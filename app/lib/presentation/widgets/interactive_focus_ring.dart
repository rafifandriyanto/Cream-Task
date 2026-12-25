import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../providers/app_providers.dart';
import '../providers/focus_timer_provider.dart';
import 'cream_toast.dart';

/// Opens a focused modal sheet for the active Pomodoro timer, linked from Home
/// and Task Detail.
Future<void> showFocusSessionSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.palette.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: AppRadii.sheetTop),
    builder: (_) => const _FocusSessionSheet(),
  );
}

class _FocusSessionSheet extends ConsumerWidget {
  const _FocusSessionSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FocusTimerState focus = ref.watch(focusTimerProvider);
    final List<Task> tasks =
        ref.watch(allTasksProvider).value ?? const <Task>[];
    String? taskTitle;
    if (focus.activeTaskId != null) {
      for (final Task task in tasks) {
        if (task.id == focus.activeTaskId) {
          taskTitle = task.title;
          break;
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.md,
        AppSpacing.pageMargin,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: palette.outlineSubtle,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Focus session', 'Sesi fokus'),
                      style: textTheme.titleLarge?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    if (taskTitle != null)
                      Text(
                        taskTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('Close', 'Tutup'),
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Symbols.close, color: palette.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FocusPresetStrip(
            focus: focus,
            onSelectPreset: (int minutes, bool isBreak) => ref
                .read(focusTimerProvider.notifier)
                .setPreset(minutes, isBreak: isBreak),
          ),
          const SizedBox(height: AppSpacing.md),
          InteractiveFocusDial(
            focus: focus,
            size: 204,
            onToggle: () => ref.read(focusTimerProvider.notifier).toggle(),
            onStop: () {
              ref.read(focusTimerProvider.notifier).reset();
              Navigator.of(context).pop();
              showCreamToast(
                context,
                message: context.tr(
                  'Focus session stopped.',
                  'Sesi fokus dihentikan.',
                ),
              );
            },
            onFinishEarly: () {
              ref.read(focusTimerProvider.notifier).completeNow();
              Navigator.of(context).pop();
              showCreamToast(
                context,
                message: context.tr(
                  'Focus session completed!',
                  'Sesi fokus selesai!',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Interactive circular timer combining Emphasis `1074427887` radial ticks,
/// Tiimo `1661250810` clockwise swipe-to-finish, and FocusPomo `1769857224`
/// hold-to-stop safety.
class InteractiveFocusDial extends StatefulWidget {
  const InteractiveFocusDial({
    super.key,
    required this.focus,
    required this.onToggle,
    required this.onStop,
    required this.onFinishEarly,
    this.size = 176,
  });

  final FocusTimerState focus;
  final VoidCallback onToggle;
  final VoidCallback onStop;
  final VoidCallback onFinishEarly;
  final double size;

  @override
  State<InteractiveFocusDial> createState() => _InteractiveFocusDialState();
}

class _InteractiveFocusDialState extends State<InteractiveFocusDial> {
  double? _scrubProgress;

  bool get _canScrub =>
      !widget.focus.isDefault && widget.focus.remainingSeconds > 0;

  void _updateScrub(Offset localPosition) {
    if (!_canScrub) {
      return;
    }
    final double side = widget.size;
    final Offset center = Offset(side / 2, side / 2);
    final Offset delta = localPosition - center;
    if (delta.distance < 22) {
      return;
    }
    double angle = math.atan2(delta.dx, -delta.dy);
    if (angle < 0) {
      angle += 2 * math.pi;
    }
    final double raw = (angle / (2 * math.pi)).clamp(0.0, 1.0);
    setState(() => _scrubProgress = raw);
  }

  void _finishScrub() {
    if (!_canScrub) {
      if (_scrubProgress != null) {
        setState(() => _scrubProgress = null);
      }
      return;
    }
    final double? scrub = _scrubProgress;
    setState(() => _scrubProgress = null);
    if (scrub != null && scrub >= 0.88) {
      HapticFeedback.mediumImpact();
      widget.onFinishEarly();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FocusTimerState focus = widget.focus;
    final double total = focus.targetSeconds > 0
        ? focus.targetSeconds.toDouble()
        : FocusTimerState.totalSeconds.toDouble();
    final double baseProgress =
        ((total - focus.remainingSeconds) / total).clamp(0.0, 1.0);
    final double displayProgress = _scrubProgress ?? baseProgress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onPanStart: _canScrub
              ? (DragStartDetails details) =>
                  _updateScrub(details.localPosition)
              : null,
          onPanUpdate: _canScrub
              ? (DragUpdateDetails details) =>
                  _updateScrub(details.localPosition)
              : null,
          onPanEnd: _canScrub ? (_) => _finishScrub() : null,
          onPanCancel: _canScrub
              ? () => setState(() => _scrubProgress = null)
              : null,
          child: RepaintBoundary(
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
              painter: _FocusRingPainter(
                progress: displayProgress,
                showHandle: _canScrub,
                readyToComplete: (_scrubProgress ?? 0) >= 0.88,
                primary: palette.primary,
                onPrimary: palette.onPrimary,
                success: palette.success,
                onSuccess: palette.onSuccess,
                track: palette.trackNeutral,
                tickColor: palette.outlineCard,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _scrubProgress != null
                          ? ((_scrubProgress! >= 0.88)
                              ? context.tr('Release', 'Lepas')
                              : '${(_scrubProgress! * 100).round()}%')
                          : focus.formatted,
                      style: textTheme.headlineMedium?.copyWith(
                        color: palette.onSurface,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _scrubProgress != null
                          ? context.tr('Swipe to 12:00', 'Geser ke 12:00')
                          : (focus.running
                              ? context.tr('Focusing', 'Sedang fokus')
                              : (focus.isDefault
                                  ? context.tr('Ready', 'Siap')
                                  : context.tr('Paused', 'Dijeda'))),
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          focus.isDefault
              ? context.tr(
                  'Pick a duration above, then tap Start.',
                  'Pilih durasi di atas lalu tekan Mulai.',
                )
              : context.tr(
                  'Drag ring to 12:00 or tap Finish to save.',
                  'Putar lingkaran ke 12:00 atau ketuk Selesai.',
                ),
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (focus.isDefault)
          FilledButton.icon(
            onPressed: widget.onToggle,
            style: FilledButton.styleFrom(
              minimumSize: const Size(176, 48),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            ),
            icon: const Icon(Symbols.play_arrow, fill: 1, size: 22),
            label: Text(context.tr('Start focus', 'Mulai fokus')),
          )
        else ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: widget.onToggle,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(116, 48),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                ),
                icon: Icon(
                  focus.running ? Symbols.pause : Symbols.play_arrow,
                  fill: 1,
                  size: 20,
                ),
                label: Text(
                  focus.running
                      ? context.tr('Pause', 'Jeda')
                      : context.tr('Resume', 'Lanjut'),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: widget.onFinishEarly,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(116, 48),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  backgroundColor: palette.successSoft,
                  foregroundColor: palette.onSuccessSoft,
                  side: BorderSide(color: palette.success),
                ),
                icon: Icon(Symbols.check, size: 18, color: palette.onSuccessSoft),
                label: Text(context.tr('Finish', 'Selesai')),
              ),
              HoldToStopButton(onConfirmed: widget.onStop),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.tr(
              'Finish records focus minutes · Hold button resets timer',
              'Selesai mencatat menit fokus · Tahan batal mengulang timer',
            ),
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 11,
              color: palette.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Shared high-contrast Pomodoro preset pill strip reused across Review and
/// the standalone Focus sheet.
class FocusPresetStrip extends StatelessWidget {
  const FocusPresetStrip({
    super.key,
    required this.focus,
    required this.onSelectPreset,
  });

  final FocusTimerState focus;
  final void Function(int minutes, bool isBreak) onSelectPreset;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<({String label, int minutes, bool isBreak, bool selected})>
    options = [
      for (final int minutes in FocusTimerState.focusPresetsMinutes)
        (
          label: context.tr('$minutes min', '$minutes mnt'),
          minutes: minutes,
          isBreak: false,
          selected: !focus.isBreak && focus.targetSeconds == minutes * 60,
        ),
      (
        label: context.tr(
          '${FocusTimerState.breakPresetMinutes}m Break',
          'Istirahat ${FocusTimerState.breakPresetMinutes}m',
        ),
        minutes: FocusTimerState.breakPresetMinutes,
        isBreak: true,
        selected: focus.isBreak,
      ),
    ];

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      alignment: WrapAlignment.center,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(
              option.label,
              style: textTheme.labelSmall?.copyWith(
                color: option.selected
                    ? palette.onPrimarySoft
                    : palette.onSurface,
                fontWeight: option.selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            selected: option.selected,
            showCheckmark: false,
            backgroundColor: palette.surfaceContainerLow,
            selectedColor: palette.primarySoft,
            side: BorderSide(
              color: option.selected ? palette.primary : palette.outlineCard,
              width: option.selected ? 1.5 : 1,
            ),
            onSelected: focus.running
                ? null
                : (_) => onSelectPreset(option.minutes, option.isBreak),
          ),
      ],
    );
  }
}

/// Hold-to-stop safety button (FocusPomo `1769857224`) that fills a horizontal
/// bar over 800 ms so a 25-minute session is never stopped by a stray tap.
class HoldToStopButton extends StatefulWidget {
  const HoldToStopButton({super.key, required this.onConfirmed});

  final VoidCallback onConfirmed;

  @override
  State<HoldToStopButton> createState() => _HoldToStopButtonState();
}

class _HoldToStopButtonState extends State<HoldToStopButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _holding = false;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _hold.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed && !_fired && mounted) {
        _fired = true;
        HapticFeedback.heavyImpact();
        widget.onConfirmed();
        _cancelHold();
      }
    });
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _startHold() {
    if (_fired) {
      return;
    }
    setState(() => _holding = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _hold.value = 1;
    } else {
      _hold.forward(from: 0);
    }
  }

  void _cancelHold() {
    if (!mounted) {
      return;
    }
    setState(() {
      _holding = false;
      _fired = false;
    });
    _hold.stop();
    _hold.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      onLongPress: widget.onConfirmed,
      label: context.tr('Hold to stop focus', 'Tahan untuk hentikan fokus'),
      child: GestureDetector(
        onTapDown: (_) => _startHold(),
        onTapUp: (_) => _cancelHold(),
        onTapCancel: _cancelHold,
        child: AnimatedBuilder(
          animation: _hold,
          builder: (BuildContext context, Widget? child) {
            return Container(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 124),
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: Border.all(
                  color: _holding ? palette.primary : palette.outlineCard,
                  width: _holding ? 1.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _hold.value.clamp(0.0, 1.0),
                      child: ColoredBox(color: palette.primarySoft),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Symbols.restart_alt,
                          size: 17,
                          color: _holding
                              ? palette.onPrimarySoft
                              : palette.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          _holding
                              ? context.tr('Keep holding...', 'Terus tahan...')
                              : context.tr('Hold to stop', 'Tahan batal'),
                          style: textTheme.labelMedium?.copyWith(
                            color: _holding
                                ? palette.onPrimarySoft
                                : palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.progress,
    required this.showHandle,
    required this.readyToComplete,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.onSuccess,
    required this.track,
    required this.tickColor,
  });

  final double progress;
  final bool showHandle;
  final bool readyToComplete;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color onSuccess;
  final Color track;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.shortestSide / 2 - 18;
    final Color activeColor = readyToComplete ? success : primary;

    // 60 dial tick marks (Emphasis `1074427887`).
    const int ticks = 60;
    final Paint tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < ticks; i++) {
      final double angle = -math.pi / 2 + (2 * math.pi * i) / ticks;
      final bool major = i % 5 == 0;
      final double rIn = radius - (major ? 14 : 10);
      final double rOut = radius - 6;
      tickPaint
        ..color = (i / ticks) <= progress ? activeColor : tickColor
        ..strokeWidth = major ? 2 : 1.2;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * rIn,
          center.dy + math.sin(angle) * rIn,
        ),
        Offset(
          center.dx + math.cos(angle) * rOut,
          center.dy + math.sin(angle) * rOut,
        ),
        tickPaint,
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = track,
    );

    final double sweep = 2 * math.pi * progress;
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..color = activeColor,
      );
    }

    if (showHandle) {
      final double handleAngle = -math.pi / 2 + sweep;
      final Offset handleCenter = Offset(
        center.dx + math.cos(handleAngle) * radius,
        center.dy + math.sin(handleAngle) * radius,
      );
      canvas.drawCircle(
        handleCenter,
        12,
        Paint()..color = readyToComplete ? success : primary,
      );
      canvas.drawCircle(
        handleCenter,
        4,
        Paint()..color = readyToComplete ? onSuccess : onPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.showHandle != showHandle ||
        oldDelegate.readyToComplete != readyToComplete ||
        oldDelegate.primary != primary ||
        oldDelegate.success != success ||
        oldDelegate.track != track ||
        oldDelegate.tickColor != tickColor;
  }
}
