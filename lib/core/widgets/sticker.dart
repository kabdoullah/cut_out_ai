import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Renders a transparent cutout as a die-cut sticker: a white border that
/// follows the subject's silhouette (the child's alpha, dilated) plus a soft
/// drop shadow. Works on any child with a transparent background — an
/// `Image` of a cutout PNG, or a painted illustration.
///
/// The border is drawn outside the child's bounds, so give it room
/// (at least [outline] of padding) inside any clipping ancestor.
class Sticker extends StatelessWidget {
  final Widget child;
  final double outline;

  /// 0 shows the bare cutout, 1 the full sticker (border + shadow). Lets a
  /// caller animate a cutout "becoming" a sticker.
  final double lift;

  const Sticker({
    super.key,
    required this.child,
    this.outline = 5,
    this.lift = 1,
  });

  @override
  Widget build(BuildContext context) {
    if (lift <= 0) return child;
    final shadow = Theme.of(context).colorScheme.shadow;

    // passthrough: every layer gets the sticker's own constraints, so the
    // silhouettes line up with the child (and a bare CustomPaint child
    // doesn't collapse to zero size under loose constraints).
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: lift,
          child: Transform.translate(
            offset: Offset(0, outline * 0.8 * lift),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.compose(
                outer: ui.ImageFilter.blur(
                  sigmaX: outline * 0.9,
                  sigmaY: outline * 0.9,
                ),
                inner: ui.ImageFilter.dilate(
                  radiusX: outline,
                  radiusY: outline,
                ),
              ),
              child: _silhouette(shadow.withValues(alpha: 0.22)),
            ),
          ),
        ),
        Opacity(
          opacity: lift,
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.dilate(
              radiusX: outline,
              radiusY: outline,
            ),
            child: _silhouette(Colors.white),
          ),
        ),
        child,
      ],
    );
  }

  Widget _silhouette(Color color) => ColorFiltered(
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    child: child,
  );
}
