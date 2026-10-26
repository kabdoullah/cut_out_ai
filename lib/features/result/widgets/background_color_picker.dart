import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/widgets/checkerboard.dart';
import 'swatch.dart';

class BackgroundColorPicker extends StatelessWidget {
  final Color? selectedColor;
  final ValueChanged<Color?> onColorSelected;

  const BackgroundColorPicker({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
  });

  static const List<Color?> _presets = [
    null, // transparent
    Colors.white,
    Colors.black,
    Color(0xFF9E9E9E), // gris
    Color(0xFFF44336), // rouge
    Color(0xFF4CAF50), // vert
    Color(0xFF2196F3), // bleu
    Color(0xFFFFEB3B), // jaune
    Color(0xFFFF9800), // orange
    Color(0xFF9C27B0), // violet
  ];

  static const List<String> _presetLabels = [
    'Transparent',
    'Blanc',
    'Noir',
    'Gris',
    'Rouge',
    'Vert',
    'Bleu',
    'Jaune',
    'Orange',
    'Violet',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Couleur',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: 10.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (var i = 0; i < _presets.length; i++)
                Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: Swatch(
                    label: _presetLabels[i],
                    isSelected: selectedColor == _presets[i],
                    onTap: () => onColorSelected(_presets[i]),
                    child: _presets[i] == null
                        ? const Checkerboard(cellSize: 6)
                        : ColoredBox(color: _presets[i]!),
                  ),
                ),
              SwatchAddButton(
                label: 'Plus de couleurs',
                onTap: () => _showMoreColors(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showMoreColors(BuildContext context) {
    const moreColors = [
      Color(0xFFE91E63),
      Color(0xFF00BCD4),
      Color(0xFF8BC34A),
      Color(0xFFFF5722),
      Color(0xFF607D8B),
      Color(0xFF795548),
      Color(0xFF3F51B5),
      Color(0xFF009688),
      Color(0xFFCDDC39),
      Color(0xFFFFC107),
      Color(0xFFB0BEC5),
      Color(0xFFFFCCBC),
      Color(0xFFD1C4E9),
      Color(0xFFB2EBF2),
      Color(0xFFDCEDC8),
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Choisir une couleur'),
        content: SizedBox(
          width: 240.w,
          child: GridView.count(
            crossAxisCount: 5,
            shrinkWrap: true,
            mainAxisSpacing: 8.h,
            crossAxisSpacing: 8.w,
            children: moreColors
                .map(
                  (color) => Semantics(
                    button: true,
                    label: 'Couleur personnalisée',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        onColorSelected(color);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(ctx).colorScheme.outline,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }
}
