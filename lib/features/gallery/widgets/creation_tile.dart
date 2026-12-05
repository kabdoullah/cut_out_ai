import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/models/app_image.dart';
import '../../../core/widgets/checkerboard.dart';
import '../../../core/widgets/copy_image_on_long_press.dart';
import '../../../core/widgets/sticker.dart';
import '../models/creation_sections.dart';

/// A creation in a grid: the cutout as a small sticker on the transparency
/// checkerboard, inside a rounded frame.
class CreationTile extends StatelessWidget {
  final AppImage image;
  final VoidCallback onTap;
  final double height;

  const CreationTile({
    super.key,
    required this.image,
    required this.onTap,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final path = image.processedPath ?? image.originalPath;
    final file = File(path);
    final cacheWidth = (height * MediaQuery.devicePixelRatioOf(context))
        .round();

    return Semantics(
      button: true,
      label: 'Découpe du ${formatCreationDate(image.createdAt)}',
      onLongPressHint: 'Copier l\'image',
      excludeSemantics: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colorScheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: image.processedPath == null
              ? null
              : () => CopyImageOnLongPress.copy(
                  context,
                  () async => image.processedPath,
                ),
          child: SizedBox(
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Checkerboard(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: file.existsSync()
                      ? Sticker(
                          outline: 1.5,
                          child: Image.file(
                            file,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                            cacheWidth: cacheWidth,
                            errorBuilder: (_, _, _) => const _Missing(),
                          ),
                        )
                      : const _Missing(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => Center(
    child: Icon(
      Icons.broken_image_outlined,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}
