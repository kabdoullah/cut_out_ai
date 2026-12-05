import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/background_removal_service.dart';
import '../../../core/services/local_ml_background_removal_service.dart';
import '../models/face_check.dart';
import '../models/id_catalog.dart';

/// The final ID photo at its exact pixel size.
class ComposedIdPhoto {
  final Uint8List png;

  /// The framing had to extend past the photo's edges (face too close to
  /// an edge, or a strong rotation): the position deserves a look.
  final bool extendedPastEdges;

  /// Relative luminance (0–1) of the kept original background, measured in
  /// the top corners. Null when the background was replaced.
  final double? backgroundLuminance;

  const ComposedIdPhoto({
    required this.png,
    required this.extendedPastEdges,
    this.backgroundLuminance,
  });

  /// Below this, a kept background is too dark for an ID photo.
  static const minBackgroundLuminance = 0.5;

  bool get backgroundTooDark =>
      (backgroundLuminance ?? 1) < minBackgroundLuminance;
}

/// The person, ready to be framed: the cutout (transparent background) or,
/// when retouching is forbidden, the photo as is. Costly to make (ONNX),
/// so it is made once and re-framed as often as needed.
class IdSubject {
  final Uint8List bytes;
  final bool keepsBackground;

  const IdSubject(this.bytes, {required this.keepsBackground});
}

/// Where the photo is cut, in source pixels, before any rotation.
Rect idCropRect({required Rect face, required IdFormat format}) {
  // ML Kit's box runs roughly from the forehead to the chin; the full head
  // (hair included) is about a third taller.
  final headHeight = face.height * 1.3;
  final cropHeight = headHeight / format.headRatio;
  final cropWidth = cropHeight * format.pixelWidth / format.pixelHeight;
  final crown = face.bottom - headHeight;
  final top = crown - format.crownRatio * cropHeight;
  return Rect.fromLTWH(
    face.center.dx - cropWidth / 2,
    top,
    cropWidth,
    cropHeight,
  );
}

/// Frames the face to the document's rules and puts it on the chosen
/// background — or keeps the original one when retouching is forbidden.
class IdPhotoComposer {
  final BackgroundRemovalService _remover;

  IdPhotoComposer(this._remover);

  Future<IdSubject> prepareSubject({
    required String photoPath,
    required bool keepBackground,
  }) async {
    if (keepBackground) {
      return IdSubject(
        await File(photoPath).readAsBytes(),
        keepsBackground: true,
      );
    }
    // Inference stays on the main isolate (see LocalMlBackgroundRemovalService).
    return IdSubject(
      await _remover.removeBackground(photoPath),
      keepsBackground: false,
    );
  }

  /// Renders the photo: rotated by [angleDegrees] around the face (to level
  /// it), cropped, on [background] (ignored when the subject keeps its own).
  Future<ComposedIdPhoto> render({
    required IdSubject subject,
    required DetectedFace face,
    required IdFormat format,
    required double angleDegrees,
    required Color background,
  }) {
    final crop = idCropRect(face: face.box, format: format);
    final request = IdRenderRequest(
      source: subject.bytes,
      crop: (crop.left, crop.top, crop.width, crop.height),
      center: (face.box.center.dx, face.box.center.dy),
      angleDegrees: angleDegrees,
      width: format.pixelWidth,
      height: format.pixelHeight,
      background: subject.keepsBackground ? null : background.toARGB32(),
    );
    return Isolate.run(() => renderIdPhoto(request));
  }
}

class IdRenderRequest {
  final Uint8List source;

  /// (left, top, width, height) in source pixels, before rotation.
  final (double, double, double, double) crop;

  /// Rotation center (the face), in source pixels.
  final (double, double) center;
  final double angleDegrees;
  final int width;
  final int height;

  /// ARGB to paint behind the cutout; null keeps the photo's background.
  final int? background;

  const IdRenderRequest({
    required this.source,
    required this.crop,
    required this.center,
    required this.angleDegrees,
    required this.width,
    required this.height,
    required this.background,
  });
}

