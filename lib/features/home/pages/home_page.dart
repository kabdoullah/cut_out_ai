import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/config/app_config.dart';
import '../../../core/models/app_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/cut_line_painter.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../../core/widgets/sticker.dart';
import '../../../core/widgets/theme_switcher.dart';
import '../../image_processing/providers/image_view_model.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final stats = ref.watch(imageStatsProvider);
    final recent = ref.watch(completedImagesProvider).take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppConfig.appName,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 24),
        ),
        actions: [
          const ThemeSwitcher(),
          SizedBox(width: 8.w),
        ],
      ),
      body: CuttingMat(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
          child: ContentWidthLimiter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CutoutHero(),
                SizedBox(height: 28.h),
                Text(
                  'Détoure\ntes photos.',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: 52.sp,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  'Le fond disparaît, ton sujet reste. Tout se passe sur '
                  'ton téléphone, même hors connexion.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 28.h),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.pushToImagePicker();
                    },
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Choisir une photo'),
                  ),
                ),
                if (stats.completed > 0) ...[
                  SizedBox(height: 12.h),
                  _RecentCutouts(images: recent, count: stats.completed),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shortcut to the gallery: the latest cutouts as overlapping stickers.
class _RecentCutouts extends StatelessWidget {
  final List<AppImage> images;
  final int count;

  const _RecentCutouts({required this.images, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final thumb = 44.w;
    final step = thumb * 0.62;

    return Material(
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushToGallery(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Row(
            children: [
              SizedBox(
                width: thumb + step * (images.length - 1),
                height: thumb,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = images.length - 1; i >= 0; i--)
                      Positioned(
                        left: step * i,
                        top: 0,
                        width: thumb,
                        height: thumb,
                        child: Sticker(
                          outline: 2.5,
                          child: _thumbnail(images[i]),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mes découpes', style: theme.textTheme.titleMedium),
                    Text(
                      count > 1
                          ? '$count découpes enregistrées'
                          : '1 découpe enregistrée',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbnail(AppImage image) {
    final path = image.processedPath ?? image.originalPath;
    return Image.file(
      File(path),
      fit: BoxFit.contain,
      cacheWidth: 160,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}

/// The product in one moment: a dashed cut line traces around a subject,
/// the photo background drops away to transparency, and the subject lifts
/// off as a sticker. Plays once; jumps to the end under reduce-motion.
class _CutoutHero extends StatefulWidget {
  const _CutoutHero();

  @override
  State<_CutoutHero> createState() => _CutoutHeroState();
}

class _CutoutHeroState extends State<_CutoutHero>
    with SingleTickerProviderStateMixin {
  // One timeline: a short pause, then trace → drop → lift.
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 2150),
    vsync: this,
  );

  late final Animation<double> _trace = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.12, 0.56, curve: Curves.easeInOut),
  );
  late final Animation<double> _drop = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.56, 0.75, curve: Curves.easeOut),
  );
  late final Animation<double> _lift = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.7, 1.0, curve: Curves.easeOutBack),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final subjectSize = Size(150.w, 168.w);

    return Semantics(
      image: true,
      label: 'Exemple : un portrait dont le fond est supprimé',
      excludeSemantics: true,
      child: Container(
        height: 260.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final lift = _lift.value.clamp(0.0, 1.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                const Checkerboard(cellSize: 12),
                Opacity(
                  opacity: 1 - _drop.value,
                  child: CustomPaint(
                    painter: _ScenePainter(colorScheme: colorScheme),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, 0.55),
                  child: Transform.rotate(
                    angle: -0.06 * _lift.value,
                    child: Transform.scale(
                      scale: 1 + 0.04 * _lift.value,
                      child: SizedBox.fromSize(
                        size: subjectSize,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: Sticker(
                                outline: 6,
                                lift: lift,
                                child: CustomPaint(
                                  painter: _SubjectPainter(
                                    colorScheme: colorScheme,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Opacity(
                                opacity: 1 - _drop.value,
                                child: CustomPaint(
                                  painter: CutLinePainter(
                                    color: colorScheme.onSurface,
                                    progress: _trace.value,
                                    strokeWidth: 2.5,
                                    shape: _subjectPath,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// A head-and-shoulders portrait — the most common thing people cut out.
Path _subjectPath(Size s) {
  final w = s.width;
  final h = s.height;
  final head = Path()
    ..addOval(
      Rect.fromCircle(center: Offset(w * 0.5, h * 0.29), radius: h * 0.19),
    );
  final neck = Path()
    ..addRect(Rect.fromLTWH(w * 0.41, h * 0.40, w * 0.18, h * 0.2));
  final body = Path()
    ..moveTo(w * 0.04, h)
    ..cubicTo(w * 0.04, h * 0.7, w * 0.24, h * 0.57, w * 0.5, h * 0.57)
    ..cubicTo(w * 0.76, h * 0.57, w * 0.96, h * 0.7, w * 0.96, h)
    ..close();
  return Path.combine(
    PathOperation.union,
    Path.combine(PathOperation.union, head, neck),
    body,
  );
}

class _SubjectPainter extends CustomPainter {
  final ColorScheme colorScheme;

  const _SubjectPainter({required this.colorScheme});

  @override
  void paint(Canvas canvas, Size size) {
    final outline = _subjectPath(size);
    canvas.drawPath(outline, Paint()..color = colorScheme.primary);

    // Face and neck in a lighter tone, clipped to the silhouette.
    canvas.save();
    canvas.clipPath(outline);
    final skin = Paint()
      ..color = Color.lerp(colorScheme.primaryContainer, Colors.white, 0.2)!;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.31),
      size.height * 0.165,
      skin,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.41,
        size.height * 0.42,
        size.width * 0.18,
        size.height * 0.16,
      ),
      skin,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SubjectPainter oldDelegate) =>
      oldDelegate.colorScheme != colorScheme;
}

// The "original photo" behind the subject: sky, sun, a hill.
class _ScenePainter extends CustomPainter {
  final ColorScheme colorScheme;

  const _ScenePainter({required this.colorScheme});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sky = Color.lerp(colorScheme.primaryContainer, Colors.white, 0.35)!;
    final hill = Color.lerp(
      colorScheme.primary,
      AppTheme.primaryViolet,
      0.5,
    )!.withValues(alpha: 0.55);

    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.26),
      h * 0.11,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    final hillPath = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.3, h * 0.5, w * 0.62, h * 0.66)
      ..quadraticBezierTo(w * 0.85, h * 0.76, w, h * 0.62)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, Paint()..color = hill);
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.colorScheme != colorScheme;
}
