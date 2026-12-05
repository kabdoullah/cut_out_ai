import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../models/face_check.dart';

/// The photo, upright and at a workable size, stored in app storage.
class PreparedPhoto {
  final String path;
  final int width;
  final int height;

  const PreparedPhoto(this.path, this.width, this.height);
}

/// The photo could not be decoded (damaged or unsupported).
class UnreadablePhotoException implements Exception {
  const UnreadablePhotoException();
}

/// On-device face measurements: ML Kit for the faces, a Laplacian variance
/// for sharpness. Nothing leaves the phone.
class FaceAnalysisService {
  static const _maxSide = 2400;

  /// Decodes [sourcePath], applies its EXIF orientation, caps its size and
  /// writes it as JPEG into app storage, where it survives for a resume.
  Future<PreparedPhoto> prepare(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final dir = await getApplicationSupportDirectory();
    final target = File('${dir.path}/id_photo/source.jpg');
    await target.parent.create(recursive: true);

    final result = await Isolate.run(() => _normalize(bytes));
    if (result == null) throw const UnreadablePhotoException();
    await target.writeAsBytes(result.$1, flush: true);
    return PreparedPhoto(target.path, result.$2, result.$3);
  }

  Future<List<DetectedFace>> detectFaces(String path) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.05,
      ),
    );
    try {
      final faces = await detector.processImage(InputImage.fromFilePath(path));
      return [
        for (final face in faces)
          DetectedFace(
            box: face.boundingBox,
            yaw: face.headEulerAngleY,
            roll: face.headEulerAngleZ,
            leftEyeOpen: face.leftEyeOpenProbability,
            rightEyeOpen: face.rightEyeOpenProbability,
            leftEye: _point(face.landmarks[FaceLandmarkType.leftEye]),
            rightEye: _point(face.landmarks[FaceLandmarkType.rightEye]),
          ),
      ];
    } finally {
      await detector.close();
    }
  }

  /// Variance of the Laplacian over [face], higher when sharper.
  Future<double> measureSharpness(String path, Rect face) async {
    final bytes = await File(path).readAsBytes();
    final box = (face.left, face.top, face.width, face.height);
    return Isolate.run(() => _laplacianVariance(bytes, box));
  }
}

Offset? _point(FaceLandmark? landmark) => landmark == null
    ? null
    : Offset(landmark.position.x.toDouble(), landmark.position.y.toDouble());

(Uint8List, int, int)? _normalize(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  final longest = image.width > image.height ? image.width : image.height;
  if (longest > FaceAnalysisService._maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: FaceAnalysisService._maxSide)
        : img.copyResize(image, height: FaceAnalysisService._maxSide);
  }
  return (
    Uint8List.fromList(img.encodeJpg(image, quality: 95)),
    image.width,
    image.height,
  );
}

double _laplacianVariance(
  Uint8List bytes,
  (double, double, double, double) box,
) {
  final image = img.decodeImage(bytes);
  if (image == null) return 0;
  final x = box.$1.clamp(0, image.width - 1).round();
  final y = box.$2.clamp(0, image.height - 1).round();
  final w = box.$3.round().clamp(1, image.width - x);
  final h = box.$4.round().clamp(1, image.height - y);
  final gray = img.grayscale(
    img.copyResize(
      img.copyCrop(image, x: x, y: y, width: w, height: h),
      width: 256,
    ),
  );

  var sum = 0.0;
  var sumSquares = 0.0;
  var n = 0;
  for (var j = 1; j < gray.height - 1; j++) {
    for (var i = 1; i < gray.width - 1; i++) {
      final v =
          gray.getPixel(i - 1, j).r +
          gray.getPixel(i + 1, j).r +
          gray.getPixel(i, j - 1).r +
          gray.getPixel(i, j + 1).r -
          4 * gray.getPixel(i, j).r;
      sum += v;
      sumSquares += v * v;
      n++;
    }
  }
  if (n == 0) return 0;
  final mean = sum / n;
  return sumSquares / n - mean * mean;
}

final faceAnalysisServiceProvider = Provider<FaceAnalysisService>(
  (ref) => FaceAnalysisService(),
);
