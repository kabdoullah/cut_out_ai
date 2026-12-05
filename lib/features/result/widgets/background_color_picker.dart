import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/section_label.dart';
import '../models/background_palettes.dart';
import 'swatch.dart';

/// "Fond couleur": transparent + eight soft tones in direct access, every
/// other color in the "Plus de couleurs" sheet.
class BackgroundColorPicker extends StatelessWidget {
  final Color? selectedColor;
  final ValueChanged<Color?> onColorSelected;

  /// An image is the background: no color (not even transparent) is on.
  final bool imageBackgroundActive;

  const BackgroundColorPicker({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
    this.imageBackgroundActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final quick = BackgroundPalettes.quick;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: Row(
        children: [
          Swatch(
            label: 'Fond transparent',
            isSelected: selectedColor == null && !imageBackgroundActive,
            onTap: () => onColorSelected(null),
            child: const Checkerboard(cellSize: 6),
          ),
          for (final option in quick) ...[
            const SizedBox(width: 10),
            Swatch(
              label: 'Fond ${option.name}',
              isSelected: selectedColor == option.color,
              onTap: () => onColorSelected(option.color),
              child: ColoredBox(color: option.color),
            ),
          ],
          const SizedBox(width: 10),
          DashedAddButton(
            label: 'Plus de couleurs',
            onTap: () => _showMoreColors(context),
          ),
        ],
      ),
    );
  }

  void _showMoreColors(BuildContext context) {
    showAppSheet<void>(
      context,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetTitle('Plus de couleurs'),
          for (final (title, colors) in [
            ('Douces', BackgroundPalettes.soft),
            ('Vives', BackgroundPalettes.vivid),
          ]) ...[
            SectionLabel(
              title,
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
            ),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              padding: const EdgeInsets.all(4),
              clipBehavior: Clip.none,
              children: [
                for (final option in colors)
                  LayoutBuilder(
                    builder: (context, constraints) => Swatch(
                      label: option.name,
                      width: constraints.maxWidth,
                      height: constraints.maxWidth,
                      isSelected: selectedColor == option.color,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onColorSelected(option.color);
                      },
                      child: ColoredBox(color: option.color),
                    ),
                  ),
              ],
            ),
          ],
          const SheetCancelButton(),
        ],
      ),
    );
  }
}
