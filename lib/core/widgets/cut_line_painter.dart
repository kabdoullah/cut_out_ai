import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A dashed "cut here" line along a shape — marching ants when [phase]
/// animates, a line being traced when [progress] animates.
class CutLinePainter extends CustomPainter {
  final Color color;

  /// Dash offset in logical pixels; animate it for marching ants.
  final double phase;

  /// Fraction of the outline drawn, from its start point (0–1).
  final double progress;
  final double strokeWidth;
  final double radius;

  /// Shape to trace. Defaults to a rounded rect inset by half the stroke.
  final Path Function(Size size)? shape;

  const CutLinePainter({
    required this.color,
    this.phase = 0,
    this.progress = 1,
    this.strokeWidth = 2,
    this.radius = 6,
    this.shape,
  });

  static const double _dash = 7;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path =
        shape?.call(size) ??
        (Path()..addRRect(
          RRect.fromRectAndRadius(
            (Offset.zero & size).deflate(strokeWidth / 2),
            Radius.circular(radius),
          ),
        ));

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final ui.PathMetric metric in path.computeMetrics()) {
      final end = metric.length * progress.clamp(0.0, 1.0);
      var distance = -(phase % (_dash + _gap));
      while (distance < end) {
        final start = distance.clamp(0.0, end);
        final stop = (distance + _dash).clamp(0.0, end);
        if (stop > start) {
          canvas.drawPath(metric.extractPath(start, stop), paint);
        }
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(CutLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.phase != phase ||
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth;
}
