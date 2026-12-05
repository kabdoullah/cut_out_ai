import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/rise.dart';
import '../../../core/widgets/square_icon_button.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_face.dart';
import '../widgets/id_widgets.dart';

class IdIntroView extends ConsumerWidget {
  final VoidCallback onExit;

  const IdIntroView({super.key, required this.onExit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = AppPalette.of(context);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final draft = ref.watch(
      idPhotoViewModelProvider.select((s) => s.resumable),
    );
    final catalog = ref.watch(idCatalogProvider).value;

    String? draftSummary() {
      if (draft == null) return null;
      final country = catalog?.country(draft.countryCode);
      final document = country?.document(draft.documentId);
      return [
        if (country != null) country.name,
        if (document != null) document.name,
        if (draft.photoPath != null) 'photo importée',
      ].join(' · ');
    }

    const steps = [
      'Pays et document',
      'Une photo de toi',
      'Vérifier et imprimer',
    ];

    return IdStepLayout(
      actions: [
        FilledButton(
          onPressed: viewModel.start,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          child: const Text('Créer une photo'),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Fonctionne hors ligne · tes photos restent sur ton téléphone',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SquareIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Retour au Studio',
            onPressed: onExit,
          ),
        ),
        const SizedBox(height: 12),
        if (draft != null) ...[
          Rise(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorScheme.primary, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_rounded, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Une photo est en cours',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (draftSummary() case final summary?)
                              Text(
                                summary,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: viewModel.discardDraft,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          child: const Text('Recommencer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: viewModel.resume,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          child: const Text('Reprendre'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Rise(
          delay: Rise.step(1),
          child: SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final (dx, angle) in [(-70.0, -0.12), (70.0, 0.12)])
                  Transform.translate(
                    offset: Offset(dx, 8),
                    child: Transform.rotate(
                      angle: angle,
                      child: const _Portrait(width: 78, height: 100),
                    ),
                  ),
                const _Portrait(width: 96, height: 124),
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '35 × 45 mm',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Rise(
          delay: Rise.step(2),
          child: const IdTitle(
            'Photo d\'identité',
            text:
                'Choisis ton pays et ton document. On s\'occupe du cadrage, '
                'des dimensions et de la planche à imprimer.',
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < steps.length; i++)
          Rise(
            delay: Rise.step(3 + i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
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
                  Text(
                    steps[i],
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Portrait extends StatelessWidget {
  final double width;
  final double height;

  const _Portrait({required this.width, required this.height});

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      boxShadow: AppShadows.raised,
    ),
    child: const IdFace(),
  );
}
