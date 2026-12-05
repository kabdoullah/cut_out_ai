import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/config/app_config.dart';
import '../../../core/models/app_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/banner_ad_widget.dart';
import '../../../core/widgets/rise.dart';
import '../../gallery/widgets/creation_tile.dart';
import '../../id_photo/widgets/id_face.dart';
import '../../image_processing/providers/image_view_model.dart';
import '../../image_processing/start_cutout.dart';

/// Studio: the two direct actions (choose, take a photo), the other tools
/// (Photo d'identité) and the latest creations — or, on first launch, how
/// it works in three lines.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final creations = ref.watch(completedImagesProvider);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Rise(child: _StudioHeader()),
                  const SizedBox(height: 18),
                  Rise(
                    delay: Rise.step(1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Détoure tes photos.',
                            style: theme.textTheme.displayMedium,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Le fond disparaît, ton sujet reste. Tout se passe '
                          'sur ton téléphone.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 15.5,
                            height: 1.45,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Rise(
                    delay: Rise.step(2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: () =>
                              startCutout(context, ref, ImageSource.gallery),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 56),
                          ),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Choisir une photo'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () =>
                              startCutout(context, ref, ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Prendre une photo'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Rise(
                    delay: Rise.step(3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Heading('Autres outils'),
                        const SizedBox(height: 10),
                        const _IdPhotoCard(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Rise(
                    delay: Rise.step(4),
                    child: creations.isEmpty
                        ? const _HowItWorks()
                        : _Recents(
                            count: creations.length,
                            images: creations.take(4).toList(),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const BannerAdWidget(),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _StudioHeader extends StatelessWidget {
  const _StudioHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.content_cut_rounded,
              size: 18,
              color: colorScheme.onPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            AppConfig.appName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFamily: 'BricolageDisplay',
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const Spacer(),
          Semantics(
            label: 'Fonctionne hors ligne',
            excludeSemantics: true,
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colorScheme.outline),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Hors ligne',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Entry to the "Photo d'identité" module.
class _IdPhotoCard extends StatelessWidget {
  const _IdPhotoCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = AppPalette.of(context);

    return Semantics(
      button: true,
      label:
          'Photo d\'identité, nouveau. Passeport, carte, visa : au bon '
          'format. Créer',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.pushToIdPhoto(),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 56,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colorScheme.outline),
                    ),
                    child: const IdFace(background: Color(0xFFEEF1F6)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Photo d\'identité',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              height: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Nouveau',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accentInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Passeport, carte, visa : au bon format',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Créer',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: colorScheme.onPrimary,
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
}

class _Recents extends StatelessWidget {
  final int count;
  final List<AppImage> images;

  const _Recents({required this.count, required this.images});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(child: _Heading('Récentes')),
            TextButton(
              onPressed: () => context.goToGallery(),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                textStyle: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text('Tout voir ($count)'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: i < images.length
                    ? CreationTile(
                        image: images[i],
                        height: 78,
                        onTap: () => context.pushToCreation(images[i].id),
                      )
                    : const SizedBox(height: 78),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    'Choisis ou prends une photo',
    'Le fond disparaît, sur ton téléphone',
    'Ajoute un fond, enregistre, partage',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading('Comment ça marche'),
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.accentInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _steps[i],
                      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
