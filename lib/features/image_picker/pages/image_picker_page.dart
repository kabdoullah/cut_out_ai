import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/app_image.dart';
import '../../../core/models/app_state.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../../image_processing/providers/image_view_model.dart';
import '../widgets/permission_dialog.dart';

class ImagePickerPage extends ConsumerStatefulWidget {
  const ImagePickerPage({super.key});

  @override
  ConsumerState<ImagePickerPage> createState() => _ImagePickerPageMVVMState();
}

class _ImagePickerPageMVVMState extends ConsumerState<ImagePickerPage> {
  final ImagePicker _picker = ImagePicker();
  bool _isSelecting = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    ref.listen<AppState>(imageViewModelProvider, (previous, next) {
      if (next.currentImage != null && next.currentImage!.status.isProcessing) {
        context.pushToProcessing(next.currentImage!.originalPath);
      }
    });

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Retour',
          onPressed: () => context.popOrGoHome(),
        ),
      ),
      body: CuttingMat(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'D\'où vient\nta photo ?',
                    style: theme.textTheme.displaySmall,
                  ),
                  SizedBox(height: 28.h),
                  _buildSourceSheet(
                    context: context,
                    icon: Icons.photo_camera_outlined,
                    title: 'Prendre une photo',
                    subtitle: 'Ouvre l\'appareil photo',
                    onTap: _handleCameraSelection,
                  ),
                  SizedBox(height: 12.h),
                  _buildSourceSheet(
                    context: context,
                    icon: Icons.photo_library_outlined,
                    title: 'Choisir dans la galerie',
                    subtitle: 'Une photo déjà sur ton téléphone',
                    onTap: _handleGallerySelection,
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          'Un sujet net sur un fond qui contraste donne '
                          'un contour plus propre.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSourceSheet({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      button: true,
      enabled: !_isSelecting,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: _isSelecting ? 0.6 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: colorScheme.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _isSelecting
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onTap();
                  },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 22.h),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: _isSelecting
                        ? Padding(
                            padding: const EdgeInsets.all(5),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colorScheme.primary,
                            ),
                          )
                        : Icon(icon, size: 30, color: colorScheme.primary),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleLarge),
                        SizedBox(height: 2.h),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleCameraSelection() async {
    final hasPermission = await PermissionService.requestCameraPermission();
    if (!hasPermission) {
      if (mounted) {
        PermissionDialog.showCameraPermissionDialog(
          context,
          () => _selectImage(ImageSource.camera),
        );
      }
      return;
    }
    await _selectImage(ImageSource.camera);
  }

  Future<void> _handleGallerySelection() async {
    if (_isSelecting) return;
    final hasPermission = await PermissionService.requestGalleryPermission();
    if (!hasPermission) {
      if (mounted) {
        PermissionDialog.showGalleryPermissionDialog(
          context,
          () => _selectImage(ImageSource.gallery),
        );
      }
      return;
    }
    await _selectImage(ImageSource.gallery);
  }

  Future<void> _selectImage(ImageSource source) async {
    if (_isSelecting) return;
    setState(() => _isSelecting = true);

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (image != null) {
        final imageName = 'CutOut_${DateTime.now().millisecondsSinceEpoch}';
        await ref
            .read(imageViewModelProvider.notifier)
            .processImage(image.path, imageName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible d\'ouvrir la photo : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSelecting = false);
    }
  }
}
