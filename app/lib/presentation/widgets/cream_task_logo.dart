import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart';

/// Reusable CreamTask logo mark drawn with a [CustomPainter].
///
/// The four vector elements (outer C-arc, inner yellow arc, checkmark, accent
/// dot) are animated independently through the progress parameters so the same
/// painter can render a static logo (all progress = 1) or a partial one.
class CreamTaskLogoPainter extends CustomPainter {
  const CreamTaskLogoPainter({
    required this.foreground,
    required this.accent,
    this.outerProgress = 1.0,
    this.innerProgress = 1.0,
    this.checkProgress = 1.0,
    this.dotScale = 1.0,
  });

  /// Colour for the outer C-arc and the checkmark (#261A00 light / #F5F5F5 dark).
  final Color foreground;

  /// Colour for the inner arc and the accent dot (#FFC107).
  final Color accent;

  final double outerProgress;
  final double innerProgress;
  final double checkProgress;
  final double dotScale;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = side * 0.38;
    final double outerStroke = side * 0.095;
    final double innerRadius = outerRadius - outerStroke * 1.15;
    final double innerStroke = outerStroke * 0.28;
    final double dotRadius = outerStroke * 0.32;

    final Paint outerPaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerStroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final Paint innerPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = innerStroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Outer C-arc: opens on the right. start 60°, sweep 240° clockwise.
    final Rect outerRect = Rect.fromCircle(
      center: center,
      radius: outerRadius,
    );
    final Path outerPath = Path()
      ..addArc(outerRect, math.pi / 3, 4 * math.pi / 3);
    canvas.drawPath(_trimPath(outerPath, outerProgress), outerPaint);

    // Inner yellow arc: thin accent on the inner-bottom side of the C.
    final Rect innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final Path innerPath = Path()
      ..addArc(innerRect, 3.9, 1.15);
    canvas.drawPath(_trimPath(innerPath, innerProgress), innerPaint);

    // Checkmark: thick, center-right.
    final double cx = center.dx;
    final double cy = center.dy;
    final Path checkPath = Path()
      ..moveTo(cx - outerRadius * 0.05, cy + outerRadius * 0.05)
      ..lineTo(cx + outerRadius * 0.22, cy + outerRadius * 0.32)
      ..lineTo(cx + outerRadius * 0.62, cy - outerRadius * 0.34);
    final Paint checkPaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerStroke * 0.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(_trimPath(checkPath, checkProgress), checkPaint);

    // Accent dot: small circle in the right gap of the C.
    if (dotScale > 0) {
      final Offset dotCenter = Offset(cx + outerRadius * 0.92, cy);
      canvas.drawCircle(
        dotCenter,
        dotRadius * dotScale.clamp(0.0, 1.0),
        Paint()..color = accent..isAntiAlias = true,
      );
    }
  }

  Path _trimPath(Path path, double progress) {
    final List<PathMetric> metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) {
      return Path();
    }
    final double total = metrics.fold<double>(
      0.0,
      (double sum, PathMetric m) => sum + m.length,
    );
    final double target = (total * progress.clamp(0.0, 1.0));
    final Path result = Path();
    double drawn = 0.0;
    for (final PathMetric metric in metrics) {
      if (drawn + metric.length <= target) {
        result.addPath(metric.extractPath(0.0, metric.length), Offset.zero);
        drawn += metric.length;
      } else {
        final double remaining = target - drawn;
        if (remaining > 0) {
          result.addPath(metric.extractPath(0.0, remaining), Offset.zero);
        }
        break;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant CreamTaskLogoPainter oldDelegate) {
    return oldDelegate.foreground != foreground ||
        oldDelegate.accent != accent ||
        oldDelegate.outerProgress != outerProgress ||
        oldDelegate.innerProgress != innerProgress ||
        oldDelegate.checkProgress != checkProgress ||
        oldDelegate.dotScale != dotScale;
  }
}
