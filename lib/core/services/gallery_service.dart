import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';

class GalleryService {
  // Sauvegarder une image dans la galerie système
  static Future<bool> saveImageToGallery(
    String imagePath, {
    String? albumName,
  }) async {
    try {
      // 1. Vérifier les permissions
      await _ensureGalleryAccess();

      // 2. Vérifier que le fichier existe
      final file = File(imagePath);
      if (!file.existsSync()) {
        throw GalleryException('Fichier image introuvable: $imagePath');
      }

      // 3. Sauvegarder avec Gal (plus moderne et maintenu)
      await Gal.putImage(imagePath, album: albumName ?? 'CutOut AI');

      debugPrint('📸 Image sauvegardée avec succès dans la galerie');
      return true;
    } catch (e) {
      debugPrint('❌ Erreur sauvegarde galerie: $e');
      if (e is GalleryException) {
        rethrow;
      } else if (e is GalException) {
        throw GalleryException(
          e.type.message,
          permissionDenied: e.type == GalExceptionType.permissionDenied,
          storageFull: e.type == GalExceptionType.notEnoughSpace,
        );
      } else {
        throw GalleryException('Erreur inattendue: $e');
      }
    }
  }

  // Sauvegarder des bytes directement
  static Future<bool> saveImageBytesToGallery(
    Uint8List imageBytes, {
    String? name,
    String extension = 'png',
  }) async {
    try {
      // 1. Vérifier les permissions
      await _ensureGalleryAccess();

      // 2. Créer un fichier temporaire
      final tempFile = await _createTempFile(imageBytes, name, extension);

      // 3. Sauvegarder avec Gal
      await Gal.putImage(tempFile.path, album: 'CutOut AI');

      // 4. Nettoyer le fichier temporaire
      await tempFile.delete();

      debugPrint('📸 Image (bytes) sauvegardée avec succès dans la galerie');
      return true;
    } catch (e) {
      debugPrint('❌ Erreur sauvegarde galerie (bytes): $e');
      if (e is GalleryException) {
        rethrow;
      } else if (e is GalException) {
        throw GalleryException(
          e.type.message,
          permissionDenied: e.type == GalExceptionType.permissionDenied,
          storageFull: e.type == GalExceptionType.notEnoughSpace,
        );
      } else {
        throw GalleryException('Erreur inattendue: $e');
      }
    }
  }

  // Créer un fichier temporaire pour les bytes
  static Future<File> _createTempFile(
    Uint8List imageBytes,
    String? name,
    String extension,
  ) async {
    final tempDir = Directory.systemTemp;
    final fileName = name ?? _generateImageName();
    final tempFile = File('${tempDir.path}/$fileName.$extension');

    await tempFile.writeAsBytes(imageBytes);
    return tempFile;
  }

  // Gal gère seul l'accès : rien à demander sur Android 10+ (MediaStore),
  // WRITE_EXTERNAL_STORAGE en dessous, accès « ajout seulement » sur iOS.
  // Aucune permission de lecture des médias n'est nécessaire pour écrire.
  static Future<void> _ensureGalleryAccess() async {
    // toAlbum: true — les images sont rangées dans l'album « CutOut AI ».
    if (await Gal.hasPermission(toAlbum: true) ||
        await Gal.requestPermission(toAlbum: true)) {
      return;
    }
    throw const GalleryException(
      'Accès à la galerie refusé',
      permissionDenied: true,
    );
  }

  // Générer un nom unique pour l'image
  static String _generateImageName() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'CutOutAI_$timestamp';
  }
}

// Exception personnalisée pour la galerie
class GalleryException implements Exception {
  final String message;

  /// The user refused the "add to gallery" access: offer the app settings.
  final bool permissionDenied;

  /// Not enough space left on the device.
  final bool storageFull;

  const GalleryException(
    this.message, {
    this.permissionDenied = false,
    this.storageFull = false,
  });

  @override
  String toString() => message;
}
