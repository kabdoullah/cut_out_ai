import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Page background: the cutting mat — a quiet 24 px grid that every screen
/// sits on. Static on purpose; it's a surface, not decoration.
class CuttingMat extends StatelessWidget {
  final Widget child;

  const CuttingMat({super.key, required this.child});

  static const double _cell = 24;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    // Expand so the grid covers the whole page even when the content
    // (e.g. a scroll view under loose constraints) is shorter.
    return SizedBox.expand(
      child: CustomPaint(
        painter: _MatGridPainter(background: palette.mat, line: palette.grid),
        child: child,
      ),
    );
  }
}

class _MatGridPainter extends CustomPainter {
  final Color background;
  final Color line;

  const _MatGridPainter({required this.background, required this.line});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    const cell = CuttingMat._cell;
    for (var x = 0.5; x < size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.5; y < size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_MatGridPainter oldDelegate) =>
      oldDelegate.background != background || oldDelegate.line != line;
}
