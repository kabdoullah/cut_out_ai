import 'package:flutter/material.dart';

/// Page background: a self-healing cutting mat — a fine grid with a heavier
/// line every fifth cell. Static on purpose; it's a surface, not decoration.
class CuttingMat extends StatelessWidget {
  final Widget child;

  const CuttingMat({super.key, required this.child});

  static const double _cell = 12;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Expand so the grid covers the whole page even when the content
    // (e.g. a scroll view under loose constraints) is shorter.
    return SizedBox.expand(
      child: CustomPaint(
        painter: _MatGridPainter(
          minor: ink.withValues(alpha: isDark ? 0.035 : 0.045),
          major: ink.withValues(alpha: isDark ? 0.07 : 0.085),
        ),
        child: child,
      ),
    );
  }
}

class _MatGridPainter extends CustomPainter {
  final Color minor;
  final Color major;

  const _MatGridPainter({required this.minor, required this.major});

  @override
  void paint(Canvas canvas, Size size) {
    final minorPaint = Paint()
      ..color = minor
      ..strokeWidth = 1;
    final majorPaint = Paint()
      ..color = major
      ..strokeWidth = 1;
    const cell = CuttingMat._cell;

    var i = 0;
    for (var x = 0.5; x < size.width; x += cell, i++) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }
    i = 0;
    for (var y = 0.5; y < size.height; y += cell, i++) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_MatGridPainter oldDelegate) =>
      oldDelegate.minor != minor || oldDelegate.major != major;
}
