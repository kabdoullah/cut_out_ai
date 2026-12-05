import 'package:cutout_ai/core/models/app_image.dart';
import 'package:cutout_ai/core/services/file_service.dart';
import 'package:cutout_ai/core/services/image_processing_service.dart';
import 'package:cutout_ai/core/services/storage_service.dart';
import 'package:cutout_ai/features/image_processing/providers/image_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService(this.images);

  final List<AppImage> images;
  var cleared = false;

  @override
  Future<List<AppImage>> loadImages() async => images;

  @override
  Future<void> clearImages() async => cleared = true;
}

class _FakeFileService extends FileService {
  final deleted = <String>[];

  @override
  Future<void> deleteFile(String path) async => deleted.add(path);
}

void main() {
  test('clearAllImages empties state, storage and app files', () async {
    final images = [
      AppImage(
        id: '1',
        originalPath: '/docs/original_1.jpg',
        processedPath: '/docs/processed_1.png',
        createdAt: DateTime(2026),
        name: 'a',
        status: AppImageStatus.completed,
      ),
      AppImage(
        id: '2',
        originalPath: '/docs/original_2.jpg',
        createdAt: DateTime(2026),
        name: 'b',
        status: AppImageStatus.failed,
      ),
    ];
    final storage = _FakeStorageService(images);
    final files = _FakeFileService();
    final container = ProviderContainer.test(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        fileServiceProvider.overrideWithValue(files),
      ],
    );

    container.read(imageViewModelProvider);
    await Future<void>.delayed(Duration.zero); // let the initial load run
    expect(container.read(imageViewModelProvider).images, hasLength(2));

    await container.read(imageViewModelProvider.notifier).clearAllImages();

    expect(container.read(imageViewModelProvider).images, isEmpty);
    expect(storage.cleared, isTrue);
    expect(
      files.deleted,
      unorderedEquals([
        '/docs/original_1.jpg',
        '/docs/processed_1.png',
        '/docs/original_2.jpg',
      ]),
    );
  });
}
