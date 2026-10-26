import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/permission_service.dart';

class PermissionDialog extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final VoidCallback onGranted;

  const PermissionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.onGranted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(icon, color: colorScheme.primary, size: 24.sp),
          SizedBox(width: 12.w),
          Text(title),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: colorScheme.primary,
                  size: 20.sp,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    'Tes photos restent sur ton téléphone : rien n\'est envoyé.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Plus tard'),
        ),
        FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context); // ✅ Capturer avant l'async
            final messenger = ScaffoldMessenger.of(
              context,
            ); // ✅ Capturer avant l'async

            navigator.pop(); // Fermer le dialog d'abord

            final granted = await _requestPermission();
            if (granted) {
              onGranted();
            } else {
              // Utiliser les références capturées (pas de context après await)
              _showSettingsDialogWithNavigator(navigator, messenger);
            }
          },
          child: const Text('Autoriser'),
        ),
      ],
    );
  }

  Future<bool> _requestPermission() async {
    if (icon == Icons.camera_alt) {
      return await PermissionService.requestCameraPermission();
    } else {
      return await PermissionService.requestGalleryPermission();
    }
  }

  void _showSettingsDialogWithNavigator(
    NavigatorState navigator,
    ScaffoldMessengerState messenger,
  ) {
    navigator.push(
      DialogRoute(
        context: navigator.context,
        builder: (context) => AlertDialog(
          title: const Text('Permission refusée'),
          content: const Text(
            'Autorise l\'accès dans les paramètres de ton téléphone pour continuer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                final dialogNavigator = Navigator.of(context);
                dialogNavigator.pop();
                try {
                  final opened = await PermissionService.openDeviceSettings();
                  if (opened) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Paramètres ouverts. Reviens dans l\'app une fois l\'accès autorisé.',
                        ),
                        duration: Duration(seconds: 4),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Impossible d\'ouvrir les paramètres automatiquement. Va dans Paramètres > Applications > CutOut AI > Autorisations.',
                        ),
                        duration: Duration(seconds: 6),
                      ),
                    );
                  }
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              },
              child: const Text('Paramètres'),
            ),
          ],
        ),
      ),
    );
  }

  // Factory methods pour simplifier l'usage
  static void showCameraPermissionDialog(
    BuildContext context,
    VoidCallback onGranted,
  ) {
    showDialog(
      context: context,
      builder: (context) => PermissionDialog(
        title: 'Accès à la caméra',
        message:
            '${AppConfig.appName} a besoin de l\'appareil photo pour prendre la photo à détourer.',
        icon: Icons.camera_alt,
        onGranted: onGranted,
      ),
    );
  }

  static void showGalleryPermissionDialog(
    BuildContext context,
    VoidCallback onGranted,
  ) {
    showDialog(
      context: context,
      builder: (context) => PermissionDialog(
        title: 'Accès à la galerie',
        message:
            '${AppConfig.appName} a besoin d\'accéder à ta galerie pour choisir la photo à détourer.',
        icon: Icons.photo_library,
        onGranted: onGranted,
      ),
    );
  }
}
