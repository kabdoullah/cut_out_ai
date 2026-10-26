import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/models/app_image.dart';
import '../../../core/models/app_state.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/cut_line_painter.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../providers/image_view_model.dart';

class ProcessingPage extends ConsumerStatefulWidget {
  final String imagePath;

  const ProcessingPage({super.key, required this.imagePath});

  @override
  ConsumerState<ProcessingPage> createState() => _ProcessingPageMVVMState();
}

class _ProcessingPageMVVMState extends ConsumerState<ProcessingPage>
    with SingleTickerProviderStateMixin {
  // Marching ants around the photo while the model runs.
  late final AnimationController _antsController = AnimationController(
    duration: const Duration(milliseconds: 900),
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyMotionPreference();
  }

  // The ants loop forever while processing — freeze them under reduce-motion
  // instead of animating indefinitely regardless of the setting.
  void _applyMotionPreference() {
    if (MediaQuery.of(context).disableAnimations) {
      _antsController.stop();
    } else if (!_antsController.isAnimating) {
      _antsController.repeat();
    }
  }

  @override
  void dispose() {
    _antsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    ref.listen<AppState>(imageViewModelProvider, (previous, next) {
      // Only the visible page swaps itself for the result: pushReplacement
      // replaces the top route, so a call from a page underneath would
      // replace the wrong one and leave this page stranded in the stack.
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      final currentImage = next.currentImage;
      if (currentImage != null &&
          currentImage.status.isCompleted &&
          currentImage.processedPath != null) {
        context.replaceWithResult(
          originalPath: currentImage.originalPath,
          processedPath: currentImage.processedPath!,
          imageId: currentImage.id,
        );
      }
    });

    final state = ref.watch(imageViewModelProvider);
    final currentImage = state.currentImage;
    final status = currentImage?.status ?? AppImageStatus.processing;
    final failed = status.isFailed;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          if (status.isProcessing)
            TextButton(
              onPressed: () => context.popOrGoHome(),
              child: const Text('Annuler'),
            ),
          SizedBox(width: 8.w),
        ],
      ),
      body: CuttingMat(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 24.h),
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Center(
                      child: _buildPhoto(
                        currentImage?.originalPath ?? widget.imagePath,
                        colorScheme,
                        failed: failed,
                      ),
                    ),
                  ),
                  SizedBox(height: 28.h),
                  Text(_title(status), style: theme.textTheme.headlineLarge),
                  SizedBox(height: 8.h),
                  Text(
                    _subtitle(status),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  if (failed)
                    _buildFailureActions(currentImage)
                  else if (!reduceMotion)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: const LinearProgressIndicator(minHeight: 3),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoto(
    String path,
    ColorScheme colorScheme, {
    required bool failed,
  }) {
    final file = File(path);
    final photo = file.existsSync()
        ? Image.file(
            file,
            fit: BoxFit.contain,
            cacheWidth: 1080,
            errorBuilder: (_, _, _) => _photoPlaceholder(colorScheme),
          )
        : _photoPlaceholder(colorScheme);

    return Semantics(
      image: true,
      label: 'Photo en cours de détourage',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _antsController,
        builder: (context, child) => CustomPaint(
          foregroundPainter: CutLinePainter(
            color: failed ? colorScheme.error : colorScheme.primary,
            phase: _antsController.value * 12,
            strokeWidth: 2,
            radius: 4,
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Opacity(opacity: failed ? 0.5 : 1, child: photo),
          ),
        ),
      ),
    );
  }

  Widget _photoPlaceholder(ColorScheme colorScheme) {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildFailureActions(AppImage? currentImage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: currentImage == null
              ? null
              : () {
                  final viewModel = ref.read(imageViewModelProvider.notifier);
                  viewModel.clearError();
                  viewModel.retryProcessing(currentImage.id);
                },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Réessayer'),
        ),
        SizedBox(height: 8.h),
        TextButton(
          onPressed: () {
            ref.read(imageViewModelProvider.notifier).clearError();
            context.popOrGoHome();
          },
          child: const Text('Choisir une autre photo'),
        ),
      ],
    );
  }

  String _title(AppImageStatus status) {
    switch (status) {
      case AppImageStatus.pending:
        return 'Préparation';
      case AppImageStatus.processing:
        return 'Détourage en cours';
      case AppImageStatus.completed:
        return 'C\'est découpé';
      case AppImageStatus.failed:
        return 'Le détourage a échoué';
    }
  }

  String _subtitle(AppImageStatus status) {
    switch (status) {
      case AppImageStatus.pending:
      case AppImageStatus.processing:
        return 'Le modèle tourne sur ton téléphone. '
            'Ça prend quelques secondes.';
      case AppImageStatus.completed:
        return 'Ouverture du résultat.';
      case AppImageStatus.failed:
        return 'Réessaie, ou choisis une photo où le sujet est plus net.';
    }
  }
}
