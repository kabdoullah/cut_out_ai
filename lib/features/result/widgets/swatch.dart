import 'package:flutter/material.dart';

const double _kSwatchSize = 40;

/// A round background option. Selected swatches get a primary ring with a
/// small gap, so the ring never blends into a swatch of the same color.
class Swatch extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;

  const Swatch({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: label,
      selected: isSelected,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: _kSwatchSize / 2 + 4,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: _kSwatchSize + 8,
          height: _kSwatchSize + 8,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.outline),
            ),
            child: ClipOval(child: child),
          ),
        ),
      ),
    );
  }
}

/// Trailing "+" in a swatch row.
class SwatchAddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  const SwatchAddButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: !isLoading,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: isLoading ? null : onTap,
        radius: _kSwatchSize / 2 + 4,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Container(
            width: _kSwatchSize,
            height: _kSwatchSize,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.outline),
            ),
            child: isLoading
                ? Padding(
                    padding: const EdgeInsets.all(11),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.primary,
                    ),
                  )
                : Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
          ),
        ),
      ),
    );
  }
}