/// Pure and synchronous: run it inside `Isolate.run`.
ComposedIdPhoto renderIdPhoto(IdRenderRequest r) {
  final decoded = img.decodeImage(r.source);
  if (decoded == null) throw const FormatException('Image illisible');
  var src = decoded.convert(numChannels: 4);
  final (cl, ct, cw, ch) = r.crop;
  var (cx, cy) = r.center;
  final keep = r.background == null;
  final fill = keep ? _borderAverage(src) : _rgb(r.background!);

  // Work at the output scale: resample once with a good filter, then map
  // each output pixel back with a bilinear lookup.
  var scale = r.height / ch;
  var left = cl, top = ct;
  if (scale < 1) {
    src = img.copyResize(
      src,
      width: math.max(1, (src.width * scale).round()),
      height: math.max(1, (src.height * scale).round()),
      interpolation: img.Interpolation.average,
    );
    final sx = src.width / decoded.width, sy = src.height / decoded.height;
    left *= sx;
    top *= sy;
    cx *= sx;
    cy *= sy;
    scale = 1;
  } else {
    left *= scale;
    top *= scale;
    cx *= scale;
    cy *= scale;
  }

  final angle = r.angleDegrees * math.pi / 180;
  final cos = math.cos(angle), sin = math.sin(angle);
  final out = img.Image(width: r.width, height: r.height, numChannels: 3);
  var outside = 0;

  for (var v = 0; v < r.height; v++) {
    for (var u = 0; u < r.width; u++) {
      // Output pixel → leveled point → source point (rotation about face).
      final px = left + u + 0.5 - cx, py = top + v + 0.5 - cy;
      final x = (cx + cos * px - sin * py) / scale - 0.5;
      final y = (cy + sin * px + cos * py) / scale - 0.5;
      final sample = _bilinear(src, x, y);
      if (sample == null) {
        outside++;
        out.setPixelRgb(u, v, fill.$1, fill.$2, fill.$3);
        continue;
      }
      final a = sample.$4 / 255;
      out.setPixelRgb(
        u,
        v,
        (sample.$1 * a + fill.$1 * (1 - a)).round(),
        (sample.$2 * a + fill.$2 * (1 - a)).round(),
        (sample.$3 * a + fill.$3 * (1 - a)).round(),
      );
    }
  }

  return ComposedIdPhoto(
    png: Uint8List.fromList(img.encodePng(out)),
    extendedPastEdges: outside > 0.03 * r.width * r.height,
    backgroundLuminance: keep ? _cornerLuminance(out) : null,
  );
}

/// RGBA at a fractional position, or null outside the image.
(double, double, double, double)? _bilinear(
  img.Image image,
  double x,
  double y,
) {
  if (x < -0.5 || y < -0.5 || x > image.width - 0.5 || y > image.height - 0.5) {
    return null;
  }
  final x0 = x.floor().clamp(0, image.width - 1);
  final y0 = y.floor().clamp(0, image.height - 1);
  final x1 = math.min(x0 + 1, image.width - 1);
  final y1 = math.min(y0 + 1, image.height - 1);
  final fx = (x - x0).clamp(0.0, 1.0), fy = (y - y0).clamp(0.0, 1.0);
  final p00 = image.getPixel(x0, y0), p10 = image.getPixel(x1, y0);
  final p01 = image.getPixel(x0, y1), p11 = image.getPixel(x1, y1);
  double mix(num a, num b, num c, num d) =>
      (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
  // Premultiplied, so transparent pixels don't bleed their color.
  final a = mix(p00.a, p10.a, p01.a, p11.a);
  if (a <= 0) return (0, 0, 0, 0);
  double ch(num c00, num c10, num c01, num c11) =>
      mix(c00 * p00.a, c10 * p10.a, c01 * p01.a, c11 * p11.a) / a;
  return (
    ch(p00.r, p10.r, p01.r, p11.r),
    ch(p00.g, p10.g, p01.g, p11.g),
    ch(p00.b, p10.b, p01.b, p11.b),
    a,
  );
}

(int, int, int) _rgb(int argb) =>
    ((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);

/// Average color of the photo's outer band, to extend a kept background.
(int, int, int) _borderAverage(img.Image image) {
  var r = 0.0, g = 0.0, b = 0.0, n = 0;
  final band = math.max(1, (image.width * 0.03).round());
  for (var y = 0; y < image.height; y += 4) {
    for (var x = 0; x < image.width; x += 4) {
      if (x >= band && x < image.width - band && y >= band) continue;
      final p = image.getPixel(x, y);
      r += p.r;
      g += p.g;
      b += p.b;
      n++;
    }
  }
  if (n == 0) return (229, 231, 235);
  return ((r / n).round(), (g / n).round(), (b / n).round());
}

/// Mean relative luminance of the two top corners (15 % squares), where
/// the background shows on a well-framed portrait.
double _cornerLuminance(img.Image image) {
  final size = math.max(1, (image.width * 0.15).round());
  var sum = 0.0;
  var n = 0;
  for (final x0 in [0, image.width - size]) {
    for (var y = 0; y < size; y++) {
      for (var x = x0; x < x0 + size; x++) {
        final p = image.getPixel(x, y);
        sum += (0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b) / 255;
        n++;
      }
    }
  }
  return n == 0 ? 1 : sum / n;
}

final idPhotoComposerProvider = Provider<IdPhotoComposer>(
  (ref) => IdPhotoComposer(LocalMlBackgroundRemovalService()),
);
