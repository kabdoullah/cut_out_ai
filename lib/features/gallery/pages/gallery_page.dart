import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/models/app_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/cut_line_painter.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../../core/widgets/sticker.dart';
import '../../../core/widgets/banner_ad_widget.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../../image_processing/providers/image_view_model.dart';

class GalleryPage extends ConsumerWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(imageViewModelProvider);
    final stats = ref.watch(imageStatsProvider);
    final completedImages = ref.watch(completedImagesProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes découpes'),
            if (stats.completed > 0)
              Text(
                stats.completed > 1
                    ? '${stats.completed} découpes'
                    : '1 découpe',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Retour',
          onPressed: () => context.popOrGoHome(),
        ),
        actions: [
          if (completedImages.isNotEmpty)
            PopupMenuButton(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'Plus d\'options',
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => _shareMultipleImages(context, completedImages),
                  child: const Row(
                    children: [
                      Icon(Icons.ios_share_rounded, size: 20),
                      SizedBox(width: 12),
                      Text('Tout partager'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  onTap: () => _confirmClearAll(context, ref),
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Tout supprimer',
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          SizedBox(width: 8.w),
        ],
      ),
      body: CuttingMat(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : completedImages.isEmpty
            ? _buildEmptyState(context)
            : _buildGalleryGrid(context, ref, completedImages),
      ),
      floatingActionButton: completedImages.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.pushToImagePicker(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouvelle photo'),
            ),
      bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // An empty sticker slot, waiting for its first cutout.
            SizedBox(
              width: 120,
              height: 140,
              child: CustomPaint(
                painter: CutLinePainter(color: colorScheme.outline),
                child: Icon(
                  Icons.content_cut_rounded,
                  size: 32,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            SizedBox(height: 28.h),
            Text(
              'Aucune découpe pour l\'instant',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'Choisis une photo : le fond disparaît et ton sujet '
              'atterrit ici.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 28.h),
            FilledButton.icon(
              onPressed: () => context.pushToImagePicker(),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Choisir une photo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGalleryGrid(
    BuildContext context,
    WidgetRef ref,
    List<AppImage> images,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 100.h),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _crossAxisCountFor(constraints.maxWidth),
            crossAxisSpacing: 4.w,
            mainAxisSpacing: 4.h,
            childAspectRatio: 0.8,
          ),
          itemCount: images.length,
          itemBuilder: (context, index) =>
              _buildStickerTile(context, ref, images[index]),
        );
      },
    );
  }

  // 2 columns on phones, more as the grid gets room on tablets/foldables —
  // otherwise tiles just stretch wider instead of showing more at once.
  int _crossAxisCountFor(double width) {
    if (width >= Breakpoints.expanded) return 4;
    if (width >= Breakpoints.medium) return 3;
    return 2;
  }

  // Stickers on a sheet are never perfectly square — a small, stable tilt
  // per image (derived from its id) makes the grid read as a sticker sheet.
  double _tiltFor(AppImage image) => ((image.id.hashCode % 5) - 2) * 0.014;

  Widget _buildStickerTile(
    BuildContext context,
    WidgetRef ref,
    AppImage image,
  ) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: 'Découpe du ${_formatDate(image.createdAt)}',
      hint: 'Appui long pour plus d\'options',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _viewImage(context, image),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showImageOptions(context, ref, image);
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.w, 14.w, 14.w, 8.h),
          child: Column(
            children: [
              Expanded(
                child: Transform.rotate(
                  angle: _tiltFor(image),
                  child: Sticker(
                    outline: 4,
                    child: _buildImageWidget(context, image),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                _formatDate(image.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 0) {
      return 'il y a ${diff.inDays} j';
    } else if (diff.inHours > 0) {
      return 'il y a ${diff.inHours} h';
    } else if (diff.inMinutes > 0) {
      return 'il y a ${diff.inMinutes} min';
    }
    return 'à l\'instant';
  }

  void _viewImage(BuildContext context, AppImage image) {
    if (image.processedPath != null) {
      context.pushToResult(
        originalPath: image.originalPath,
        processedPath: image.processedPath!,
        imageId: image.id,
      );
    }
  }

  void _confirmClearAll(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tout supprimer ?'),
        content: const Text(
          'Toutes tes découpes seront effacées de l\'app. '
          'Les images déjà enregistrées dans ta galerie restent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.of(context).pop();
              ref.read(imageViewModelProvider.notifier).clearAllImages();
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _shareMultipleImages(BuildContext context, List<AppImage> images) {
    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune découpe à partager')),
      );
      return;
    }

    final imagePaths = images
        .where((img) => img.processedPath != null)
        .map((img) => img.processedPath!)
        .toList();

    if (imagePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune découpe à partager')),
      );
      return;
    }

    ShareBottomSheet.showForGallery(
      context: context,
      imagePaths: imagePaths,
      onShareComplete: () {},
    );
  }

  void _showImageOptions(BuildContext context, WidgetRef ref, AppImage image) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_full_rounded),
              title: const Text('Ouvrir'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _viewImage(context, image);
              },
            ),
            if (image.processedPath != null)
              ListTile(
                leading: const Icon(Icons.ios_share_rounded),
                title: const Text('Partager'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  ShareBottomSheet.showForSingleImage(
                    context: context,
                    imagePath: image.processedPath!,
                    onShareComplete: () {},
                  );
                },
              ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: colorScheme.error,
              ),
              title: Text(
                'Supprimer',
                style: TextStyle(color: colorScheme.error),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _confirmDeleteSingle(context, ref, image);
              },
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(BuildContext context, AppImage image) {
    final imagePath = image.processedPath ?? image.originalPath;
    final file = File(imagePath);

    if (!file.existsSync()) return _buildImagePlaceholder(context);

    return Image.file(
      file,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.contain,
      cacheWidth: (180 * (ScreenUtil().pixelRatio ?? 1)).round(),
      errorBuilder: (_, __, ___) => _buildImagePlaceholder(context),
    );
  }

  Widget _buildImagePlaceholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Icon(
        Icons.broken_image_outlined,
        size: 32,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  void _confirmDeleteSingle(
    BuildContext context,
    WidgetRef ref,
    AppImage image,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette découpe ?'),
        content: const Text('Elle sera effacée de l\'app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              HapticFeedback.mediumImpact();
              Navigator.of(context).pop();
              await ref
                  .read(imageViewModelProvider.notifier)
                  .deleteImage(image.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Découpe supprimée')),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}
