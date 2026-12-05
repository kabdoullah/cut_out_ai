import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/permission_service.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_export_service.dart';
import '../widgets/id_widgets.dart';

/// Why the last export failed, with the matching way out.
class IdExportFailureBanner extends ConsumerWidget {
  final IdExportFailure failure;

  const IdExportFailureBanner({super.key, required this.failure});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    return switch (failure) {
      IdExportFailure.failed => NoticeBanner(
        status: IdStatus.ko,
        icon: Icons.warning_amber_rounded,
        title: 'L\'enregistrement a échoué',
        text: 'Ta photo est toujours là. Réessaie dans un instant.',
        actionLabel: 'Réessayer',
        onAction: viewModel.retryExport,
      ),
      IdExportFailure.storageFull => NoticeBanner(
        status: IdStatus.ko,
        icon: Icons.sd_card_alert_outlined,
        title: 'Plus assez d\'espace',
        text:
            'Libère un peu de place sur ton téléphone (photos, vidéos, '
            'applis), puis réessaie.',
        actionLabel: 'Réessayer',
        onAction: viewModel.retryExport,
      ),
      IdExportFailure.galleryDenied => NoticeBanner(
        status: IdStatus.manual,
        icon: Icons.photo_library_outlined,
        title: 'Accès à la galerie refusé',
        text: 'CutOut AI n\'a pas accès à ta galerie pour enregistrer.',
        actionLabel: 'Réglages',
        onAction: () {
          viewModel.dismissExportFailure();
          PermissionService.openDeviceSettings();
        },
      ),
    };
  }
}
