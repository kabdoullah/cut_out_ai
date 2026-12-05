import 'package:cutout_ai/core/models/app_image.dart';
import 'package:cutout_ai/features/gallery/models/creation_sections.dart';
import 'package:flutter_test/flutter_test.dart';

AppImage _at(String id, DateTime createdAt) => AppImage(
  id: id,
  originalPath: '/o/$id.jpg',
  processedPath: '/p/$id.png',
  createdAt: createdAt,
  name: id,
  status: AppImageStatus.completed,
);

void main() {
  final now = DateTime(2026, 12, 4, 15, 30);

  test('groups by today, the 6 days before, and older', () {
    final sections = groupCreationsByDate([
      _at('a', DateTime(2026, 12, 4, 0, 5)),
      _at('b', DateTime(2026, 12, 3, 23, 59)),
      _at('c', DateTime(2026, 11, 28, 9)),
      _at('d', DateTime(2026, 11, 27, 23)),
    ], now);

    expect(sections.map((s) => s.title), [
      'Aujourd\'hui',
      'Cette semaine',
      'Plus ancien',
    ]);
    expect(sections[0].images.map((i) => i.id), ['a']);
    expect(sections[1].images.map((i) => i.id), ['b', 'c']);
    expect(sections[2].images.map((i) => i.id), ['d']);
  });

  test('leaves empty groups out', () {
    final sections = groupCreationsByDate([
      _at('a', DateTime(2025, 1, 1)),
    ], now);
    expect(sections.map((s) => s.title), ['Plus ancien']);
  });

  test('formats dates in French', () {
    expect(formatCreationDate(DateTime(2026, 12, 4)), '4 déc. 2026');
    expect(formatCreationDate(DateTime(2026, 8, 15)), '15 août 2026');
  });
}
