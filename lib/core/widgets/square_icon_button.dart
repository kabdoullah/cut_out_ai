import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// 44 × 44 icon button on paper with a hairline border (close, share, ⋯,
/// back). Always carries a tooltip, which is also its accessible label.
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double size;

  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 20, color: color ?? colorScheme.onSurface),
      style: IconButton.styleFrom(
        fixedSize: Size(size, size),
        minimumSize: Size(size, size),
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            size >= 52 ? AppRadii.button : AppRadii.field,
          ),
          side: BorderSide(color: colorScheme.outline),
        ),
      ),
    );
  }
}
