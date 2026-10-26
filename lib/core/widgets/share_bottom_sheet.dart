import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_config.dart';
import '../services/share_service.dart';

class ShareBottomSheet extends StatelessWidget {
  final String? originalPath;
  final String? processedPath;
  final List<String>? multiplePaths;
  final VoidCallback? onShareComplete;

  const ShareBottomSheet({
    super.key,
    this.originalPath,
    this.processedPath,
    this.multiplePaths,
    this.onShareComplete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: EdgeInsets.only(top: 10.h),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 8.h),
              child: Text('Partager', style: theme.textTheme.headlineMedium),
            ),
            if (processedPath != null)
              _buildShareOption(
                context,
                icon: Icons.image_outlined,
                title: 'La découpe',
                subtitle: 'L\'image sans son fond',
                onTap: () => _shareProcessedImage(context),
              ),
            if (multiplePaths != null && multiplePaths!.isNotEmpty)
              _buildShareOption(
                context,
                icon: Icons.photo_library_outlined,
                title: multiplePaths!.length > 1
                    ? 'Les ${multiplePaths!.length} découpes'
                    : 'La découpe',
                subtitle: 'Toutes tes découpes en une fois',
                onTap: () => _shareMultipleImages(context),
              ),
            _buildShareOption(
              context,
              icon: Icons.favorite_outline_rounded,
              title: 'Recommander ${AppConfig.appName}',
              subtitle: 'Envoie le lien de l\'app à quelqu\'un',
              onTap: () => _shareApp(context),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Annuler'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }

  Future<void> _shareProcessedImage(BuildContext context) async {
    if (processedPath == null) return;

    try {
      _showLoadingDialog(context);

      final result = await ShareService.shareImage(
        processedPath!,
        sharePositionOrigin: _getSharePosition(context),
      );

      if (context.mounted) {
        Navigator.of(context).pop(); // Fermer loading
        Navigator.of(context).pop(); // Fermer bottom sheet
        _showResultSnackBar(context, result);
        onShareComplete?.call();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Fermer loading
        _showErrorSnackBar(context, e.toString());
      }
    }
  }

  Future<void> _shareMultipleImages(BuildContext context) async {
    if (multiplePaths == null || multiplePaths!.isEmpty) return;

    try {
      _showLoadingDialog(context);

      final result = await ShareService.shareImages(
        multiplePaths!,
        sharePositionOrigin: _getSharePosition(context),
      );

      if (context.mounted) {
        Navigator.of(context).pop(); // Fermer loading
        Navigator.of(context).pop(); // Fermer bottom sheet
        _showResultSnackBar(context, result);
        onShareComplete?.call();
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Fermer loading
        _showErrorSnackBar(context, e.toString());
      }
    }
  }

  Future<void> _shareApp(BuildContext context) async {
    try {
      final appText =
          '🎨 Découvrez ${AppConfig.appName} !\n\n'
          'Supprimez l\'arrière-plan de vos photos en quelques secondes avec l\'intelligence artificielle.\n\n'
          '✨ Gratuit et facile à utiliser\n'
          '🚀 Résultats professionnels\n'
          '📱 Disponible sur mobile\n\n'
          'Téléchargez-la maintenant : ${AppConfig.appStoreLink}';

      final result = await ShareService.shareText(
        appText,
        subject: 'Découvrez ${AppConfig.appName} !',
        sharePositionOrigin: _getSharePosition(context),
      );

      if (context.mounted) {
        Navigator.of(context).pop(); // Fermer bottom sheet
        _showResultSnackBar(context, result);
        onShareComplete?.call();
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorSnackBar(context, e.toString());
      }
    }
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showResultSnackBar(BuildContext context, ShareResult result) {
    final message = ShareService.getShareStatusMessage(result);
    final isSuccess = result.status == ShareResultStatus.success;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: isSuccess ? 2 : 3),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Le partage a échoué : $error'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Rect? _getSharePosition(BuildContext context) {
    // Pour iPad - position du bouton de partage
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      final position = box.localToGlobal(Offset.zero);
      return Rect.fromLTWH(
        position.dx,
        position.dy,
        box.size.width,
        box.size.height,
      );
    }
    return null;
  }

  // Factory constructors pour différents cas d'usage
  static void showForResult({
    required BuildContext context,
    required String originalPath,
    required String processedPath,
    VoidCallback? onShareComplete,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ShareBottomSheet(
        originalPath: originalPath,
        processedPath: processedPath,
        onShareComplete: onShareComplete,
      ),
    );
  }

  static void showForGallery({
    required BuildContext context,
    required List<String> imagePaths,
    VoidCallback? onShareComplete,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ShareBottomSheet(
        multiplePaths: imagePaths,
        onShareComplete: onShareComplete,
      ),
    );
  }

  static void showForSingleImage({
    required BuildContext context,
    required String imagePath,
    VoidCallback? onShareComplete,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ShareBottomSheet(
        processedPath: imagePath,
        onShareComplete: onShareComplete,
      ),
    );
  }
}
