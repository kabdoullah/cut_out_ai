import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/copy_image_on_long_press.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../../core/widgets/segmented_choice.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../../../core/widgets/square_icon_button.dart';
import '../../../core/widgets/sticker.dart';
import '../../image_processing/providers/image_view_model.dart';
import '../../image_processing/start_cutout.dart';
import '../providers/result_view_model.dart';
import '../widgets/background_color_picker.dart';
import '../widgets/background_image_picker.dart';
import '../widgets/sticker_sheet.dart';

enum _BackgroundTab { color, image }

/// "Ta découpe": the result, large, with the background tools under it and
/// one main action. Closing it is the only moment an interstitial may show.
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
  _BackgroundTab _tab = _BackgroundTab.color;
  bool _isComparing = false;
  double _split = 0.5;

  ResultArgs get _args =>
      (processedPath: widget.processedImagePath, imageId: widget.imageId);

  ResultViewModel get _viewModel =>
      ref.read(resultViewModelProvider(_args).notifier);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = ref.watch(resultViewModelProvider(_args));

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) AdService.showInterstitialIfDue();
      },
      child: Scaffold(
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
                            icon: Icons.close_rounded,
                            tooltip: 'Fermer',
                            onPressed: () => context.popOrGoHome(),
                          ),
                          Expanded(
                            child: Text(
                              'Ta découpe',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          SquareIconButton(
                            icon: Icons.emoji_emotions_outlined,
                            tooltip: 'Sticker',
                            onPressed: () => showStickerSheet(
                              context,
                              widget.processedImagePath,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SquareIconButton(
                            icon: Icons.ios_share_rounded,
                            tooltip: 'Partager',
                            onPressed: () => _openShare(result),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(child: _buildStage(result)),
                    const SizedBox(height: 14),
                    SegmentedChoice<_BackgroundTab>(
                      semanticLabel: 'Type de fond',
                      asTabs: true,
                      height: 38,
                      selected: _tab,
                      onChanged: (tab) => setState(() => _tab = tab),
                      options: const [
                        SegmentOption(_BackgroundTab.color, 'Fond couleur'),
                        SegmentOption(_BackgroundTab.image, 'Fond image'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_tab == _BackgroundTab.color)
                      BackgroundColorPicker(
                        selectedColor: result.backgroundColor,
                        imageBackgroundActive:
                            result.backgroundImageBytes != null,
                        onColorSelected: _viewModel.selectBackgroundColor,
                      )
                    else
                      BackgroundImagePicker(
                        selectedImageBytes: result.backgroundImageBytes,
                        pickedImageBytes: result.pickedImageBytes,
                        onImageSelected: _viewModel.selectBackgroundImage,
                      ),
                    const SizedBox(height: 6),
                    _buildActions(result),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(ResultState result) {
    if (result.isSaved) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => context.goToGallery(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
              child: const Text('Mes créations'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: () =>
                  startCutout(context, ref, ImageSource.gallery, replace: true),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouvelle photo'),
            ),
          ),
        ],
      );
    }

    return FilledButton.icon(
      onPressed: result.isSaving ? null : _save,
      style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
      icon: result.isSaving
          ? SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            )
          : const Icon(Icons.download_rounded),
      label: const Text('Enregistrer dans la galerie'),
    );
  }

  /// The result as it will be exported, at the photo's aspect ratio: the
  /// cutout (as a sticker) over the chosen background or the transparency
  /// checkerboard. "Comparer" lays the original over it, left of a handle.
  Widget _buildStage(ResultState result) {
    final colorScheme = Theme.of(context).colorScheme;
    final processed = File(widget.processedImagePath);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.stage),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Checkerboard(),
          if (!processed.existsSync())
            const _Missing()
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: _AspectFromImage(
                file: processed,
                builder: (context) => _buildComposition(result, processed),
              ),
            ),
          Positioned(
            top: 12,
            right: 12,
            child: _CompareToggle(
              isOn: _isComparing,
              onTap: () => setState(() => _isComparing = !_isComparing),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposition(ResultState result, File processed) {
    final after = Stack(
      fit: StackFit.expand,
      children: [
        if (result.backgroundImageBytes != null)
          Image.memory(result.backgroundImageBytes!, fit: BoxFit.cover)
        else if (result.backgroundColor != null)
          ColoredBox(color: result.backgroundColor!),
        if (_isComparing)
          Image.file(processed, fit: BoxFit.fill)
        else
          Sticker(outline: 2, child: Image.file(processed, fit: BoxFit.fill)),
      ],
    );

    if (!_isComparing) {
      // Copies what is shown: with the chosen background, if any.
      return CopyImageOnLongPress(
        resolvePath: _viewModel.prepareShareFile,
        child: Semantics(image: true, label: 'Image détourée', child: after),
      );
    }

    final original = File(widget.originalImagePath);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void moveTo(double dx) =>
            setState(() => _split = (dx / width).clamp(0.0, 1.0));

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => moveTo(d.localPosition.dx),
          onTapDown: (d) => moveTo(d.localPosition.dx),
          child: Stack(
            fit: StackFit.expand,
            children: [
              after,
              ClipRect(
                clipper: _SplitClipper(_split),
                child: original.existsSync()
                    ? Image.file(original, fit: BoxFit.fill)
                    : const _Missing(),
              ),
              Positioned(
                left: _split * width - 1.5,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 3,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Color(0x4D000000), blurRadius: 8),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: _split * width - 18,
                top: constraints.maxHeight / 2 - 18,
                child: Semantics(
                  slider: true,
                  label: 'Comparaison avant / après',
                  value: '${(_split * 100).round()} % de la photo d\'origine',
                  onIncrease: () =>
                      setState(() => _split = (_split + 0.1).clamp(0, 1)),
                  onDecrease: () =>
                      setState(() => _split = (_split - 0.1).clamp(0, 1)),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      size: 18,
                      color: Color(0xFF17131F),
                    ),
                  ),
                ),
              ),
              const Positioned(left: 12, bottom: 12, child: _Pill('Avant')),
              const Positioned(right: 12, bottom: 12, child: _Pill('Après')),
            ],
          ),
        );
      },
    );
  }

  void _openShare(ResultState result) {
    final creations = ref.read(completedImagesProvider);
    showShareSheet(
      context,
      prepareImage: _viewModel.prepareShareFile,
      imageSubtitle: result.hasBackground
          ? 'Avec le fond choisi'
          : 'L\'image sans son fond',
      allImagePaths: [
        for (final image in creations)
          if (image.processedPath != null) image.processedPath!,
      ],
    );
  }

  Future<void> _save() async {
    HapticFeedback.lightImpact();
    try {
      await _viewModel.saveToGallery();
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Image enregistrée dans ta galerie',
        actionLabel: 'Voir',
        onAction: () => context.goToGallery(),
      );
    } on GalleryException catch (e) {
      if (!mounted) return;
      if (e.permissionDenied) {
        AppToast.show(
          context,
          message: 'CutOut AI n\'a pas accès à ta galerie pour enregistrer.',
          kind: ToastKind.warning,
          actionLabel: 'Réglages',
          onAction: PermissionService.openDeviceSettings,
        );
      } else {
        _showSaveFailed();
      }
    } catch (_) {
      if (mounted) _showSaveFailed();
    }
  }

  void _showSaveFailed() {
    AppToast.show(
      context,
      message: 'L\'enregistrement n\'a pas abouti. Vérifie l\'espace libre.',
      kind: ToastKind.error,
      actionLabel: 'Réessayer',
      onAction: _save,
    );
  }
}

