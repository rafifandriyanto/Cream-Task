import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Opens a bottom sheet with a tactile circular rotary dial (adapted from
/// OpenUI Amie `1188604555`) plus accessible stepper controls.
Future<int?> showCircularReminderDial(
  BuildContext context, {
  int initialMinutes = 15,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.palette.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: AppRadii.sheetTop),
    builder: (_) => _CircularReminderSheet(
      initialMinutes: initialMinutes.clamp(1, 240),
    ),
  );
}

/// Formats reminder minutes concisely in the active language.
String formatReminderDuration(int minutes) {
  if (minutes >= 1440) {
    final int days = minutes ~/ 1440;
    return AppLanguage.tr(
      '$days day${days == 1 ? '' : 's'}',
      '$days hari',
    );
  }
  if (minutes >= 60) {
    final int hrs = minutes ~/ 60;
    final int rem = minutes % 60;
    if (rem == 0) {
      return AppLanguage.tr(
        '$hrs hr${hrs == 1 ? '' : 's'}',
        '$hrs jam',
      );
    }
    return AppLanguage.tr('${hrs}h ${rem}m', '$hrs jam $rem mnt');
  }
  return AppLanguage.tr('$minutes min', '$minutes mnt');
}

class _CircularReminderSheet extends StatefulWidget {
  const _CircularReminderSheet({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_CircularReminderSheet> createState() => _CircularReminderSheetState();
}

class _CircularReminderSheetState extends State<_CircularReminderSheet> {
  static const int _dialMin = 5;
  static const int _dialMax = 120;
  static const int _dialStep = 5;
  static const List<int> _quickPresets = <int>[10, 20, 45, 90];

  late int _minutes = widget.initialMinutes;

  void _setMinutes(int next, {bool haptic = true}) {
    final int clamped = next.clamp(1, 240);
    if (clamped == _minutes) {
      return;
    }
    if (haptic) {
      HapticFeedback.selectionClick();
    }
    setState(() => _minutes = clamped);
  }

  void _handlePan(Offset localPosition, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Offset delta = localPosition - center;
    if (delta.distance < 18) {
      return;
    }
    // 12 o'clock clockwise -> [0, 2*pi).
    double angle = math.atan2(delta.dx, -delta.dy);
    if (angle < 0) {
      angle += 2 * math.pi;
    }
    final double fraction = angle / (2 * math.pi);
    int mapped =
        ((_dialMin + fraction * (_dialMax - _dialMin)) / _dialStep).round() *
            _dialStep;
    mapped = mapped.clamp(_dialMin, _dialMax);

    // Avoid sudden jump across the 12 o'clock boundary during continuous drag.
    if ((mapped - _minutes).abs() > 60) {
      mapped = _minutes > 60 ? _dialMax : _dialMin;
    }
    _setMinutes(mapped);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double dialProgress = ((_minutes - _dialMin) / (_dialMax - _dialMin))
        .clamp(0.0, 1.0);
    const double dialSize = 212;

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
                child: Text(
                  context.tr('Custom reminder', 'Pengingat kustom'),
                  style: textTheme.titleLarge?.copyWith(color: palette.onSurface),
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
          GestureDetector(
            onPanStart: (DragStartDetails details) => _handlePan(
              details.localPosition,
              const Size(dialSize, dialSize),
            ),
            onPanUpdate: (DragUpdateDetails details) => _handlePan(
              details.localPosition,
              const Size(dialSize, dialSize),
            ),
            child: SizedBox(
              width: dialSize,
              height: dialSize,
              child: CustomPaint(
                painter: _DialPainter(
                  progress: dialProgress,
                  primary: palette.primary,
                  onPrimary: palette.onPrimary,
                  track: palette.trackNeutral,
                  tickColor: palette.outlineCard,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatReminderDuration(_minutes),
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
                        context.tr('before due time', 'sebelum jatuh tempo'),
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
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                tooltip: context.tr('Decrease 5 minutes', 'Kurangi 5 menit'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: _minutes > 1
                    ? () => _setMinutes(_minutes - 5)
                    : null,
                icon: const Icon(Symbols.remove),
              ),
              const SizedBox(width: AppSpacing.lg),
              Text(
                context.tr('Drag dial or tap +/-', 'Putar dial atau ketuk +/-'),
                style: textTheme.labelMedium?.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              IconButton.outlined(
                tooltip: context.tr('Increase 5 minutes', 'Tambah 5 menit'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: _minutes < 240
                    ? () => _setMinutes(_minutes + 5)
                    : null,
                icon: const Icon(Symbols.add),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _quickPresets.map((int preset) {
              final bool selected = _minutes == preset;
              return ChoiceChip(
                label: Text(formatReminderDuration(preset)),
                selected: selected,
                onSelected: (_) => _setMinutes(preset),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.tr('Cancel', 'Batal')),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(_minutes),
                  icon: const Icon(Symbols.check),
                  label: Text(context.tr('Set reminder', 'Pasang')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.progress,
    required this.primary,
    required this.onPrimary,
    required this.track,
    required this.tickColor,
  });

  final double progress;
  final Color primary;
  final Color onPrimary;
  final Color track;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.shortestSide / 2 - 22;

    // Outer tick marks (24 stops -> every 5m tick).
    final Paint tickPaint = Paint()..strokeCap = StrokeCap.round;
    const int ticks = 24;
    for (int i = 0; i < ticks; i++) {
      final double angle = -math.pi / 2 + (2 * math.pi * i) / ticks;
      final bool major = i % 3 == 0;
      final double rIn = radius - (major ? 14 : 10);
      final double rOut = radius - 6;
      tickPaint
        ..color = (i / ticks) <= progress ? primary : tickColor
        ..strokeWidth = major ? 2.5 : 1.5;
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

    // Track ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = track,
    );

    // Active progress arc.
    final double sweep = 2 * math.pi * progress;
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = primary,
      );
    }

    // Thumb knob.
    final double knobAngle = -math.pi / 2 + sweep;
    final Offset knobCenter = Offset(
      center.dx + math.cos(knobAngle) * radius,
      center.dy + math.sin(knobAngle) * radius,
    );
    canvas.drawCircle(knobCenter, 13, Paint()..color = primary);
    canvas.drawCircle(knobCenter, 4.5, Paint()..color = onPrimary);
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.onPrimary != onPrimary ||
        oldDelegate.track != track ||
        oldDelegate.tickColor != tickColor;
  }
}
