import 'package:material_ui/material_ui.dart';

/// The universal "this area is transparent" pattern, tinted from the theme
/// so it sits quietly on both light and dark surfaces.
class Checkerboard extends StatelessWidget {
  final double cellSize;

  const Checkerboard({super.key, this.cellSize = 8});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: CheckerboardPainter(
          light: colorScheme.surface,
          dark: colorScheme.surfaceContainerHighest,
          cellSize: cellSize,
        ),
      ),
    );
  }
}

class CheckerboardPainter extends CustomPainter {
  final Color light;
  final Color dark;
  final double cellSize;

  const CheckerboardPainter({
    required this.light,
    required this.dark,
    this.cellSize = 10,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final darkPaint = Paint()..color = dark;

    var row = 0;
    for (var y = 0.0; y < size.height; y += cellSize) {
      final firstCol = row.isEven ? cellSize : 0.0;
      for (var x = firstCol; x < size.width; x += cellSize * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, cellSize, cellSize), darkPaint);
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(CheckerboardPainter oldDelegate) =>
      oldDelegate.light != light ||
      oldDelegate.dark != dark ||
      oldDelegate.cellSize != cellSize;
}
