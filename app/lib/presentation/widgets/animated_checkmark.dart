import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Draws a checkmark progressively along its stroke path (`open-ui 1004097393`),
/// settling smoothly on GPU via [RepaintBoundary] and snapping cleanly when
/// system Reduced Motion is active.
class AnimatedCheckmark extends StatefulWidget {
  const AnimatedCheckmark({
    super.key,
    required this.checked,
    required this.color,
    this.size = 16,
    this.strokeWidth = 2.1,
  });

  final bool checked;
  final Color color;
  final double size;
  final double strokeWidth;

  @override
  State<AnimatedCheckmark> createState() => _AnimatedCheckmarkState();
}

class _AnimatedCheckmarkState extends State<AnimatedCheckmark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 210),
    reverseDuration: const Duration(milliseconds: 120),
    value: widget.checked ? 1.0 : 0.0,
  );

  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void didUpdateWidget(covariant AnimatedCheckmark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.checked == oldWidget.checked) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.checked ? 1.0 : 0.0;
    } else if (widget.checked) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.value != (widget.checked ? 1.0 : 0.0)) {
      _controller.value = widget.checked ? 1.0 : 0.0;
    }

    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _progress,
          builder: (BuildContext context, _) {
            return CustomPaint(
              painter: _CheckmarkPainter(
                progress: _progress.value,
                color: widget.color,
                strokeWidth: widget.strokeWidth,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Interactive circular or rounded-square badge housing [AnimatedCheckmark]
/// inside a 48dp touch target so callers avoid duplicating toggle chrome.
class CheckmarkToggleBadge extends StatelessWidget {
  const CheckmarkToggleBadge({
    super.key,
    required this.checked,
    required this.onToggle,
    required this.semanticLabel,
    this.boxSize = 24,
    this.roundedSquare = false,
  });

  final bool checked;
  final VoidCallback onToggle;
  final String semanticLabel;
  final double boxSize;
  final bool roundedSquare;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Semantics(
      button: true,
      checked: checked,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: AppDurations.resolve(
                context,
                AppDurations.stateChange,
              ),
              curve: AppDurations.stateCurve,
              width: boxSize,
              height: boxSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: roundedSquare ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: roundedSquare ? AppRadii.smAll : null,
                color: checked ? palette.success : AppColors.transparent,
                border: Border.all(
                  color: checked ? palette.success : palette.outlineCard,
                  width: 2,
                ),
              ),
              child: AnimatedCheckmark(
                checked: checked,
                color: palette.onSuccess,
                size: boxSize * 0.68,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  const _CheckmarkPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }

    final Path fullPath = Path()
      ..moveTo(size.width * 0.16, size.height * 0.54)
      ..lineTo(size.width * 0.41, size.height * 0.78)
      ..lineTo(size.width * 0.85, size.height * 0.24);

    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (progress >= 1) {
      canvas.drawPath(fullPath, paint);
      return;
    }

    for (final PathMetric metric in fullPath.computeMetrics()) {
      final Path partial = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(partial, paint);
    }
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
