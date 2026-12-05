import 'package:flutter/services.dart';

/// Copies an image file (PNG, transparency kept) to the system clipboard,
/// so it can be pasted in a chat or another app. Native side in
/// `MainActivity.kt` (FileProvider URI) and `AppDelegate.swift`.
class ClipboardImageService {
  ClipboardImageService._();

  static const _channel = MethodChannel('cutout_ai/clipboard');

  /// Returns true when the system shows its own "copied" confirmation
  /// (Android 13+), in which case the app should not add one.
  static Future<bool> copyImage(String path) async {
    final systemConfirms = await _channel.invokeMethod<bool>('copyImage', {
      'path': path,
    });
    return systemConfirms ?? false;
  }
}
