import 'package:cutout_ai/features/id_photo/models/id_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A4 portrait fits 5 × 5 photos of 35 × 45 mm', () {
    final layout = SheetLayout(
      paper: IdPaper.a4,
      landscape: false,
      photoWidth: 35,
      photoHeight: 45,
    );
    // (210 - 20 + 4) / 39 = 4.97 → 4 columns; (297 - 20 + 4) / 49 = 5.7 → 5 rows
    expect(layout.columns, 4);
    expect(layout.rows, 5);
    expect(layout.capacity, 20);
  });

  test('landscape swaps the page', () {
    final layout = SheetLayout(
      paper: IdPaper.a4,
      landscape: true,
      photoWidth: 35,
      photoHeight: 45,
    );
    expect(layout.pageWidth, 297);
    expect(layout.columns, 7);
    expect(layout.rows, 3);
  });

  test('columns are centered, rows start at the margin', () {
    final layout = SheetLayout(
      paper: IdPaper.a4,
      landscape: false,
      photoWidth: 35,
      photoHeight: 45,
    );
    final slots = layout.slots(5);
    final used = 4 * 35 + 3 * SheetLayout.gap;
    expect(slots.first.left, closeTo((210 - used) / 2, 1e-9));
    expect(slots.first.top, SheetLayout.margin);
    expect(slots[4].top, SheetLayout.margin + 45 + SheetLayout.gap);
    expect(slots[4].left, slots.first.left);
  });

  test('count is clamped to the page capacity', () {
    final layout = SheetLayout(
      paper: IdPaper.a5,
      landscape: false,
      photoWidth: 51,
      photoHeight: 51,
    );
    expect(layout.slots(999), hasLength(layout.capacity));
    expect(layout.slots(0), hasLength(1));
  });
}
