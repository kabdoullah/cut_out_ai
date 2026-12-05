import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/segmented_choice.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_widgets.dart';
import 'id_export_feedback.dart';

/// "Enregistrer": the photo alone (JPEG/PNG) and, for print formats, the
/// sheet as a PDF.
class IdExportView extends ConsumerWidget {
  const IdExportView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final selection = viewModel.selectionIn(ref.watch(idCatalogProvider).value);
    final format = selection.format;
    final photo = state.photo;
    if (format == null || photo == null) return const SizedBox.shrink();
    final busy = state.exporting != null;

    Future<void> savePhoto() async {
      if (await viewModel.savePhoto() && context.mounted) {
        AppToast.show(context, message: 'Photo enregistrée dans ta galerie');
      }
    }

    Future<void> savePdf() async {
      final path = await viewModel.savePdf();
      if (path == null || !context.mounted) return;
      AppToast.show(
        context,
        message: 'Planche enregistrée en PDF dans tes fichiers',
        actionLabel: 'Voir',
        onAction: () => viewModel.openFile(path),
      );
    }

    BoxDecoration card() => BoxDecoration(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      border: Border.all(color: colorScheme.outline),
    );

    Widget spinnerOr(IdExportTask task, IconData icon) =>
        state.exporting == task
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colorScheme.onPrimary,
            ),
          )
        : Icon(icon);

    final subtitle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      color: colorScheme.onSurfaceVariant,
    );
    final cardTitle = theme.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );

    return IdStepLayout(
      actions: [
        OutlinedButton.icon(
          onPressed: busy ? null : viewModel.restart,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Nouvelle photo d\'identité'),
        ),
        TextButton(
          onPressed: () async {
            await viewModel.finish();
            if (context.mounted) context.popOrGoHome();
          },
          style: TextButton.styleFrom(
            foregroundColor: colorScheme.onSurfaceVariant,
          ),
          child: const Text('Terminer'),
        ),
      ],
      children: [
        const IdTitle('Enregistrer'),
        const SizedBox(height: 14),
        if (state.exportFailure != null) ...[
          IdExportFailureBanner(failure: state.exportFailure!),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44 / format.aspectRatio,
                    child: Image.memory(photo.png, fit: BoxFit.fill),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Photo seule', style: cardTitle),
                        Text(
                          '${selection.documentLabel} · ${format.sizeLabel}',
                          style: subtitle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedChoice<bool>(
                semanticLabel: 'Format du fichier',
                selected: state.asJpeg,
                onChanged: viewModel.setJpeg,
                height: 52,
                options: const [
                  SegmentOption(true, 'JPEG', hint: 'Plus léger'),
                  SegmentOption(false, 'PNG', hint: 'Sans perte'),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: busy ? null : savePhoto,
                icon: spinnerOr(IdExportTask.photo, Icons.download_rounded),
                label: const Text('Enregistrer la photo'),
              ),
            ],
          ),
        ),
        if (!format.isDigital) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _SheetThumbnail(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Planche d\'impression', style: cardTitle),
                          Text(
                            '${viewModel.sheetCount()} photos · '
                            '${state.paper.label} '
                            '${state.landscape ? 'paysage' : 'portrait'} · PDF',
                            style: subtitle,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => viewModel.goTo(IdStep.sheet),
                      child: const Text('Modifier'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: busy ? null : savePdf,
                  icon: state.exporting == IdExportTask.pdf
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Enregistrer le PDF'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A tiny sheet with six photo slots.
class _SheetThumbnail extends StatelessWidget {
  const _SheetThumbnail();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 56,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colorScheme.outline),
      ),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        childAspectRatio: 0.78,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 6; i++)
            ColoredBox(color: colorScheme.primaryContainer),
        ],
      ),
    );
  }
}
