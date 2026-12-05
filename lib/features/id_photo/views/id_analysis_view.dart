import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/progress_steps.dart';
import '../providers/id_photo_view_model.dart';
import '../widgets/id_photo_frame.dart';
import '../widgets/id_widgets.dart';

/// The analysis, step by step — or what to do if it failed.
class IdAnalysisView extends ConsumerWidget {
  const IdAnalysisView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final stage = state.analysisStage.clamp(0, idAnalysisStages.length - 1);

    return IdStepLayout(
      actions: [
        if (state.analysisFailed) ...[
          FilledButton(
            onPressed: viewModel.retryAnalysis,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            child: const Text('Réessayer'),
          ),
          TextButton(
            onPressed: viewModel.cancelAnalysis,
            child: const Text('Choisir une autre photo'),
          ),
        ],
      ],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: viewModel.cancelAnalysis,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: theme.colorScheme.onSurface,
            ),
            child: const Text('Annuler'),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: IdPhotoFrame(path: state.pickedPath, width: 180, height: 230),
        ),
        const SizedBox(height: 28),
        if (state.analysisFailed)
          const NoticeBanner(
            status: IdStatus.ko,
            icon: Icons.error_outline_rounded,
            title: 'Le traitement n\'a pas abouti',
            text:
                'Ça peut arriver avec une photo très lourde ou abîmée. '
                'Réessaie, ou choisis une autre photo.',
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              '${idAnalysisStages[stage]}…',
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Quelques secondes. Tout se passe sur ton téléphone.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          const IndeterminateBar(semanticLabel: 'Analyse en cours'),
          const SizedBox(height: 14),
          ProgressSteps(steps: idAnalysisStages, current: state.analysisStage),
        ],
      ],
    );
  }
}
