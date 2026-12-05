import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Illustration variants of [IdFace]: the good shot and what to avoid.
enum IdFaceVariant { ok, glasses, tilt, closed, blur, multi, none, small }

/// A parameterised portrait illustration (140 × 180, cropped to fill), used
/// for shot tips, the analysis screen and sample sheets. Never a real photo.
class IdFace extends StatelessWidget {
  final IdFaceVariant variant;
  final Color background;

  const IdFace({
    super.key,
    this.variant = IdFaceVariant.ok,
    this.background = const Color(0xFFE5E7EB),
  });

  static String labelOf(IdFaceVariant variant) => switch (variant) {
    IdFaceVariant.ok => 'Portrait de face, bien cadré',
    IdFaceVariant.glasses => 'Portrait avec lunettes de soleil',
    IdFaceVariant.tilt => 'Portrait avec la tête inclinée',
    IdFaceVariant.closed => 'Portrait avec les yeux fermés',
    IdFaceVariant.blur => 'Portrait flou',
    IdFaceVariant.multi => 'Photo avec deux personnes',
    IdFaceVariant.none => 'Photo sans visage',
    IdFaceVariant.small => 'Portrait pris de trop loin',
  };

  @override
  Widget build(BuildContext context) {
    Widget face = CustomPaint(
      painter: _IdFacePainter(variant: variant, background: background),
      size: Size.infinite,
    );
    if (variant == IdFaceVariant.blur) {
      face = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 2.2, sigmaY: 2.2),
        child: face,
      );
    }
    return Semantics(
      image: true,
      label: labelOf(variant),
      excludeSemantics: true,
      child: ClipRect(child: face),
    );
  }
}

class _IdFacePainter extends CustomPainter {
  final IdFaceVariant variant;
  final Color background;

  const _IdFacePainter({required this.variant, required this.background});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    // viewBox 0 0 140 180, "xMidYMid slice".
    final scale = [
      size.width / 140,
      size.height / 180,
    ].reduce((a, b) => a > b ? a : b);
    canvas.save();
    canvas.translate(
      (size.width - 140 * scale) / 2,
      (size.height - 180 * scale) / 2,
    );
    canvas.scale(scale);

