import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  // Vérifier et demander les permissions caméra
  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  // Pas de permission galerie : le choix d'une photo passe par le sélecteur
  // système (Photo Picker Android / PHPicker iOS), qui n'en demande aucune.

  // Ouvrir les paramètres si permission refusée définitivement
  static Future<bool> openDeviceSettings() async {
    try {
      debugPrint('📱 Ouverture des paramètres de l\'application...');
      return await openAppSettings(); // Fonction globale du package
    } catch (e) {
      debugPrint('❌ Erreur ouverture paramètres: $e');
      return false;
    }
  }
}
