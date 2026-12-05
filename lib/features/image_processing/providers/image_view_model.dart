import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_image.dart';
import '../../../core/models/app_state.dart';
import '../../../core/services/background_removal_service.dart';
import '../../../core/services/file_service.dart';
import '../../../core/services/image_processing_service.dart';
import '../../../core/services/storage_service.dart';

class ImageViewModel extends Notifier<AppState> {
  late final ImageProcessingService _imageProcessingService;
  late final StorageService _storageService;
  late final FileService _fileService;

  @override
  AppState build() {
    _imageProcessingService = ref.watch(imageProcessingServiceProvider);
    _storageService = ref.watch(storageServiceProvider);
    _fileService = ref.watch(fileServiceProvider);

    Future.microtask(() => _initializeApp());

    return AppState.empty;
  }

  Future<void> _initializeApp() async {
    if (state.isInitialized) return;

    try {
      state = state.withLoading;

      final savedImages = await _storageService.loadImages();

      state = state.copyWith(
        images: savedImages,
        isLoading: false,
        isInitialized: true,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Tes créations n\'ont pas pu être chargées.',
        isInitialized: true,
      );
    }
  }

  /// Persists the picked photo, adds it to the creations and removes its
  /// background. Progress and failure are reported through
  /// [AppState.processingStage] and [AppState.failure].
  Future<void> processImage(String imagePath, String imageName) async {
    // Forget the previous image right away, so the processing screen never
    // shows a stale result while the new photo is being copied.
    state = state.copyWith(
      clearCurrentImage: true,
      clearError: true,
      clearProgress: true,
      processingStage: RemovalStage.preparing,
    );

    // `imagePath` comes from the picker's transient cache/temp directory,
    // which the OS can purge at any time. Persist a durable copy first so
    // the original stays displayable for as long as the processed image
    // does (see FileService.persistOriginalImage). This step runs before
    // any AppImage exists in state, so its failure is handled on its own.
    final String persistedOriginalPath;
    try {
      persistedOriginalPath = await _imageProcessingService
          .persistOriginalImage(imagePath, imageName);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        clearProgress: true,
        failure: const ProcessingFailure.failed(),
      );
      return;
    }

    final newImage = AppImage.create(
      originalPath: persistedOriginalPath,
      name: imageName,
    );

    state = state.addImage(newImage);
    await _removeBackground(newImage);
  }

  /// Runs the removal again on the same image, in place.
  Future<void> retryProcessing(String imageId) async {
    final image = state.images.where((img) => img.id == imageId).firstOrNull;
    if (image == null) return;
    state = state.copyWith(currentImage: image);
    await _removeBackground(image);
  }

  Future<void> _removeBackground(AppImage image) async {
    state = state.startProcessing(image.id);

    try {
      final processedPath = await _imageProcessingService.removeBackground(
        image.originalPath,
        onStage: (stage) {
          if (state.currentImage?.id == image.id) {
            state = state.copyWith(processingStage: stage);
          }
        },
      );
      state = state.completeProcessing(image.id, processedPath);
    } on ImageTooLargeException catch (e) {
      state = state.failProcessing(
        image.id,
        ProcessingFailure.tooLarge(e.sizeMB),
      );
    } catch (_) {
      state = state.failProcessing(image.id, const ProcessingFailure.failed());
    }

    try {
      await _storageService.saveImages(state.images);
    } on StorageException {
      // The result is on screen and in memory; it will be persisted with
      // the next successful save.
    }
  }

  Future<void> deleteImage(String imageId) async {
    try {
      final image = state.images.firstWhere((img) => img.id == imageId);
      await _storageService.deleteImage(imageId, state.images);
      state = state.removeImage(imageId);
      await _deleteImageFiles(image);
    } catch (_) {
      state = state.copyWith(
        error: 'La découpe n\'a pas pu être supprimée. Réessaie.',
      );
    }
  }

  Future<void> clearAllImages() async {
    try {
      final images = state.images;
      await _storageService.clearImages();
      state = state.clearAllImages();
      for (final image in images) {
        await _deleteImageFiles(image);
      }
    } catch (_) {
      state = state.copyWith(
        error: 'Les découpes n\'ont pas pu être supprimées. Réessaie.',
      );
    }
  }

  /// Removes the image's files from app storage (copies already saved to the
  /// system gallery are untouched).
  Future<void> _deleteImageFiles(AppImage image) async {
    await _fileService.deleteFile(image.originalPath);
    final processedPath = image.processedPath;
    if (processedPath != null) {
      await _fileService.deleteFile(processedPath);
    }
  }

  Future<void> updateProcessedPath(String imageId, String newPath) async {
    try {
      final image = state.images.firstWhere((img) => img.id == imageId);
      final updated = image.copyWith(processedPath: newPath);
      state = state.updateImage(updated);
      await _storageService.saveImages(state.images);
    } catch (_) {
      state = state.copyWith(error: 'La découpe n\'a pas pu être mise à jour.');
    }
  }

  void clearError() {
    state = state.withoutError;
  }
}

final imageViewModelProvider = NotifierProvider<ImageViewModel, AppState>(() {
  return ImageViewModel();
});

final completedImagesProvider = Provider<List<AppImage>>((ref) {
  final state = ref.watch(imageViewModelProvider);
  return state.images.where((img) => img.status.isCompleted).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});

final imageStatsProvider = Provider<ImageStats>((ref) {
  final state = ref.watch(imageViewModelProvider);

  return ImageStats(
    total: state.images.length,
    completed: state.completedImages,
    processing: state.processingImages,
    failed: state.failedImages,
  );
});

final isLoadingProvider = Provider<bool>((ref) {
  final state = ref.watch(imageViewModelProvider);
  return state.isLoading;
});

final errorProvider = Provider<String?>((ref) {
  final state = ref.watch(imageViewModelProvider);
  return state.error;
});

final currentImageProvider = Provider<AppImage?>((ref) {
  final state = ref.watch(imageViewModelProvider);
  return state.currentImage;
});
