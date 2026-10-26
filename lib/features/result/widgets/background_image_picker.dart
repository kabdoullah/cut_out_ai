import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/widgets/checkerboard.dart';
import 'swatch.dart';

class BackgroundImagePicker extends StatefulWidget {
  final Uint8List? selectedImageBytes;
  final ValueChanged<Uint8List?> onImageSelected;
  final ImagePicker imagePicker;

  BackgroundImagePicker({
    super.key,
    required this.selectedImageBytes,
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de lire l\'image sélectionnée'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Image',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: 10.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: Swatch(
                  label: 'Aucune image de fond',
                  isSelected: widget.selectedImageBytes == null,
                  onTap: () => widget.onImageSelected(null),
                  child: const Checkerboard(cellSize: 6),
                ),
              ),
              if (widget.selectedImageBytes != null)
                Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: Swatch(
                    label: 'Image de fond sélectionnée',
                    isSelected: true,
                    onTap: () => widget.onImageSelected(null),
                    child: Image.memory(
                      widget.selectedImageBytes!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              SwatchAddButton(
                label: 'Choisir une image de fond',
                isLoading: _isPicking,
                onTap: _pickImage,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
