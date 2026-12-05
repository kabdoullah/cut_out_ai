import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/app_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/banner_ad_widget.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/rise.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../../../core/widgets/square_icon_button.dart';
import '../../../core/widgets/sticker.dart';
import '../../id_photo/widgets/id_face.dart';
import '../../image_processing/providers/image_view_model.dart';
import '../../image_processing/start_cutout.dart';
import '../models/creation_sections.dart';
import '../widgets/creation_tile.dart';

/// "Mes créations": every cutout, grouped by date. A tap opens it in
/// large; sharing and deleting everything live in the ⋯ menu.
class GalleryPage extends ConsumerWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(isLoadingProvider);
    final creations = ref.watch(completedImagesProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        Expanded(
          child: ContentWidthLimiter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Rise(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Mes créations',
                                  style: theme.textTheme.headlineLarge,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _countLabel(creations.length),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (creations.isNotEmpty)
                          SquareIconButton(
                            icon: Icons.more_horiz_rounded,
                            tooltip: 'Plus d\'options',
                            onPressed: () => _openMenu(context, ref, creations),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: isLoading && creations.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : creations.isEmpty
                      ? const _EmptyState()
                      : _CreationGrid(creations: creations),
                ),
              ],
            ),
          ),
        ),
        const BannerAdWidget(),
      ],
    );
  }

  static String _countLabel(int count) => switch (count) {
    0 => 'Rien pour l\'instant',
    1 => '1 découpe',
    _ => '$count découpes',
  };

  static List<String> _paths(List<AppImage> creations) => [
    for (final image in creations)
      if (image.processedPath != null) image.processedPath!,
  ];

  void _openMenu(
    BuildContext context,
    WidgetRef ref,
    List<AppImage> creations,
  ) {
    final paths = _paths(creations);
    showAppSheet<void>(
      context,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetTitle('Mes créations'),
          SheetActionRow(
            icon: Icons.ios_share_rounded,
            title: 'Tout partager',
            subtitle: ShareActions.countLabel(paths.length),
            onTap: () {
              Navigator.of(sheetContext).pop();
              ShareActions.shareAll(context, paths);
            },
          ),
          SheetActionRow(
            icon: Icons.delete_outline_rounded,
            title: 'Tout supprimer',
            subtitle: 'Efface les découpes de l\'app',
            destructive: true,
            onTap: () {
              Navigator.of(sheetContext).pop();
              _confirmDeleteAll(context, ref, creations.length);
            },
          ),
          const SheetCancelButton(),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
    WidgetRef ref,
    int count,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Tout supprimer ?',
      message:
          '${count > 1 ? 'Les $count découpes seront effacées' : 'La découpe sera effacée'} '
          'de l\'app. Les copies déjà enregistrées dans ta galerie restent.',
      confirmLabel: 'Tout supprimer',
    );
    if (!confirmed) return;
    HapticFeedback.mediumImpact();
    await ref.read(imageViewModelProvider.notifier).clearAllImages();
    if (context.mounted && ref.read(completedImagesProvider).isEmpty) {
      AppToast.show(context, message: 'Toutes les découpes ont été supprimées');
    }
  }
}

class _CreationGrid extends ConsumerWidget {
  final List<AppImage> creations;

  const _CreationGrid({required this.creations});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = groupCreationsByDate(creations, DateTime.now());
    final columns = Breakpoints.isCompact(context) ? 3 : 4;

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            for (final section in sections) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                sliver: SliverToBoxAdapter(child: SectionLabel(section.title)),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 112,
                  ),
                  itemCount: section.images.length,
                  itemBuilder: (context, index) {
                    final image = section.images[index];
                    return CreationTile(
                      image: image,
                      height: 112,
                      onTap: () => context.pushToCreation(image.id),
                    );
                  },
                ),
              ),
            ],
            // Room for the floating "Nouvelle photo" button.
            const SliverToBoxAdapter(child: SizedBox(height: 90)),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.button),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: () => startCutout(context, ref, ImageSource.gallery),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.fromLTRB(16, 0, 20, 0),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouvelle photo'),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends ConsumerWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // An empty sticker slot, waiting for its first cutout.
            SizedBox(
              width: 150,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.55,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.stage),
                          border: Border.all(
                            color: colorScheme.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: -0.105,
                    child: const SizedBox(
                      width: 70,
                      height: 84,
                      child: Sticker(outline: 2, child: _Silhouette()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Aucune création pour l\'instant',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Tes découpes apparaîtront ici, prêtes à être partagées.',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 15,
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => startCutout(context, ref, ImageSource.gallery),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 56),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              icon: const Icon(Icons.image_outlined),
              label: const Text('Choisir une photo'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The portrait illustration without its background, for the empty slot.
class _Silhouette extends StatelessWidget {
  const _Silhouette();

  @override
  Widget build(BuildContext context) =>
      const ExcludeSemantics(child: IdFace(background: Colors.transparent));
}
