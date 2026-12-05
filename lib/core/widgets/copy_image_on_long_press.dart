import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/clipboard_image_service.dart';
import 'app_toast.dart';

/// Long press on a cutout copies it to the clipboard. [resolvePath] gives
/// the file to copy (it may composite the chosen background first).
class CopyImageOnLongPress extends StatelessWidget {
  final Future<String?> Function() resolvePath;
  final Widget child;

  const CopyImageOnLongPress({
    super.key,
    required this.resolvePath,
    required this.child,
  });

  static Future<void> copy(
    BuildContext context,
    Future<String?> Function() resolvePath,
  ) async {
    HapticFeedback.mediumImpact();
    try {
      final path = await resolvePath();
      if (path == null) return;
      final systemConfirms = await ClipboardImageService.copyImage(path);
      if (!systemConfirms && context.mounted) {
        AppToast.show(context, message: 'Image copiée');
      }
    } catch (_) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: 'L\'image n\'a pas pu être copiée.',
          kind: ToastKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      onLongPressHint: 'Copier l\'image',
      child: GestureDetector(
        onLongPress: () => copy(context, resolvePath),
        child: child,
      ),
    );
  }
}
