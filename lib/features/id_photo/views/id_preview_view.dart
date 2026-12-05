import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_palette.dart';
import '../models/face_check.dart';
import '../models/id_background.dart';
import '../models/id_catalog.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../services/id_photo_composer.dart';
import '../widgets/id_widgets.dart';
import 'id_adjust_card.dart';

/// One line of the final check.
typedef IdPreviewCheck = ({String label, IdStatus status, String detail});

/// The four checks shown under the photo. Indicative only.
List<IdPreviewCheck> idPreviewChecks({
  required IdFormat format,
  required ComposedIdPhoto photo,
  required FaceVerdict verdict,
  required bool continuedAnyway,
  Color? chosenBackground,
}) {
  final background = idBackgroundOptions(format)
      .where((o) => o.color == (chosenBackground ?? format.background))
      .firstOrNull;
  final recommendedBackground = background?.recommended ?? true;
  final positionToCheck =
      photo.extendedPastEdges ||
      (continuedAnyway &&
          verdict.issues.any(
            (i) =>
                i == IdIssue.faceTooSmall ||
                i == IdIssue.tilted ||
                i == IdIssue.turned,
          ));
  final blurry = verdict.issues.contains(IdIssue.blurry);
  return [
    (label: 'Dimensions', status: IdStatus.ok, detail: format.dimensionsDetail),
    positionToCheck
        ? (
            label: 'Position du visage',
            status: IdStatus.manual,
            detail: 'À contrôler à l\'œil',
          )
        : (
            label: 'Position du visage',
            status: IdStatus.ok,
            detail: 'Centré, bonne taille',
          ),
    !format.keepBackground && recommendedBackground
        ? (
            label: 'Fond',
            status: IdStatus.ok,
            detail: 'Remplacé par un ${format.backgroundLabel}',
          )
        : !format.keepBackground
        ? (
            label: 'Fond',
            status: IdStatus.manual,
            detail:
                'Fond ${background?.name ?? 'personnalisé'} : vérifie qu\'il '
                'est accepté',
          )
        : photo.backgroundTooDark
        ? (
            label: 'Fond',
            status: IdStatus.ko,
            detail: 'Trop foncé : reprends devant un mur clair',
          )
        : (
            label: 'Fond',
            status: IdStatus.manual,
            detail: 'Fond d\'origine, uni et clair ?',
          ),
    blurry
        ? (label: 'Qualité', status: IdStatus.manual, detail: 'Netteté limite')
        : (
            label: 'Qualité',
            status: IdStatus.ok,
            detail: 'Nette, bien exposée',
          ),
  ];
}

class IdPreviewView extends ConsumerWidget {
  const IdPreviewView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final selection = viewModel.selectionIn(ref.watch(idCatalogProvider).value);
    final format = selection.format;
    final photo = state.photo;
    final verdict = state.verdict;
    if (format == null || photo == null || verdict == null) {
      return const SizedBox.shrink();
    }

    final checks = idPreviewChecks(
      format: format,
      photo: photo,
      verdict: verdict,
      continuedAnyway: state.continuedAnyway,
      chosenBackground: state.background,
    );
    final anyKo = checks.any((c) => c.status == IdStatus.ko);
    final scale = [
      150 / format.widthMm,
      190 / format.heightMm,
    ].reduce((a, b) => a < b ? a : b);
    final width = format.widthMm * scale;
    final height = format.heightMm * scale;
    final dimensionStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

    return IdStepLayout(
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => viewModel.goTo(IdStep.capture),
                child: const Text('Recommencer'),
              ),
            ),
            if (!anyKo) ...[
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => viewModel.goTo(IdStep.export),
                  child: const Text('Enregistrer'),
                ),
              ),
            ],
          ],
        ),
        FilledButton(
          onPressed: () => viewModel.goTo(
            anyKo
                ? IdStep.capture
                : format.isDigital
                ? IdStep.export
                : IdStep.sheet,
          ),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          child: Text(
            anyKo
                ? 'Reprendre une photo'
                : format.isDigital
                ? 'Enregistrer la photo'
                : 'Créer une planche d\'impression',
          ),
        ),
      ],
      children: [
        Center(
          child: Column(
            children: [
              Text(
                format.isDigital
                    ? '${format.widthPx} px'
                    : '${format.widthMm.round()} mm',
                style: dimensionStyle,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      format.isDigital
                          ? '${format.heightPx} px'
                          : '${format.heightMm.round()} mm',
                      style: dimensionStyle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Semantics(
                    image: true,
                    label: 'Ta photo d\'identité, ${format.sizeLabel}',
                    excludeSemantics: true,
                    child: Container(
                      width: width,
                      height: height,
                      decoration: BoxDecoration(
                        boxShadow: AppShadows.floating,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(
                            photo.png,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                          if (state.recomposing)
                            const ColoredBox(
                              color: Color(0x66FFFFFF),
                              child: Center(
                                child: SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          [
            selection.documentLabel,
            if (selection.country != null) selection.country!.name,
            'Fond : ${format.keepBackground ? 'd\'origine' : format.backgroundLabel}',
          ].join(' · '),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        IdAdjustCard(format: format),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: colorScheme.outline),
          ),
          child: Column(
            children: [
              for (final check in checks)
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusDot(check.status, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                check.label,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                check.detail,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          check.status.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: check.status.color(AppPalette.of(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Contrôle automatique indicatif : l\'administration reste '
                'seule juge.${format.keepBackground ? ' Ce document interdit '
                          'les retouches : fond d\'origine conservé.' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
