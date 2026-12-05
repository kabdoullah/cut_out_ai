import 'package:material_ui/material_ui.dart';

import '../../../core/services/permission_service.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/icon_tile.dart';

/// Shown when the camera access was refused: explains, opens the system
/// settings, or falls back to the gallery.
Future<void> showCameraDeniedSheet(
  BuildContext context, {
  required void Function(BuildContext sheetContext) onPickFromGallery,
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: IconTile(icon: Icons.photo_camera_outlined, size: 52),
          ),
          const SizedBox(height: 14),
          const SheetTitle('Autorise l\'appareil photo'),
          Text(
            'L\'accès a été refusé. Active-le dans les réglages du '
            'téléphone pour prendre une photo depuis CutOut AI.',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(sheetContext).pop();
              PermissionService.openDeviceSettings();
            },
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Ouvrir les réglages'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(sheetContext).pop();
              onPickFromGallery(sheetContext);
            },
            child: const Text('Choisir dans la galerie plutôt'),
          ),
        ],
      );
    },
  );
}