    if (variant == IdFaceVariant.none) {
      _plant(canvas);
    } else {
      if (variant == IdFaceVariant.multi) {
        canvas.save();
        canvas.translate(58, 30);
        canvas.scale(0.74);
        _person(canvas, second: true);
        canvas.restore();
      }
      canvas.save();
      if (variant == IdFaceVariant.multi) {
        canvas.translate(-22, 26);
        canvas.scale(0.8);
      } else if (variant == IdFaceVariant.small) {
        canvas.translate(42, 64);
        canvas.scale(0.42);
      }
      _person(canvas);
      canvas.restore();
    }
    canvas.restore();
  }

  Paint _fill(int argb) => Paint()..color = Color(argb);

  Paint _stroke(int argb, double width) => Paint()
    ..color = Color(argb)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _plant(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromLTRBR(44, 96, 96, 160, const Radius.circular(6)),
      _fill(0xFFC9673E),
    );
    canvas.drawPath(
      Path()
        ..moveTo(70, 98)
        ..cubicTo(50, 90, 40, 66, 46, 44)
        ..cubicTo(62, 54, 70, 74, 70, 98)
        ..close(),
      _fill(0xFF3E8E5B),
    );
    canvas.drawPath(
      Path()
        ..moveTo(70, 98)
        ..cubicTo(90, 90, 100, 66, 94, 44)
        ..cubicTo(78, 54, 70, 74, 70, 98)
        ..close(),
      _fill(0xFF59AE74),
    );
  }

  void _person(Canvas canvas, {bool second = false}) {
    final body = Path()
      ..moveTo(18, 180)
      ..cubicTo(22, 146, 46, 132, 70, 132)
      ..cubicTo(94, 132, 118, 146, 122, 180)
      ..close();
    canvas.drawPath(body, _fill(second ? 0xFF6D5A8C : 0xFF3B3355));
    if (!second) {
      canvas.drawPath(
        Path()
          ..moveTo(58, 134)
          ..lineTo(70, 150)
          ..lineTo(82, 134)
          ..close(),
        _fill(0xFFF3F0F9),
      );
    }
    canvas.drawRRect(
      RRect.fromLTRBR(60, 112, 80, 138, const Radius.circular(8)),
      _fill(second ? 0xFF7A4A30 : 0xFFB9825E),
    );

    canvas.save();
    if (!second && variant == IdFaceVariant.tilt) {
      canvas.translate(70, 120);
      canvas.rotate(-14 * 3.1415926 / 180);
      canvas.translate(-70, -120);
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(70, 84), width: 60, height: 74),
      _fill(second ? 0xFF8D5A3B : 0xFFC68E67),
    );
    if (!second) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(40.5, 86), width: 8, height: 14),
        _fill(0xFFB9825E),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(99.5, 86), width: 8, height: 14),
        _fill(0xFFB9825E),
      );
    }
    final hair = second
        ? (Path()
            ..moveTo(38, 84)
            ..cubicTo(34, 46, 56, 38, 70, 38)
            ..cubicTo(88, 38, 106, 48, 102, 84)
            ..cubicTo(98, 62, 88, 54, 70, 54)
            ..cubicTo(52, 54, 42, 62, 38, 84)
            ..close())
        : (Path()
            ..moveTo(40, 80)
            ..cubicTo(38, 50, 52, 41, 70, 41)
            ..cubicTo(90, 41, 103, 53, 100, 80)
            ..cubicTo(97, 63, 86, 57, 70, 57)
            ..cubicTo(54, 57, 44, 63, 40, 80)
            ..close());
    canvas.drawPath(hair, _fill(second ? 0xFF17110E : 0xFF2A1E1A));

    if (second) {
      canvas.drawCircle(const Offset(59, 86), 3, _fill(0xFF17110E));
      canvas.drawCircle(const Offset(81, 86), 3, _fill(0xFF17110E));
      canvas.drawPath(
        Path()
          ..moveTo(62, 104)
          ..quadraticBezierTo(70, 108, 78, 104),
        _stroke(0xFF4A2A1C, 2.5),
      );
    } else {
      final eyeHeight = variant == IdFaceVariant.closed ? 1.6 : 6.0;
      for (final x in [59.0, 81.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 84), width: 6, height: eyeHeight),
          _fill(0xFF2A1E1A),
        );
      }
      canvas.drawPath(
        Path()
          ..moveTo(55, 76)
          ..quadraticBezierTo(59, 74, 63, 76)
          ..moveTo(77, 76)
          ..quadraticBezierTo(81, 74, 85, 76),
        _stroke(0xFF2A1E1A, 2),
      );
      canvas.drawPath(
        Path()
          ..moveTo(68, 88)
          ..quadraticBezierTo(70, 95, 72, 92),
        _stroke(0xFFA8724F, 2),
      );
      canvas.drawPath(
        Path()
          ..moveTo(62, 103)
          ..quadraticBezierTo(70, 106, 78, 103),
        _stroke(0xFF7A4A35, 2.5),
      );
      if (variant == IdFaceVariant.glasses) {
        final lens = _fill(0xFF111015);
        canvas.drawRRect(
          RRect.fromLTRBR(47, 78, 67, 90, const Radius.circular(5)),
          lens,
        );
        canvas.drawRRect(
          RRect.fromLTRBR(73, 78, 93, 90, const Radius.circular(5)),
          lens,
        );
        canvas.drawLine(
          const Offset(67, 83),
          const Offset(73, 83),
          _stroke(0xFF111015, 2.5),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IdFacePainter oldDelegate) =>
      oldDelegate.variant != variant || oldDelegate.background != background;
}
