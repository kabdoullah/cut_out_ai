import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:open_filex/open_filex.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/device_service.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/banner_ad_widget.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../providers/result_view_model.dart';
import '../widgets/background_color_picker.dart';
import '../widgets/background_image_picker.dart';

class ResultPage extends ConsumerStatefulWidget {
  final String originalImagePath;
  final String processedImagePath;
  final String imageId;

  const ResultPage({
    super.key,
    required this.originalImagePath,
    required this.processedImagePath,
    required this.imageId,
  });

  @override
  ConsumerState<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends ConsumerState<ResultPage> {
  double _sliderValue = 0.5;
  bool _isComparisonMode = false;

  ResultArgs get _args =>
      (processedPath: widget.processedImagePath, imageId: widget.imageId);

  ResultViewModel get _viewModel =>
      ref.read(resultViewModelProvider(_args).notifier);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final result = ref.watch(resultViewModelProvider(_args));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ta découpe'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Fermer',
          onPressed: () => context.popOrGoHome(),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isComparisonMode
                  ? Icons.compare_rounded
                  : Icons.compare_outlined,
            ),
            isSelected: _isComparisonMode,
            tooltip: _isComparisonMode
                ? 'Quitter la comparaison'
                : 'Comparer avant/après',
            onPressed: _toggleComparisonMode,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Partager',
            onPressed: () => _shareResult(context),
          ),
          SizedBox(width: 4.w),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
              child: ContentWidthLimiter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStage(context, result),
                    SizedBox(height: 8.h),
                    if (_isComparisonMode)
                      _buildComparisonSlider(context)
                    else
                      _buildFileLine(context),
                    SizedBox(height: 24.h),
                    Text('Fond', style: theme.textTheme.titleLarge),
                    SizedBox(height: 12.h),
                    BackgroundColorPicker(
                      selectedColor: result.backgroundColor,
                      onColorSelected: _viewModel.selectBackgroundColor,
                    ),
                    SizedBox(height: 16.h),
                    BackgroundImagePicker(
                      selectedImageBytes: result.backgroundImageBytes,
                      onImageSelected: _viewModel.selectBackgroundImage,
                    ),
                    SizedBox(height: 16.h),
                    const Center(child: BannerAdWidget()),
                  ],
                ),
              ),
            ),
          ),
          _buildActionBar(context, colorScheme),
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context, ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(top: BorderSide(color: colorScheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
          child: ContentWidthLimiter(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _saveResult(context);
                    },
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Enregistrer dans la galerie'),
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => context.pushToImagePicker(),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text('Nouvelle photo'),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => context.pushToGallery(),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 20,
                        ),
                        label: const Text('Mes découpes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The result exactly as it will be exported: the cutout over the chosen
  /// background, or over the transparency checkerboard. In comparison mode
  /// the original photo is revealed left of a draggable divider.
  Widget _buildStage(BuildContext context, ResultState result) {
    final colorScheme = Theme.of(context).colorScheme;
    final height = 400.h;

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final after = Stack(
            fit: StackFit.expand,
            children: [
              if (result.backgroundImageBytes != null)
                Image.memory(result.backgroundImageBytes!, fit: BoxFit.cover)
              else if (result.backgroundColor != null)
                ColoredBox(color: result.backgroundColor!)
              else
                const Checkerboard(),
              _buildImageWidget(widget.processedImagePath, true),
            ],
          );

          if (!_isComparisonMode) {
            return Semantics(
              image: true,
              label: 'Image détourée',
              excludeSemantics: true,
              child: after,
            );
          }

          final dividerX = _sliderValue * width;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) => setState(() {
              _sliderValue = (details.localPosition.dx / width).clamp(0.0, 1.0);
            }),
            child: Stack(
              fit: StackFit.expand,
              children: [
                after,
                ClipRect(
                  clipper: _SliderClipper(_sliderValue),
                  child: ColoredBox(
                    color: colorScheme.surfaceContainerHighest,
                    child: _buildImageWidget(widget.originalImagePath, false),
                  ),
                ),
                Positioned(
                  left: dividerX - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: Colors.white),
                ),
                Positioned(
                  left: dividerX - 18,
                  top: height / 2 - 18,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.outline),
                    ),
                    child: const Icon(
                      Icons.drag_indicator_rounded,
                      size: 20,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildImageWidget(String imagePath, bool isProcessed) {
    final file = File(imagePath);

    if (!file.existsSync()) {
      return _buildImagePlaceholder(isProcessed);
    }

    return Image.file(
      file,
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) {
        return _buildImagePlaceholder(isProcessed);
      },
    );
  }

  Widget _buildImagePlaceholder(bool isProcessed) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          SizedBox(height: 8.h),
          Text(
            isProcessed
                ? 'Image détourée introuvable'
                : 'Photo d\'origine introuvable',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileLine(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final file = File(widget.processedImagePath);

    String text;
    var isError = false;
    try {
      final sizeInMB = file.lengthSync() / (1024 * 1024);
      text =
          'PNG transparent, ${sizeInMB.toStringAsFixed(1).replaceAll('.', ',')} Mo';
    } catch (_) {
      text = 'Fichier introuvable';
      isError = true;
    }

    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: isError ? colorScheme.error : colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// Accessible counterpart to dragging on the stage.
  Widget _buildComparisonSlider(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Row(
      children: [
        Text('Avant', style: labelStyle),
        Expanded(
          child: Slider(
            value: _sliderValue,
            semanticFormatterCallback: (value) =>
                '${(value * 100).round()} % de la photo d\'origine',
            onChanged: (value) => setState(() => _sliderValue = value),
          ),
        ),
        Text('Après', style: labelStyle),
      ],
    );
  }

  void _toggleComparisonMode() {
    setState(() {
      _isComparisonMode = !_isComparisonMode;
    });
  }

  void _shareResult(BuildContext context) async {
    try {
      final pathToShare = await _viewModel.prepareShareFile();

      if (!context.mounted) return;

      ShareBottomSheet.showForResult(
        context: context,
        originalPath: widget.originalImagePath,
        processedPath: pathToShare,
        onShareComplete: () {},
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de préparer le partage : $e')),
        );
      }
    }
  }

  void _saveResult(BuildContext context) async {
    try {
      // Montrer un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final savedPath = await _viewModel.saveToGallery();

      // Fermer le dialog de chargement
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      // Succès
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: Theme.of(context).colorScheme.inversePrimary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Image enregistrée dans ta galerie'),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Voir',
              onPressed: () => OpenFilex.open(savedPath),
            ),
          ),
        );
      }
    } on GalleryException catch (e) {
      // Fermer le dialog de chargement si ouvert
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // Gestion spécifique des erreurs de permissions
      if (context.mounted) {
        if (e.message.contains('refusée définitivement')) {
          // Permission refusée définitivement - proposer d'ouvrir les paramètres
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.settings_outlined,
                    color: Theme.of(context).colorScheme.onInverseSurface,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(e.message)),
                ],
              ),
              duration: const Duration(seconds: 6),
              action: SnackBarAction(
                label: 'Paramètres',
                onPressed: () async {
                  await DeviceService.openSettings();
                },
              ),
            ),
          );
        } else {
          // Autre erreur de permission - proposer de réessayer
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: Theme.of(context).colorScheme.onInverseSurface,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(e.message)),
                ],
              ),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Réessayer',
                onPressed: () => _saveResult(context),
              ),
            ),
          );
        }
      }
    } catch (e) {
      // Fermer le dialog de chargement si ouvert
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // Erreur générale
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Theme.of(context).colorScheme.onInverseSurface,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text('Erreur inattendue : $e')),
              ],
            ),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Réessayer',
              onPressed: () => _saveResult(context),
            ),
          ),
        );
      }
    }
  }
}

// Custom clipper pour le slider de comparaison
class _SliderClipper extends CustomClipper<Rect> {
  final double sliderValue;

  _SliderClipper(this.sliderValue);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * sliderValue, size.height);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) {
    return oldClipper is _SliderClipper &&
        oldClipper.sliderValue != sliderValue;
  }
}
