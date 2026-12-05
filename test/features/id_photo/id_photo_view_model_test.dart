import 'package:cutout_ai/features/id_photo/providers/id_photo_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restart goes back to the country with the last choices kept', () async {
    final container = ProviderContainer.test();
    container.listen(idPhotoViewModelProvider, (_, _) {});
    final viewModel = container.read(idPhotoViewModelProvider.notifier);

    viewModel.start();
    viewModel.selectCountry('US');
    viewModel.selectDocument('visa');
    viewModel.selectVariant('online');
    viewModel.goTo(IdStep.export);

    await viewModel.restart();
    final state = container.read(idPhotoViewModelProvider);
    expect(state.step, IdStep.country);
    expect(state.countryCode, 'US');
    expect(state.documentId, 'visa');
    expect(state.variantId, 'online');
    expect(state.photo, isNull);
    expect(state.verdict, isNull);
  });
}
