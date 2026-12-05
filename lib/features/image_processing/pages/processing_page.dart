import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/config/app_config.dart';
import '../../../core/models/app_image.dart';
import '../../../core/models/app_state.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/background_removal_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/progress_steps.dart';
import '../../../core/widgets/rise.dart';
import '../../settings/widgets/cutout_tips_sheet.dart';
import '../providers/image_view_model.dart';
import '../start_cutout.dart';

/// "Détourage en cours": the photo with a scanning cut line, the real
/// processing steps, and a readable error with a way out if it fails.
class ProcessingPage extends ConsumerWidget {
  final String imagePath;

  const ProcessingPage({super.key, required this.imagePath});

  static const _steps = [
    'Préparation de la photo',
    'Détourage sur ton téléphone',
    'Création de l\'image transparente',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final failure = state.failure;
    final isDone = currentImage?.status.isCompleted ?? false;
    final stepIndex = isDone
        ? _steps.length
        : (state.processingStage ?? RemovalStage.preparing).index;

    return Scaffold(
      body: CuttingMat(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 52,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => context.goToHome(),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface,
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Annuler'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: _PhotoCard(
                        path: currentImage?.originalPath ?? imagePath,
                        failed: failure != null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (failure != null)
                    _FailureView(failure: failure, image: currentImage)
                  else
                    _ProgressView(stepIndex: stepIndex, steps: _steps),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressView extends StatelessWidget {
  final int stepIndex;
  final List<String> steps;

  const _ProgressView({required this.stepIndex, required this.steps});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = switch (stepIndex) {
      0 => 'Préparation',
      1 || 2 => 'Détourage en cours',
      _ => 'C\'est découpé',
    };

    return Rise(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(title, style: theme.textTheme.headlineLarge),
          ),
          const SizedBox(height: 6),
          Text(
            'Le modèle tourne sur ton téléphone. Garde l\'app ouverte, ça '
            'prend quelques secondes.',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          const IndeterminateBar(semanticLabel: 'Détourage en cours'),
          const SizedBox(height: 16),
          ProgressSteps(steps: steps, current: stepIndex),
        ],
      ),
    );
  }
}

class _FailureView extends ConsumerWidget {
  final ProcessingFailure failure;
  final AppImage? image;

  const _FailureView({required this.failure, required this.image});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final tooLarge = failure.kind == ProcessingFailureKind.tooLarge;

    final title = tooLarge
        ? 'Cette photo est trop lourde'
        : 'Le détourage a échoué';
    final text = tooLarge
        ? 'Elle fait ${_megabytes(failure.sizeMB ?? 0)} Mo, la limite est de '
              '${AppConfig.maxImageSizeMB} Mo. Choisis une autre photo ou une '
              'version plus légère.'
        : 'Réessaie, ou choisis une photo où le sujet est plus net.';

    void pickAnother() =>
        startCutout(context, ref, ImageSource.gallery, replace: true);

    return Rise(
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconTile(
                icon: Icons.warning_amber_rounded,
                size: 44,
                background: palette.koBackground,
                foreground: palette.ko,
              ),
            ),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: tooLarge
                  ? pickAnother
                  : () {
                      final current = image;
                      if (current == null) {
                        pickAnother();
                        return;
                      }
                      ref
                          .read(imageViewModelProvider.notifier)
                          .retryProcessing(current.id);
                    },
              style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
              child: Text(tooLarge ? 'Choisir une autre photo' : 'Réessayer'),
            ),
            TextButton(
              onPressed: tooLarge
                  ? () => showCutoutTipsSheet(context)
                  : pickAnother,
              child: Text(
                tooLarge ? 'Voir les conseils' : 'Choisir une autre photo',
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _megabytes(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');
}

/// The photo being cut out, with a dashed cut line sweeping over it.
class _PhotoCard extends StatefulWidget {
  final String path;
  final bool failed;

  const _PhotoCard({required this.path, required this.failed});

  @override
  State<_PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<_PhotoCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_PhotoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  // The line loops while working — frozen under reduce-motion or on error.
  void _sync() {
    final run = !widget.failed && !MediaQuery.of(context).disableAnimations;
    if (run && !_scan.isAnimating) {
      _scan.repeat(reverse: true);
    } else if (!run) {
      _scan.stop();
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final file = File(widget.path);

    return Semantics(
      image: true,
      label: 'Photo en cours de détourage',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300, maxHeight: 360),
        child: AspectRatio(
          aspectRatio: 300 / 360,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadii.stage),
              boxShadow: AppShadows.floating,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (file.existsSync())
                  Image.file(
                    file,
                    fit: BoxFit.cover,
                    cacheWidth: 900,
                    errorBuilder: (_, _, _) => ColoredBox(color: palette.soft),
                  )
                else
                  ColoredBox(color: palette.soft),
                if (widget.failed)
                  ColoredBox(color: palette.scrim)
                else
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_scan.value);
                      return Align(
                        alignment: Alignment(0, -0.76 + 1.44 * t),
                        child: CustomPaint(
                          size: const Size(double.infinity, 2),
                          painter: _DashedLinePainter(colorScheme.primary),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 1), Offset(x + 6, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
