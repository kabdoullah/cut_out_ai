import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// One option of a [SegmentedChoice].
class SegmentOption<T> {
  final T value;
  final String label;

  /// Optional second line (e.g. "Plus léger" under "JPEG").
  final String? hint;

  const SegmentOption(this.value, this.label, {this.hint});
}

/// The soft segmented selector of the design system: options on the soft
/// surface, the selected one raised on paper. Used for tabs (Fond couleur /
/// Fond image), the theme, paper size, orientation and file format.
class SegmentedChoice<T> extends StatelessWidget {
  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String semanticLabel;

  /// Tabs announce themselves as tabs, other uses as radio buttons.
  final bool asTabs;
  final double height;

  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
    this.asTabs = false,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: palette.soft,
          borderRadius: BorderRadius.circular(AppRadii.field),
        ),
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(child: _segment(context, options[i], reduceMotion)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    SegmentOption<T> option,
    bool reduceMotion,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isOn = option.value == selected;
    final hasHint = option.hint != null;

    return Semantics(
      selected: isOn,
      inMutuallyExclusiveGroup: !asTabs,
      checked: asTabs ? null : isOn,
      button: true,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        height: hasHint ? height + 14 : height,
        decoration: BoxDecoration(
          color: isOn ? colorScheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isOn
              ? [
                  BoxShadow(
                    color: const Color(0xFF17131F).withValues(alpha: 0.15),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => onChanged(option.value),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (hasHint)
                    Text(
                      option.hint!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
