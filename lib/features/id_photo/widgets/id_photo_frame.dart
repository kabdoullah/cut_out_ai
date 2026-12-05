import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import 'id_face.dart';

/// The user's photo in a white print-like frame (illustration as fallback).
class IdPhotoFrame extends StatelessWidget {
  final String? path;
  final double width;
  final double height;
  final IdFaceVariant fallback;
  final Widget? badge;

  const IdPhotoFrame({
    super.key,
    required this.path,
    required this.width,
    required this.height,
    this.fallback = IdFaceVariant.ok,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final file = path == null ? null : File(path!);
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).round();
    return Semantics(
      image: true,
      label: 'Ta photo',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppShadows.floating,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: file != null && file.existsSync()
                    ? Image.file(
                        file,
                        fit: BoxFit.cover,
                        cacheWidth: cacheWidth,
                        errorBuilder: (_, _, _) => IdFace(variant: fallback),
                      )
                    : IdFace(variant: fallback),
              ),
            ),
            if (badge != null) Positioned(right: -8, bottom: -8, child: badge!),
          ],
        ),
      ),
    );
  }
}
