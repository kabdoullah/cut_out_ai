import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/cut_line_painter.dart';

/// A background option: a 44 px rounded square. The selected one gets an
/// accent ring with a paper gap, so it never blends into a same-color swatch.
class Swatch extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;
  final double width;
  final double height;

  const Swatch({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.child,
    this.width = 44,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: label,
      selected: isSelected,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.field),
            boxShadow: isSelected
                ? [
                    BoxShadow(color: colorScheme.primary, spreadRadius: 5),
                    BoxShadow(color: colorScheme.surface, spreadRadius: 3),
                  ]
                : null,
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.field),
              border: Border.all(color: colorScheme.outline),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.field),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A dashed accent button: "Plus de couleurs" (square, icon only) or
/// "Choisir une image" (wide, with a label).
class DashedAddButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData icon;
  final bool showLabel;
  final bool isLoading;

  const DashedAddButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.add_rounded,
    this.showLabel = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      button: true,
      enabled: !isLoading,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadii.field),
        child: CustomPaint(
          painter: CutLinePainter(
            color: colorScheme.primary,
            strokeWidth: 1.5,
            radius: AppRadii.field,
          ),
          child: SizedBox(
            width: showLabel ? null : 44,
            height: 44,
            child: Center(
              child: isLoading
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 18, color: colorScheme.primary),
                        if (showLabel) ...[
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
