import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/face_check.dart';
import '../providers/id_photo_view_model.dart';
import '../widgets/id_face.dart';
import '../widgets/id_photo_frame.dart';
import '../widgets/id_widgets.dart';

typedef _Item = (IdStatus, String, String);

/// What the automatic check found, and the way forward.
class IdCheckView extends ConsumerWidget {
  const IdCheckView({super.key});

  static const _numbers = [
    'Un point',
    'Deux points',
    'Trois points',
    'Quatre points',
    'Cinq points',
  ];

  static _Item _issue(IdIssue issue) => switch (issue) {
    IdIssue.blurry => (
      IdStatus.manual,
      'Photo un peu floue',
      'Tiens le téléphone à deux mains, face à une fenêtre.',
    ),
    IdIssue.faceTooSmall => (
      IdStatus.manual,
      'Visage trop petit',
      'Rapproche-toi : le visage doit remplir le cadre.',
    ),
    IdIssue.tilted => (
      IdStatus.manual,
      'Tête inclinée',
      'Redresse la tête, le menton bien droit.',
    ),
    IdIssue.turned => (
      IdStatus.manual,
      'Visage tourné',
      'Regarde l\'objectif, les épaules face au téléphone.',
    ),
    IdIssue.eyesClosed => (
      IdStatus.manual,
      'Yeux fermés',
      'Garde les yeux ouverts au moment de la photo.',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final verdict = state.verdict;
    if (verdict == null) return const SizedBox.shrink();

    final (
      IdStatus status,
      String title,
      String text,
      List<_Item> items,
      IdFaceVariant fallback,
    ) = switch (verdict.rejection) {
      IdRejection.noFace => (
        IdStatus.ko,
        'Aucun visage détecté',
        'Nous n\'avons pas trouvé de visage sur cette photo.',
        [
          (
            IdStatus.ko,
            'Choisis un portrait de face',
            'Le visage entier doit être visible, sans rien devant.',
          ),
        ],
        IdFaceVariant.none,
      ),
      IdRejection.multipleFaces => (
        IdStatus.ko,
        'Plusieurs visages détectés',
        'Une photo d\'identité ne doit montrer qu\'une seule personne.',
        [
          (
            IdStatus.ko,
            'Une seule personne dans le cadre',
            'Reprends la photo sans personne derrière toi.',
          ),
        ],
        IdFaceVariant.multi,
      ),
      IdRejection.unusable => (
        IdStatus.ko,
        'Photo incompatible',
        'Cette image est trop petite ou trop abîmée pour une photo '
            'd\'identité.',
        [
          (
            IdStatus.ko,
            'Utilise une photo d\'origine',
            'Évite les captures d\'écran et les images reçues par '
                'messagerie, souvent compressées.',
          ),
        ],
        IdFaceVariant.blur,
      ),
      null when verdict.issues.isEmpty => (
        IdStatus.ok,
        'Visage détecté',
        'Tout est en ordre pour préparer ta photo.',
        const [
          (IdStatus.ok, 'Un seul visage', 'Personne d\'autre sur la photo.'),
          (IdStatus.ok, 'Tête bien droite', 'Visage de face et centré.'),
          (IdStatus.ok, 'Netteté suffisante', 'La photo est assez nette.'),
        ],
        IdFaceVariant.ok,
      ),
      null => (
        IdStatus.manual,
        'Presque ! ${_numbers[(verdict.issues.length - 1).clamp(0, 4)]} '
            'à corriger',
        'Reprends la photo, ou continue et vérifie toi-même.',
        [for (final issue in verdict.issues) _issue(issue)],
        IdFaceVariant.ok,
      ),
    };

    return IdStepLayout(
      actions: switch (status) {
        IdStatus.ok => [
          FilledButton(
            onPressed: () => viewModel.showPreview(continuedAnyway: false),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            child: const Text('Voir ma photo d\'identité'),
          ),
        ],
        IdStatus.manual => [
          FilledButton(
            onPressed: () => viewModel.goTo(IdStep.capture),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            child: const Text('Reprendre une photo'),
          ),
          OutlinedButton(
            onPressed: () => viewModel.showPreview(continuedAnyway: true),
            child: const Text('Continuer quand même'),
          ),
        ],
        IdStatus.ko => [
          FilledButton(
            onPressed: () => viewModel.goTo(IdStep.capture),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            child: const Text('Choisir une autre photo'),
          ),
        ],
      },
      children: [
        const SizedBox(height: 8),
        Center(
          child: IdPhotoFrame(
            path: state.pickedPath,
            width: 150,
            height: 190,
            fallback: fallback,
            badge: StatusDot(status, size: 36),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(liveRegion: true, child: IdTitle(title, text: text)),
        const SizedBox(height: 10),
        for (final (s, label, detail) in items)
          StatusRow(status: s, label: label, detail: detail),
      ],
    );
  }
}
