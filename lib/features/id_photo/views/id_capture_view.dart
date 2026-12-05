import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/permission_service.dart';
import '../../../core/widgets/section_label.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_face.dart';
import '../widgets/id_widgets.dart';

/// "Ta photo": what a good shot looks like, then gallery or camera.
class IdCaptureView extends ConsumerWidget {
  const IdCaptureView({super.key});

  static const _tips = [
    (Icons.visibility_outlined, 'Regarde l\'objectif'),
    (Icons.height_rounded, 'Tête bien droite'),
    (Icons.no_photography_outlined, 'Sans lunettes de soleil'),
    (Icons.wb_sunny_outlined, 'Lumière de face'),
    (Icons.crop_free_rounded, 'Visage entier visible'),
    (Icons.person_outline_rounded, 'Une seule personne'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cameraDenied = ref.watch(
      idPhotoViewModelProvider.select((s) => s.cameraDenied),
    );
    ref.watch(idPhotoViewModelProvider.select((s) => s.documentId));
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final selection = viewModel.selectionIn(ref.watch(idCatalogProvider).value);

    return IdStepLayout(
      actions: [
        FilledButton.icon(
          onPressed: () => viewModel.pickPhoto(ImageSource.gallery),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          icon: const Icon(Icons.image_outlined),
          label: const Text('Importer depuis la galerie'),
        ),
        OutlinedButton.icon(
          onPressed: cameraDenied
              ? PermissionService.openDeviceSettings
              : () => viewModel.pickPhoto(ImageSource.camera),
          icon: Icon(
            cameraDenied
                ? Icons.settings_outlined
                : Icons.photo_camera_outlined,
          ),
          label: Text(
            cameraDenied ? 'Ouvrir les réglages' : 'Prendre une photo',
          ),
        ),
      ],
      children: [
        IdTitle(
          'Ta photo',
          text: [
            selection.documentLabel,
            if (selection.format != null) selection.format!.sizeLabel,
          ].join(' · '),
        ),
        const SizedBox(height: 14),
        if (cameraDenied) ...[
          const NoticeBanner(
            status: IdStatus.ko,
            icon: Icons.no_photography_outlined,
            title: 'L\'appareil photo est bloqué',
            text:
                'Autorise-le dans les réglages du téléphone, ou importe une '
                'photo depuis ta galerie.',
          ),
          const SizedBox(height: 14),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _Shot(
                  variant: IdFaceVariant.ok,
                  width: 110,
                  height: 140,
                  badge: Icons.check_rounded,
                  good: true,
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 110,
                  child: Text(
                    'De face, visage entier, lumière douce',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.8,
                    children: const [
                      _Shot(
                        variant: IdFaceVariant.glasses,
                        background: Color(0xFFE5E7EB),
                      ),
                      _Shot(
                        variant: IdFaceVariant.tilt,
                        background: Color(0xFFE5E7EB),
                      ),
                      _Shot(
                        variant: IdFaceVariant.multi,
                        background: Color(0xFFD9CBB5),
                      ),
                      _Shot(
                        variant: IdFaceVariant.blur,
                        background: Color(0xFF8B8F99),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'À éviter',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const SectionLabel('Conseils'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (icon, label) in _tips)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(label, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Shot extends StatelessWidget {
  final IdFaceVariant variant;
  final double? width;
  final double? height;
  final IconData badge;
  final bool good;
  final Color background;

  const _Shot({
    required this.variant,
    this.width,
    this.height,
    this.badge = Icons.close_rounded,
    this.good = false,
    this.background = const Color(0xFFE5E7EB),
  });

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: IdFace(variant: variant, background: background),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: good ? const Color(0xFF15803D) : palette.error,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Icon(badge, size: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
