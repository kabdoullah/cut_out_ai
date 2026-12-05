import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// A rounded square holding an icon: the leading mark of settings rows,
/// sheet actions and empty states. Accent-soft by default.
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;

  const IconTile({
    super.key,
    required this.icon,
    this.size = 36,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: foreground ?? palette.accentInk,
      ),
    );
  }
}