/// Sizes its child to the aspect ratio of [file]'s image, centered.
class _AspectFromImage extends StatefulWidget {
  final File file;
  final WidgetBuilder builder;

  const _AspectFromImage({required this.file, required this.builder});

  @override
  State<_AspectFromImage> createState() => _AspectFromImageState();
}

class _AspectFromImageState extends State<_AspectFromImage> {
  double? _aspect;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (mounted) {
      setState(() => _aspect = info.image.width / info.image.height);
    }
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream?.removeListener(_listener);
    _stream = FileImage(
      widget.file,
    ).resolve(createLocalImageConfiguration(context));
    _stream!.addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aspect = _aspect;
    if (aspect == null) return const SizedBox.shrink();
    return Center(
      child: AspectRatio(aspectRatio: aspect, child: widget.builder(context)),
    );
  }
}

class _CompareToggle extends StatelessWidget {
  final bool isOn;
  final VoidCallback onTap;

  const _CompareToggle({required this.isOn, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = isOn ? colorScheme.onPrimary : const Color(0xFF17131F);
    return Semantics(
      button: true,
      toggled: isOn,
      label: isOn ? 'Terminer la comparaison' : 'Comparer avant / après',
      excludeSemantics: true,
      child: Material(
        color: isOn
            ? colorScheme.primary
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        elevation: 0,
        shadowColor: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF17131F).withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.compare_rounded, size: 16, color: ink),
                const SizedBox(width: 6),
                Text(
                  isOn ? 'Terminer' : 'Comparer',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;

  const _Pill(this.text);

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFF17131F).withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Text(
        'Image introuvable',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SplitClipper extends CustomClipper<Rect> {
  final double split;

  const _SplitClipper(this.split);

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, size.width * split, size.height);

  @override
  bool shouldReclip(_SplitClipper oldClipper) => oldClipper.split != split;
}
