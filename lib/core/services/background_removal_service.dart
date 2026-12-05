import 'dart:typed_data';

/// Real stages of a background removal, reported as they start so the UI
/// can show actual progress instead of an invented percentage.
enum RemovalStage {
  /// Reading the photo and checking its size.
  preparing,

  /// On-device model inference.
  removing,

  /// Encoding the transparent PNG.
  encoding,
}

abstract class BackgroundRemovalService {
  Future<Uint8List> removeBackground(
    String imagePath, {
    void Function(RemovalStage stage)? onStage,
  });
}

class BackgroundRemovalException implements Exception {
  final String message;
  const BackgroundRemovalException(this.message);

  @override
  String toString() => message;
}

/// The photo is over the size limit (`AppConfig.maxImageSizeMB`).
class ImageTooLargeException extends BackgroundRemovalException {
  final double sizeMB;

  const ImageTooLargeException(this.sizeMB) : super('Image trop volumineuse');
}
