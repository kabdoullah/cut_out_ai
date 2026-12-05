import 'package:cutout_ai/features/id_photo/models/id_catalog.dart';
import 'package:cutout_ai/features/id_photo/widgets/id_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final vertical in [true, false]) {
    testWidgets('bands fill the flag (vertical: $vertical)', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: FlagSwatch(
              flag: IdFlag(
                vertical: vertical,
                colors: const [Colors.red, Colors.white, Colors.blue],
              ),
            ),
          ),
        ),
      );
      final bands = tester.renderObjectList<RenderBox>(find.byType(ColoredBox));
      expect(bands, hasLength(3));
      for (final band in bands) {
        expect(band.size.width, greaterThan(0));
        expect(band.size.height, greaterThan(0));
      }
    });
  }
}
