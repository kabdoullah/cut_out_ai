import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/router/app_router.dart';
import '../../core/services/photo_picker_service.dart';
import '../../core/widgets/app_toast.dart';
import 'providers/image_view_model.dart';
import 'widgets/camera_denied_sheet.dart';

/// "Choisir une photo" / "Prendre une photo": asks for a photo, then opens
/// the processing screen while its background is removed.
///
/// With [replace], the processing screen replaces the current route (used
/// from the processing and result screens to start over).
Future<void> startCutout(
  BuildContext context,
  WidgetRef ref,
  ImageSource source, {
  bool replace = false,
}) async {
  HapticFeedback.lightImpact();
  final PickedPhoto picked;
  try {
    picked = await ref.read(photoPickerServiceProvider).pick(source);
  } catch (_) {
    if (context.mounted) {
      AppToast.show(
        context,
        message: 'Cette photo n\'a pas pu être ouverte. Essaie avec une autre.',
        kind: ToastKind.error,
      );
    }
    return;
  }
  if (!context.mounted) return;

  switch (picked.outcome) {
    case PickOutcome.cancelled:
      return;
    case PickOutcome.cameraDenied:
      await showCameraDeniedSheet(
        context,
        onPickFromGallery: (sheetContext) =>
            startCutout(context, ref, ImageSource.gallery, replace: replace),
      );
    case PickOutcome.picked:
      final path = picked.path!;
      final name = 'CutOut_${DateTime.now().millisecondsSinceEpoch}';
      unawaited(
        ref.read(imageViewModelProvider.notifier).processImage(path, name),
      );
      if (replace) {
        context.replaceWithProcessing(path);
      } else {
        context.pushToProcessing(path);
      }
  }
}
