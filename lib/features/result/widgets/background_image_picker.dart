import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/checkerboard.dart';
import 'swatch.dart';

/// "Fond image": none, the last picked image, or choose another one.
class BackgroundImagePicker extends StatefulWidget {
  /// The image currently used as background, if any.
  final Uint8List? selectedImageBytes;

  /// The last picked image, kept when "Aucune" is selected.
  final Uint8List? pickedImageBytes;
  final ValueChanged<Uint8List?> onImageSelected;
  final ImagePicker imagePicker;

  BackgroundImagePicker({
    super.key,
    required this.selectedImageBytes,
    required this.pickedImageBytes,
    required this.onImageSelected,
    ImagePicker? imagePicker,
  }) : imagePicker = imagePicker ?? ImagePicker();

  @override
  State<BackgroundImagePicker> createState() => _BackgroundImagePickerState();
}

class _BackgroundImagePickerState extends State<BackgroundImagePicker> {
  bool _isPicking = false;

  Future<void> _pickImage() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final picked = await widget.imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      widget.onImageSelected(bytes);
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          message: 'Cette image n\'a pas pu être ouverte.',
          kind: ToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picked = widget.pickedImageBytes;
    final active = widget.selectedImageBytes;

    return Padding(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          Swatch(
            label: 'Aucune image de fond',
            width: 64,
            isSelected: active == null,
            onTap: () => widget.onImageSelected(null),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Checkerboard(cellSize: 6),
                Center(
                  child: Text(
                    'Aucune',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5E5670),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (picked != null) ...[
            const SizedBox(width: 10),
            Swatch(
              label: 'Image de fond sélectionnée',
              width: 64,
              isSelected: active != null,
              onTap: () => widget.onImageSelected(picked),
              child: Image.memory(picked, fit: BoxFit.cover, cacheWidth: 192),
            ),
          ],
          const SizedBox(width: 10),
          Expanded(
            child: DashedAddButton(
              label: active != null ? 'Changer d\'image' : 'Choisir une image',
              icon: Icons.image_outlined,
              showLabel: true,
              isLoading: _isPicking,
              onTap: _pickImage,
            ),
          ),
        ],
      ),
    );
  }
}
