import 'dart:typed_data';

import 'package:cutout_ai/core/services/file_service.dart';
import 'package:cutout_ai/core/services/image_processing_service.dart';
import 'package:cutout_ai/features/result/providers/result_view_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFileService extends FileService {
  final calls = <String>[];

  @override
  Future<Uint8List> applyBackgroundColor(String path, Color color) async {
    calls.add('color:$path');
    return Uint8List.fromList([1]);
  }

  @override
  Future<Uint8List> applyBackgroundImage(String path, Uint8List bg) async {
    calls.add('image:$path');
    return Uint8List.fromList([2]);
  }

  @override
  Future<String> saveTempImage(Uint8List imageData, String prefix) async {
    calls.add('temp:$prefix:${imageData.first}');
    return '/tmp/$prefix.png';
  }
}

void main() {
  const ResultArgs args = (processedPath: '/docs/processed.png', imageId: '1');
  late _FakeFileService fileService;
  late ProviderContainer container;

  ResultViewModel viewModel() =>
      container.read(resultViewModelProvider(args).notifier);
  ResultState state() => container.read(resultViewModelProvider(args));

  setUp(() {
    fileService = _FakeFileService();
    container = ProviderContainer.test(
      overrides: [fileServiceProvider.overrideWithValue(fileService)],
    );
    // Keep the auto-dispose provider alive for the duration of the test.
    container.listen(resultViewModelProvider(args), (_, _) {});
  });

  test('starts with no background', () {
    expect(state().hasBackground, isFalse);
  });

  test('color and image backgrounds are mutually exclusive', () {
    final bytes = Uint8List.fromList([9]);

    viewModel().selectBackgroundImage(bytes);
    viewModel().selectBackgroundColor(Colors.red);
    expect(state().backgroundColor, Colors.red);
    expect(state().backgroundImageBytes, isNull);

    viewModel().selectBackgroundImage(bytes);
    expect(state().backgroundImageBytes, bytes);
    expect(state().backgroundColor, isNull);
  });

  test('deselecting clears the background', () {
    viewModel().selectBackgroundColor(Colors.red);
    viewModel().selectBackgroundColor(null);
    expect(state().hasBackground, isFalse);
  });

  group('prepareShareFile', () {
    test('shares the processed image as-is without a background', () async {
      expect(await viewModel().prepareShareFile(), args.processedPath);
      expect(fileService.calls, isEmpty);
    });

    test('composites a color background into a temp file', () async {
      viewModel().selectBackgroundColor(Colors.blue);

      expect(await viewModel().prepareShareFile(), '/tmp/cutout_share.png');
      expect(fileService.calls, [
        'color:${args.processedPath}',
        'temp:cutout_share:1',
      ]);
    });

    test('composites an image background into a temp file', () async {
      viewModel().selectBackgroundImage(Uint8List.fromList([9]));

      await viewModel().prepareShareFile();
      expect(fileService.calls, [
        'image:${args.processedPath}',
        'temp:cutout_share:2',
      ]);
    });
  });

  test('"Aucune" keeps the picked image so it can be selected again', () {
    final bytes = Uint8List.fromList([7]);
    viewModel().selectBackgroundImage(bytes);
    viewModel().selectBackgroundImage(null);
    expect(state().backgroundImageBytes, isNull);
    expect(state().pickedImageBytes, bytes);

    viewModel().selectBackgroundColor(Colors.blue);
    expect(state().pickedImageBytes, bytes);
  });

  test('changing the background brings "Enregistrer" back', () {
    container.read(resultViewModelProvider(args).notifier).state =
        const ResultState(isSaved: true);
    viewModel().selectBackgroundColor(Colors.white);
    expect(state().isSaved, isFalse);
  });
}
