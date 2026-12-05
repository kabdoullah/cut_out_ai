import 'dart:typed_data';
import 'dart:ui';

import 'package:cutout_ai/features/id_photo/models/face_check.dart';
import 'package:cutout_ai/features/id_photo/services/id_photo_composer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// 200 × 200: left half red, right half blue, top 20 rows transparent.
Uint8List _source() {
  final image = img.Image(width: 200, height: 200, numChannels: 4);
  for (var y = 20; y < 200; y++) {
    for (var x = 0; x < 200; x++) {
      x < 100
          ? image.setPixelRgba(x, y, 255, 0, 0, 255)
          : image.setPixelRgba(x, y, 0, 0, 255, 255);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

img.Image _render(double angle) {
  final photo = renderIdPhoto(
    IdRenderRequest(
      source: _source(),
      crop: (0, 0, 200, 200),
      center: (100, 110),
      angleDegrees: angle,
      width: 50,
      height: 50,
      background: 0xFFFFFFFF,
    ),
  );
  return img.decodePng(photo.png)!;
}

void main() {
  test('renders at the exact size, transparent areas on the background', () {
    final out = _render(0);
    expect(out.width, 50);
    expect(out.height, 50);
    final top = out.getPixel(25, 1);
    expect([top.r, top.g, top.b], [255, 255, 255]);
    final left = out.getPixel(10, 30);
    expect([left.r, left.g, left.b], [255, 0, 0]);
  });

  test('rotates around the face', () {
    final out = _render(180);
    // Half-turn: the blue right half now shows on the left.
    final left = out.getPixel(10, 30);
    expect([left.r, left.g, left.b], [0, 0, 255]);
  });

  test('eye line angle and automatic straightening', () {
    const face = DetectedFace(
      box: Rect.fromLTWH(0, 0, 100, 120),
      leftEye: Offset(70, 50),
      rightEye: Offset(30, 40),
    );
    // From (30, 40) to (70, 50): right side lower, about 14°.
    expect(face.eyeLineAngle, closeTo(14.04, 0.01));
    expect(autoStraightenAngle(face), face.eyeLineAngle);

    const steep = DetectedFace(
      box: Rect.fromLTWH(0, 0, 100, 120),
      leftEye: Offset(60, 80),
      rightEye: Offset(30, 40),
    );
    expect(autoStraightenAngle(steep), 0);
  });

  test('a tilt that can be straightened is not reported', () {
    final verdict = evaluateFace(
      imageWidth: 1500,
      imageHeight: 2000,
      sharpness: 120,
      faces: const [
        DetectedFace(
          box: Rect.fromLTWH(400, 300, 480, 600),
          roll: 15,
          leftEye: Offset(700, 520),
          rightEye: Offset(560, 480),
        ),
      ],
    );
    expect(verdict.issues, isNot(contains(IdIssue.tilted)));
  });
}
