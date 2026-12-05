import 'dart:ui';

import 'package:cutout_ai/features/id_photo/models/face_check.dart';
import 'package:flutter_test/flutter_test.dart';

DetectedFace _face({
  double height = 600,
  double top = 300,
  double? yaw = 0,
  double? roll = 0,
  double? eyes = 0.9,
}) => DetectedFace(
  box: Rect.fromLTWH(400, top, height * 0.8, height),
  yaw: yaw,
  roll: roll,
  leftEyeOpen: eyes,
  rightEyeOpen: eyes,
);

FaceVerdict _evaluate(List<DetectedFace> faces, {double sharpness = 120}) =>
    evaluateFace(
      imageWidth: 1500,
      imageHeight: 2000,
      faces: faces,
      sharpness: sharpness,
    );

void main() {
  test('a sharp, straight, single face is clean', () {
    final verdict = _evaluate([_face()]);
    expect(verdict.isClean, isTrue);
    expect(verdict.face, isNotNull);
  });

  test('rejects tiny images, no face and several people', () {
    expect(
      evaluateFace(
        imageWidth: 300,
        imageHeight: 2000,
        faces: [_face()],
      ).rejection,
      IdRejection.unusable,
    );
    expect(_evaluate([]).rejection, IdRejection.noFace);
    expect(
      _evaluate([_face(), _face(height: 400)]).rejection,
      IdRejection.multipleFaces,
    );
  });

  test('ignores small faces in the background', () {
    final verdict = _evaluate([_face(), _face(height: 120)]);
    expect(verdict.isRejected, isFalse);
    expect(verdict.face!.box.height, 600);
  });

  test('lists every fixable issue', () {
    final verdict = _evaluate([
      _face(height: 200, roll: 15, yaw: -20, eyes: 0.1),
    ], sharpness: 10);
    expect(verdict.isRejected, isFalse);
    expect(verdict.issues, [
      IdIssue.blurry,
      IdIssue.faceTooSmall,
      IdIssue.tilted,
      IdIssue.turned,
      IdIssue.eyesClosed,
    ]);
  });

  test('unknown angles and eyes are not reported as issues', () {
    final verdict = _evaluate([_face(yaw: null, roll: null, eyes: null)]);
    expect(verdict.isClean, isTrue);
  });
}
