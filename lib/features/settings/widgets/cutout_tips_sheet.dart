import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_sheet.dart';

/// "Pour un bon détourage": four short tips, from Réglages or an error.
Future<void> showCutoutTipsSheet(BuildContext context) {
  const tips = [
    ('Un sujet bien net', 'Évite les photos floues ou prises en mouvement.'),
    (
      'Un fond qui contraste',
      'Un sujet clair sur fond sombre, ou l\'inverse, se découpe mieux.',
    ),
    (
      'Le sujet en entier',
      'Laisse un peu d\'espace autour, sans couper les bords.',
    ),
    (
      '${AppConfig.maxImageSizeMB} Mo maximum',
      'Au-delà, choisis une version plus légère de la photo.',
    ),
  ];

  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final palette = AppPalette.of(sheetContext);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetTitle('Pour un bon détourage'),
          const SizedBox(height: 2),
          for (var i = 0; i < tips.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.accentInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tips[i].$1,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          tips[i].$2,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.of(sheetContext).pop(),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            child: const Text('J\'ai compris'),
          ),
        ],
      );
    },
  );
}
