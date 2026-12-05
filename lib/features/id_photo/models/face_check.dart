import 'dart:math' as math;
import 'dart:ui';

import 'package:equatable/equatable.dart';

/// A face found on the photo, in the prepared photo's pixels.
class DetectedFace extends Equatable {
  final Rect box;

  /// Head turned left/right (degrees).
  final double? yaw;

  /// Head tilted towards a shoulder (degrees).
  final double? roll;
  final double? leftEyeOpen;
  final double? rightEyeOpen;

  /// Eye centers (landmarks), when found.
  final Offset? leftEye;
  final Offset? rightEye;

  const DetectedFace({
    required this.box,
    this.yaw,
    this.roll,
    this.leftEyeOpen,
    this.rightEyeOpen,
    this.leftEye,
    this.rightEye,
  });

  /// Angle of the line through the eyes in the photo (degrees, positive
  /// when the eye on the right of the image is lower). Rotating the photo
  /// by this angle levels the eyes. Null without both landmarks.
  double? get eyeLineAngle {
    final a = leftEye, b = rightEye;
    if (a == null || b == null) return null;
    final (from, to) = a.dx <= b.dx ? (a, b) : (b, a);
    final dx = to.dx - from.dx;
    if (dx == 0) return null;
    return math.atan2(to.dy - from.dy, dx) * 180 / math.pi;
  }

  @override
  List<Object?> get props => [
    box,
    yaw,
    roll,
    leftEyeOpen,
    rightEyeOpen,
    leftEye,
    rightEye,
  ];
}

/// Why a photo cannot be used at all.
enum IdRejection { noFace, multipleFaces, unusable }

/// What can be fixed by retaking the photo (or accepted after checking).
enum IdIssue { blurry, faceTooSmall, tilted, turned, eyesClosed }

/// Outcome of the automatic check. Indicative only: the administration
/// remains the judge.
class FaceVerdict extends Equatable {
  final IdRejection? rejection;
  final List<IdIssue> issues;

  /// The single face kept for framing, when there is one.
  final DetectedFace? face;

  const FaceVerdict._({this.rejection, this.issues = const [], this.face});

  const FaceVerdict.rejected(IdRejection rejection)
    : this._(rejection: rejection);

  bool get isRejected => rejection != null;
  bool get isClean => !isRejected && issues.isEmpty;

  @override
  List<Object?> get props => [rejection, issues, face];
}

/// Thresholds of the check. Tuned on the side of caution: an issue only
/// asks the user to look, it never blocks.
class FaceCheckThresholds {
  FaceCheckThresholds._();

  /// Shorter side of the photo, in pixels.
  static const minImageSide = 400;

  /// Faces smaller than this fraction of the largest one are background.
  static const backgroundFaceRatio = 0.4;

  /// Face height over the photo height.
  static const minFaceRatio = 0.15;

  /// Face height in pixels, for a sharp 300 dpi print.
  static const minFacePixels = 160;
  static const maxRollDegrees = 8.0;

  /// Tilts up to this angle are leveled automatically (eye line).
  static const maxStraightenDegrees = 20.0;
  static const maxYawDegrees = 12.0;
  static const closedEyeProbability = 0.3;

  /// Variance of the Laplacian on the face, scaled to 256 px wide.
  static const minSharpness = 40.0;
}

/// Turns the raw measurements into a verdict.
FaceVerdict evaluateFace({
  required int imageWidth,
  required int imageHeight,
  required List<DetectedFace> faces,
  double? sharpness,
}) {
  if (imageWidth < FaceCheckThresholds.minImageSide ||
      imageHeight < FaceCheckThresholds.minImageSide) {
    return const FaceVerdict.rejected(IdRejection.unusable);
  }
  if (faces.isEmpty) return const FaceVerdict.rejected(IdRejection.noFace);

  final largest = faces.reduce((a, b) => a.box.height >= b.box.height ? a : b);
  final people = faces.where(
    (f) =>
        f.box.height >=
        largest.box.height * FaceCheckThresholds.backgroundFaceRatio,
  );
  if (people.length > 1) {
    return const FaceVerdict.rejected(IdRejection.multipleFaces);
  }

  final face = largest;
  final issues = <IdIssue>[
    if (sharpness != null && sharpness < FaceCheckThresholds.minSharpness)
      IdIssue.blurry,
    if (face.box.height / imageHeight < FaceCheckThresholds.minFaceRatio ||
        face.box.height < FaceCheckThresholds.minFacePixels)
      IdIssue.faceTooSmall,
    if (!_canStraighten(face) &&
        (face.roll ?? 0).abs() > FaceCheckThresholds.maxRollDegrees)
      IdIssue.tilted,
    if ((face.yaw ?? 0).abs() > FaceCheckThresholds.maxYawDegrees)
      IdIssue.turned,
    if (face.leftEyeOpen != null &&
        face.rightEyeOpen != null &&
        face.leftEyeOpen! < FaceCheckThresholds.closedEyeProbability &&
        face.rightEyeOpen! < FaceCheckThresholds.closedEyeProbability)
      IdIssue.eyesClosed,
  ];
  return FaceVerdict._(issues: issues, face: face);
}

/// A tilted head is fixed by rotating the photo when the eye line is known
/// and within [FaceCheckThresholds.maxStraightenDegrees].
bool _canStraighten(DetectedFace face) {
  final angle = face.eyeLineAngle;
  return angle != null &&
      angle.abs() <= FaceCheckThresholds.maxStraightenDegrees;
}

/// The rotation that levels the eyes, 0 when unknown or out of range.
double autoStraightenAngle(DetectedFace face) =>
    _canStraighten(face) ? face.eyeLineAngle! : 0;
