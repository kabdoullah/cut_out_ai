import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/copy_image_on_long_press.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../../../core/widgets/square_icon_button.dart';
import '../../../core/widgets/sticker.dart';
import '../../image_processing/providers/image_view_model.dart';
import '../../result/widgets/sticker_sheet.dart';
import '../models/creation_sections.dart';

/// One creation, in large: share it (main action) or delete it.
class CreationPage extends ConsumerWidget {
  final String imageId;

  const CreationPage({super.key, required this.imageId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final creations = ref.watch(completedImagesProvider);
    final image = creations.where((img) => img.id == imageId).firstOrNull;
    final path = image?.processedPath;

    return Scaffold(
      body: CuttingMat(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 52,
                    child: Row(
                      children: [
                        SquareIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Retour',
                          onPressed: () => context.popOrGoHome(),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Découpe', style: theme.textTheme.titleMedium),
                            if (image != null)
                              Text(
                                'Créée le ${formatCreationDate(image.createdAt)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.stage),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const Checkerboard(),
                          if (path != null && File(path).existsSync())
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: CopyImageOnLongPress(
                                resolvePath: () async => path,
                                child: Semantics(
                                  image: true,
                                  label: 'Découpe',
                                  child: Sticker(
                                    outline: 2,
                                    child: Image.file(
                                      File(path),
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            Center(
                              child: Text(
                                'Cette découpe n\'est plus disponible.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SquareIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Supprimer',
                        color: colorScheme.error,
                        size: 56,
                        onPressed: image == null
                            ? null
                            : () => _confirmDelete(context, ref),
                      ),
                      const SizedBox(width: 10),
                      SquareIconButton(
                        icon: Icons.emoji_emotions_outlined,
                        tooltip: 'Sticker',
                        size: 56,
                        onPressed: path == null
                            ? null
                            : () => showStickerSheet(context, path),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: path == null
                              ? null
                              : () => showShareSheet(
                                  context,
                                  prepareImage: () async => path,
                                  imageSubtitle: 'Cette création',
                                  allImagePaths: [
                                    for (final c in creations)
                                      if (c.processedPath != null)
                                        c.processedPath!,
                                  ],
                                ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 56),
                          ),
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text('Partager'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer cette découpe ?',
      message:
          'Elle sera effacée de l\'app. Une copie déjà enregistrée dans ta '
          'galerie reste.',
      confirmLabel: 'Supprimer',
    );
    if (!confirmed || !context.mounted) return;
    HapticFeedback.mediumImpact();
    // Toast on the screen underneath, which stays after this one closes.
    final messengerContext = Navigator.of(context).context;
    final viewModel = ref.read(imageViewModelProvider.notifier);
    context.popOrGoHome();
    await viewModel.deleteImage(imageId);
    if (messengerContext.mounted) {
      AppToast.show(messengerContext, message: 'Découpe supprimée');
    }
  }
}
