import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Turns a transparent cutout into a die-cut sticker: trimmed to the
/// subject, a smooth white outline around it, transparent elsewhere.
///
/// Pure and synchronous: run it inside `Isolate.run`.
class StickerRenderer {
  StickerRenderer._();

  /// Longest side of the sticker (also fits messaging sticker sizes).
  static const maxSide = 1024;

  /// Outline thickness relative to the subject's longest side.
  static const outlineRatio = 0.035;

  static const _opaque = 128;

  /// Throws [FormatException] if [png] can't be decoded or is empty.
  static Uint8List render(Uint8List png) {
    final decoded = img.decodeImage(png);
    if (decoded == null) throw const FormatException('Image illisible');
    var source = decoded.convert(numChannels: 4);

    final bounds = _opaqueBounds(source);
    if (bounds == null) throw const FormatException('Aucun sujet');
    source = img.copyCrop(
      source,
      x: bounds.$1,
      y: bounds.$2,
      width: bounds.$3,
      height: bounds.$4,
    );
    final longest = math.max(source.width, source.height);
    if (longest > maxSide) {
      source = source.width >= source.height
          ? img.copyResize(source, width: maxSide)
          : img.copyResize(source, height: maxSide);
    }

    final radius = math.max(
      6,
      (outlineRatio * math.max(source.width, source.height)).round(),
    );
    final pad = radius + 2;
    final width = source.width + 2 * pad;
    final height = source.height + 2 * pad;

    // Squared distance from every pixel to the nearest opaque one.
    final distance = Float64List(width * height)
      ..fillRange(0, width * height, _inf);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        if (source.getPixel(x, y).a >= _opaque) {
          distance[(y + pad) * width + x + pad] = 0;
        }
      }
    }
    _distanceTransform(distance, width, height);

    final out = img.Image(width: width, height: height, numChannels: 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        // White outline, anti-aliased on its outer edge.
        final d = math.sqrt(distance[y * width + x]);
        final outline = (radius + 0.5 - d).clamp(0.0, 1.0);
        var r = 255.0, g = 255.0, b = 255.0, a = outline;

        final sx = x - pad, sy = y - pad;
        if (sx >= 0 && sy >= 0 && sx < source.width && sy < source.height) {
          final p = source.getPixel(sx, sy);
          final pa = p.a / 255;
          // Subject over the outline ("over" compositing).
          final outA = pa + a * (1 - pa);
          if (outA > 0) {
            r = (p.r * pa + 255 * a * (1 - pa)) / outA;
            g = (p.g * pa + 255 * a * (1 - pa)) / outA;
            b = (p.b * pa + 255 * a * (1 - pa)) / outA;
          }
          a = outA;
        }
        out.setPixelRgba(
          x,
          y,
          r.round(),
          g.round(),
          b.round(),
          (a * 255).round(),
        );
      }
    }
    return Uint8List.fromList(img.encodePng(out));
  }

  static const _inf = 1e20;

  /// (x, y, width, height) of the pixels with some opacity, or null.
  static (int, int, int, int)? _opaqueBounds(img.Image image) {
    var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (image.getPixel(x, y).a >= _opaque) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < 0) return null;
    return (minX, minY, maxX - minX + 1, maxY - minY + 1);
  }

  /// Exact squared Euclidean distance transform (Felzenszwalb &
  /// Huttenlocher), in place: columns then rows.
  static void _distanceTransform(Float64List grid, int width, int height) {
    final n = math.max(width, height);
    final f = Float64List(n);
    final d = Float64List(n);
    final v = Int32List(n);
    final z = Float64List(n + 1);

    void pass(int length) {
      var k = 0;
      v[0] = 0;
      z[0] = -_inf;
      z[1] = _inf;
      for (var q = 1; q < length; q++) {
        var s = ((f[q] + q * q) - (f[v[k]] + v[k] * v[k])) / (2 * q - 2 * v[k]);
        while (s <= z[k]) {
          k--;
          s = ((f[q] + q * q) - (f[v[k]] + v[k] * v[k])) / (2 * q - 2 * v[k]);
        }
        k++;
        v[k] = q;
        z[k] = s;
        z[k + 1] = _inf;
      }
      k = 0;
      for (var q = 0; q < length; q++) {
        while (z[k + 1] < q) {
          k++;
        }
        d[q] = (q - v[k]) * (q - v[k]) + f[v[k]];
      }
    }

    for (var x = 0; x < width; x++) {
      for (var y = 0; y < height; y++) {
        f[y] = grid[y * width + x];
      }
      pass(height);
      for (var y = 0; y < height; y++) {
        grid[y * width + x] = d[y];
      }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        f[x] = grid[y * width + x];
      }
      pass(width);
      for (var x = 0; x < width; x++) {
        grid[y * width + x] = d[x];
      }
    }
  }
}
