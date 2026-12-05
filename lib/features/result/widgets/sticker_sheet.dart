import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/gallery_service.dart';
import '../../../core/services/image_processing_service.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/copy_image_on_long_press.dart';
import '../../../core/widgets/share_bottom_sheet.dart';

/// The sticker version of a cutout (white outline, transparent background),
/// rendered once per cutout while the sheet is open.
final stickerFileProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, cutoutPath) => ref.read(fileServiceProvider).createSticker(cutoutPath),
);

/// "Sticker": preview, then save, copy or share it.
Future<void> showStickerSheet(BuildContext context, String cutoutPath) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) =>
        _StickerSheet(cutoutPath: cutoutPath, pageContext: context),
  );
}

class _StickerSheet extends ConsumerWidget {
  final String cutoutPath;

  /// Toasts go on the page, once the sheet is closed.
  final BuildContext pageContext;

  const _StickerSheet({required this.cutoutPath, required this.pageContext});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sticker = ref.watch(stickerFileProvider(cutoutPath));
    final path = sticker.value;

    void run(Future<void> Function(String path) action) {
      if (path == null) return;
      Navigator.of(context).pop();
      action(path);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Sticker'),
        Text(
          'Contour blanc, fond transparent : à coller dans tes messages ou '
          'tes stories.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          height: 220,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Checkerboard(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: sticker.when(
                  data: (p) => Semantics(
                    image: true,
                    label: 'Aperçu du sticker',
                    child: Image.file(File(p), fit: BoxFit.contain),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Création du sticker',
                    ),
                  ),
                  error: (_, _) => Center(
                    child: Text(
                      'Le sticker n\'a pas pu être créé.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: path == null ? null : () => run(_save),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          icon: const Icon(Icons.download_rounded),
          label: const Text('Enregistrer dans la galerie'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: path == null
                    ? null
                    : () => run(
                        (p) => CopyImageOnLongPress.copy(
                          pageContext,
                          () async => p,
                        ),
                      ),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copier'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: path == null
                    ? null
                    : () => run(
                        (p) => ShareActions.run(
                          pageContext,
                          () => ShareService.shareImage(p),
                        ),
                      ),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Partager'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _save(String path) async {
    HapticFeedback.lightImpact();
    try {
      await GalleryService.saveImageToGallery(path);
      if (pageContext.mounted) {
        AppToast.show(
          pageContext,
          message: 'Sticker enregistré dans ta galerie',
        );
      }
    } on GalleryException catch (e) {
      if (!pageContext.mounted) return;
      AppToast.show(
        pageContext,
        message: e.permissionDenied
            ? 'CutOut AI n\'a pas accès à ta galerie pour enregistrer.'
            : 'L\'enregistrement n\'a pas abouti. Vérifie l\'espace libre.',
        kind: e.permissionDenied ? ToastKind.warning : ToastKind.error,
        actionLabel: e.permissionDenied ? 'Réglages' : 'Réessayer',
        onAction: e.permissionDenied
            ? PermissionService.openDeviceSettings
            : () => _save(path),
      );
    }
  }
}
