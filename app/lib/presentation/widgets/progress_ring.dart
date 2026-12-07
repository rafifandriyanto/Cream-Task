import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Circular progress indicator driven by a real 0..1 value.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 40,
    this.strokeWidth = 4,
    this.color,
    this.trackColor,
    this.child,
    this.animate = true,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final Widget? child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final double value = progress.clamp(0.0, 1.0);
    final Color arcColor = color ?? Theme.of(context).colorScheme.primary;
    final Color track =
        trackColor ?? Theme.of(context).colorScheme.surfaceContainerHighest;

    final Widget ring = CustomPaint(
      painter: _RingPainter(
        progress: value,
        strokeWidth: strokeWidth,
        color: arcColor,
        trackColor: track,
      ),
      child: Center(child: child),
    );

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: animate
            ? TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: value),
                duration: AppDurations.resolve(
                  context,
                  AppDurations.progressFill,
                ),
                curve: AppDurations.progressCurve,
                builder: (BuildContext context, double animated, Widget? _) {
                  return CustomPaint(
                    painter: _RingPainter(
                      progress: animated,
                      strokeWidth: strokeWidth,
                      color: arcColor,
                      trackColor: track,
                    ),
                    child: Center(child: child),
                  );
                },
              )
            : ring,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.shortestSide - strokeWidth) / 2;
    final Paint trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    final Paint arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
