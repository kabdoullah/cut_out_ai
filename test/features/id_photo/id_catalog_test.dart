import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:cutout_ai/features/id_photo/models/id_catalog.dart';
import 'package:cutout_ai/features/id_photo/services/id_photo_composer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late IdCatalog catalog;

  setUpAll(() {
    final json = File('assets/id_photo/catalog.json').readAsStringSync();
    catalog = IdCatalog.fromJson(jsonDecode(json) as Map<String, dynamic>);
  });

  test('the shipped catalog parses, sorted by French name', () {
    expect(catalog.countries.first.name, 'Algérie');
    expect(catalog.popular.map((c) => c.code), ['CI', 'SN', 'CM', 'ML']);
    expect(catalog.country('GA')!.documents, isEmpty);
  });

  test('search ignores case and accents', () {
    expect(catalog.search('cote').map((c) => c.code), ['CI']);
    expect(catalog.search('ÉTATS').map((c) => c.code), ['US']);
    expect(catalog.search('zzz'), isEmpty);
    expect(catalog.search('  '), hasLength(catalog.countries.length));
  });

  test('documents resolve their format, versions included', () {
    final france = catalog.country('FR')!.document('passport')!;
    expect(france.format!.keepBackground, isTrue);
    expect(france.format!.pixelWidth, 413);
    expect(france.format!.pixelHeight, 531);
    expect(france.format!.dimensionsDetail, '35 × 45 mm, 300 dpi');

    final visa = catalog.country('US')!.document('visa')!;
    expect(visa.sizeLabel, '2 versions');
    expect(visa.formatFor(null), isNull);
    final online = visa.formatFor('online')!;
    expect(online.isDigital, isTrue);
    expect(online.dimensionsDetail, '600 × 600 px, carré');
  });

  test('framing keeps the requested head ratio and aspect', () {
    final format = catalog.country('CI')!.document('passport')!.format!;
    const face = Rect.fromLTWH(400, 500, 400, 500);
    final crop = idCropRect(face: face, format: format);

    expect(crop.width / crop.height, closeTo(413 / 531, 1e-9));
    expect(500 * 1.3 / crop.height, closeTo(format.headRatio, 1e-9));
    expect(crop.center.dx, face.center.dx);
    // Chin above the bottom edge, crown below the top margin.
    expect(crop.bottom, greaterThan(face.bottom));
    expect(
      face.bottom - 500 * 1.3 - crop.top,
      closeTo(format.crownRatio * crop.height, 1e-9),
    );
  });
}
