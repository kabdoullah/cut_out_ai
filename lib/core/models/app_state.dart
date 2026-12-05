import 'package:equatable/equatable.dart';
import '../services/background_removal_service.dart';
import 'app_image.dart';

enum ProcessingFailureKind { tooLarge, failed }

/// Why the last background removal failed, in terms the UI can explain —
/// never a raw technical message.
class ProcessingFailure extends Equatable {
  final ProcessingFailureKind kind;

  /// Size of the rejected photo, for [ProcessingFailureKind.tooLarge].
  final double? sizeMB;

  const ProcessingFailure.tooLarge(double this.sizeMB)
    : kind = ProcessingFailureKind.tooLarge;

  const ProcessingFailure.failed()
    : kind = ProcessingFailureKind.failed,
      sizeMB = null;

  @override
  List<Object?> get props => [kind, sizeMB];
}

// État global de l'application
class AppState extends Equatable {
  final List<AppImage> images; // Toutes les images de l'utilisateur
  final bool isLoading; // État de chargement global
  final String? error; // Message d'erreur actuel
  final AppImage? currentImage; // Image en cours de traitement
  final bool isInitialized; // App initialisée ?

  /// Stage of the removal running on [currentImage].
  final RemovalStage? processingStage;

  /// Why [currentImage] failed, when it did.
  final ProcessingFailure? failure;

  const AppState({
    this.images = const [],
    this.isLoading = false,
    this.error,
    this.currentImage,
    this.isInitialized = false,
    this.processingStage,
    this.failure,
  });

  // Méthode copyWith pour créer un nouvel état
  AppState copyWith({
    List<AppImage>? images,
    bool? isLoading,
    String? error,
    AppImage? currentImage,
    bool? isInitialized,
    RemovalStage? processingStage,
    ProcessingFailure? failure,
    bool clearError = false, // Pour effacer l'erreur
    bool clearCurrentImage = false, // Pour effacer l'image courante
    bool clearProgress = false, // Efface l'étape et l'échec en cours
  }) {
    return AppState(
      images: images ?? this.images,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      currentImage: clearCurrentImage
          ? null
          : (currentImage ?? this.currentImage),
      isInitialized: isInitialized ?? this.isInitialized,
      processingStage: clearProgress
          ? processingStage
          : (processingStage ?? this.processingStage),
      failure: clearProgress ? failure : (failure ?? this.failure),
    );
  }

  // État initial vide
  static const empty = AppState();

  // États prédéfinis utiles
  AppState get withLoading => copyWith(isLoading: true, clearError: true);

  AppState get withoutError => copyWith(clearError: true);

  @override
  List<Object?> get props => [
    images,
    isLoading,
    error,
    currentImage,
    isInitialized,
    processingStage,
    failure,
  ];

  // Statistiques rapides
  int get completedImages =>
      images.where((img) => img.status.isCompleted).length;

  int get processingImages =>
      images.where((img) => img.status.isProcessing).length;

  int get failedImages => images.where((img) => img.status.isFailed).length;
}

// Extensions pour des opérations courantes sur AppState
extension AppStateExtensions on AppState {
  // Ajouter une nouvelle image
  AppState addImage(AppImage image) {
    return copyWith(images: [...images, image], currentImage: image);
  }

  // Mettre à jour une image existante
  AppState updateImage(AppImage updatedImage) {
    final updatedImages = images.map((img) {
      return img.id == updatedImage.id ? updatedImage : img;
    }).toList();

    return copyWith(
      images: updatedImages,
      currentImage: currentImage?.id == updatedImage.id
          ? updatedImage
          : currentImage,
    );
  }

  // Supprimer une image
  AppState removeImage(String imageId) {
    final updatedImages = images.where((img) => img.id != imageId).toList();

    return copyWith(
      images: updatedImages,
      currentImage: currentImage?.id == imageId ? null : currentImage,
      clearCurrentImage: currentImage?.id == imageId,
    );
  }

  // Marquer une image comme en cours de traitement
  AppState startProcessing(String imageId) {
    final image = images.firstWhere((img) => img.id == imageId);
    final processingImage = image.copyWith(status: AppImageStatus.processing);

    return updateImage(processingImage).copyWith(
      isLoading: true,
      clearError: true,
      clearProgress: true,
      processingStage: RemovalStage.preparing,
    );
  }

  // Marquer une image comme terminée avec succès
  AppState completeProcessing(String imageId, String processedPath) {
    final image = images.firstWhere((img) => img.id == imageId);
    final completedImage = image.copyWith(
      status: AppImageStatus.completed,
      processedPath: processedPath,
    );

    return updateImage(
      completedImage,
    ).copyWith(isLoading: false, clearError: true, clearProgress: true);
  }

  // Marquer une image comme échouée. L'échec est expliqué par l'écran de
  // détourage, pas par le message d'erreur global.
  AppState failProcessing(String imageId, ProcessingFailure failure) {
    final image = images.firstWhere((img) => img.id == imageId);
    final failedImage = image.copyWith(status: AppImageStatus.failed);

    return updateImage(
      failedImage,
    ).copyWith(isLoading: false, clearProgress: true, failure: failure);
  }

  // Effacer toutes les images
  AppState clearAllImages() {
    return copyWith(images: [], clearCurrentImage: true, clearError: true);
  }
}
