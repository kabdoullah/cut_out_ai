import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_palette.dart';
import '../../result/widgets/swatch.dart';
import '../models/face_check.dart';
import '../models/id_background.dart';
import '../models/id_catalog.dart';
import '../providers/id_photo_view_model.dart';

/// "Ajuster": straighten the photo and, when the document allows
/// retouching, pick the background.
class IdAdjustCard extends ConsumerWidget {
  final IdFormat format;

  const IdAdjustCard({super.key, required this.format});

  static String _degrees(double value) =>
      '${value.toStringAsFixed(1).replaceAll('.', ',').replaceAll(',0', '')}°';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final options = idBackgroundOptions(format);
    final selectedBackground = state.background ?? format.background;
    final max = FaceCheckThresholds.maxStraightenDegrees;
    final label = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    final hint = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      color: colorScheme.onSurfaceVariant,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Redresser', style: label)),
              Text(_degrees(state.angle), style: hint),
              TextButton(
                onPressed: state.angle == state.autoAngle
                    ? null
                    : viewModel.resetAngle,
                child: const Text('Auto'),
              ),
            ],
          ),
          Slider(
            value: state.angle.clamp(-max, max),
            min: -max,
            max: max,
            divisions: (max * 4).round(),
            label: _degrees(state.angle),
            semanticFormatterCallback: (v) => 'Rotation ${_degrees(v)}',
            onChanged: viewModel.setAngle,
            onChangeEnd: (_) => viewModel.commitAngle(),
          ),
          Text(
            'Aligne les yeux à l\'horizontale. On a déjà redressé '
            'automatiquement si besoin.',
            style: hint,
          ),
          const SizedBox(height: 14),
          Text('Fond', style: label),
          const SizedBox(height: 8),
          if (format.keepBackground)
            Text(
              'Ce document interdit les retouches : le fond d\'origine est '
              'conservé. Prends la photo devant un mur clair et uni.',
              style: hint,
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final option in options)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Swatch(
                      label: option.recommended
                          ? 'Fond ${option.name}, recommandé'
                          : 'Fond ${option.name}',
                      isSelected: selectedBackground == option.color,
                      onTap: () => viewModel.selectBackground(
                        option.recommended ? null : option.color,
                      ),
                      child: ColoredBox(color: option.color),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              selectedBackground == format.background
                  ? 'Fond ${format.backgroundLabel} : celui demandé pour ce '
                        'document.'
                  : 'Vérifie que ce fond est accepté pour ce document.',
              style: hint,
            ),
          ],
        ],
      ),
    );
  }
}
