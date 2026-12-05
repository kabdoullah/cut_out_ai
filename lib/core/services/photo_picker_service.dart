import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'permission_service.dart';

enum PickOutcome { picked, cancelled, cameraDenied }

/// Result of asking the user for a photo.
class PickedPhoto {
  final PickOutcome outcome;
  final String? path;

  const PickedPhoto._(this.outcome, [this.path]);

  const PickedPhoto.picked(String path) : this._(PickOutcome.picked, path);
  static const cancelled = PickedPhoto._(PickOutcome.cancelled);
  static const cameraDenied = PickedPhoto._(PickOutcome.cameraDenied);
}

/// Takes or chooses one photo. The gallery goes through the system photo
/// picker, which needs no media permission; only the camera is asked for.
class PhotoPickerService {
  PhotoPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PickedPhoto> pick(
    ImageSource source, {
    CameraDevice preferredCamera = CameraDevice.rear,
  }) async {
    if (source == ImageSource.camera &&
        !await PermissionService.requestCameraPermission()) {
      return PickedPhoto.cameraDenied;
    }
    final file = await _picker.pickImage(
      source: source,
      preferredCameraDevice: preferredCamera,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    return file == null ? PickedPhoto.cancelled : PickedPhoto.picked(file.path);
  }
}

final photoPickerServiceProvider = Provider<PhotoPickerService>(
  (ref) => PhotoPickerService(),
);
