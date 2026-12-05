import 'dart:typed_data';

import 'package:cutout_ai/core/services/sticker_renderer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _cutout() {
  // 40 × 30 transparent image, a 4 × 4 red subject at (10, 10).
  final image = img.Image(width: 40, height: 30, numChannels: 4);
  for (var y = 10; y < 14; y++) {
    for (var x = 10; x < 14; x++) {
      image.setPixelRgba(x, y, 255, 0, 0, 255);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  test('trims to the subject and adds a white outline', () {
    final sticker = img.decodePng(StickerRenderer.render(_cutout()))!;
    // Subject 4 px, outline radius 6 (minimum), padding radius + 2.
    expect(sticker.width, 4 + 2 * 8);
    expect(sticker.height, 4 + 2 * 8);

    final subject = sticker.getPixel(9, 9);
    expect([subject.r, subject.g, subject.b, subject.a], [255, 0, 0, 255]);

    // 3 px left of the subject: inside the outline.
    final outline = sticker.getPixel(5, 9);
    expect([outline.r, outline.g, outline.b, outline.a], [255, 255, 255, 255]);

    // Corner, far from the subject: transparent.
    expect(sticker.getPixel(0, 0).a, 0);
  });

  test('rejects an image without subject', () {
    final empty = img.Image(width: 10, height: 10, numChannels: 4);
    expect(
      () => StickerRenderer.render(Uint8List.fromList(img.encodePng(empty))),
      throwsFormatException,
    );
  });
}
