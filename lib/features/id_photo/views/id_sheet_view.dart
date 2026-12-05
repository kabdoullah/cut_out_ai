import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/segmented_choice.dart';
import '../models/id_sheet.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_widgets.dart';
import 'id_export_feedback.dart';

/// The print sheet: paper, orientation, number of photos, live preview.
class IdSheetView extends ConsumerWidget {
  const IdSheetView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final selection = viewModel.selectionIn(ref.watch(idCatalogProvider).value);
    final layout = viewModel.sheetLayout();
    final photo = state.photo;
    if (layout == null || photo == null) return const SizedBox.shrink();
    final count = viewModel.sheetCount();
    final paperLabel =
        '${state.paper.label} ${state.landscape ? 'paysage' : 'portrait'}';

    Widget label(String text) => SizedBox(
      width: 92,
      child: Text(
        text,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );

    return IdStepLayout(
      actions: [
        if (state.exportFailure != null)
          IdExportFailureBanner(failure: state.exportFailure!),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: state.exporting != null ? null : viewModel.sharePdf,
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Partager'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: state.exporting != null ? null : viewModel.printPdf,
                icon: const Icon(Icons.print_outlined),
                label: const Text('Imprimer'),
              ),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: state.exporting != null
              ? null
              : () async {
                  final path = await viewModel.savePdf();
                  if (path == null || !context.mounted) return;
                  viewModel.goTo(IdStep.export);
                  AppToast.show(
                    context,
                    message: 'Planche enregistrée en PDF dans tes fichiers',
                    actionLabel: 'Voir',
                    onAction: () => viewModel.openFile(path),
                  );
                },
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          icon: state.exporting == IdExportTask.pdf
              ? const _Spinner()
              : const Icon(Icons.download_rounded),
          label: const Text('Télécharger le PDF'),
        ),
      ],
      children: [
        Row(
          children: [
            label('Papier'),
            Expanded(
              child: SegmentedChoice<IdPaper>(
                semanticLabel: 'Papier',
                selected: state.paper,
                onChanged: viewModel.setPaper,
                options: [
                  for (final p in IdPaper.values) SegmentOption(p, p.label),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            label('Orientation'),
            Expanded(
              child: SegmentedChoice<bool>(
                semanticLabel: 'Orientation',
                selected: state.landscape,
                onChanged: viewModel.setLandscape,
                options: const [
                  SegmentOption(false, 'Portrait'),
                  SegmentOption(true, 'Paysage'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            label('Photos'),
            _CountButton(
              icon: Icons.remove_rounded,
              tooltip: 'Une photo de moins',
              onPressed: count > 1 ? () => viewModel.changeCount(-1) : null,
            ),
            SizedBox(
              width: 40,
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            _CountButton(
              icon: Icons.add_rounded,
              tooltip: 'Une photo de plus',
              onPressed: count < layout.capacity
                  ? () => viewModel.changeCount(1)
                  : null,
            ),
            const Spacer(),
            TextButton(
              onPressed: viewModel.fillSheet,
              child: Text('Remplir (${layout.capacity})'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Semantics(
            image: true,
            label: 'Aperçu de la planche : $count photos sur $paperLabel',
            excludeSemantics: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = [
                  constraints.maxWidth.clamp(0, 300) / layout.pageWidth,
                  300 / layout.pageHeight,
                ].reduce((a, b) => a < b ? a : b);
                return Container(
                  width: layout.pageWidth * scale,
                  height: layout.pageHeight * scale,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      for (final slot in layout.slots(count))
                        Positioned(
                          left: slot.left * scale,
                          top: slot.top * scale,
                          width: slot.width * scale,
                          height: slot.height * scale,
                          child: Image.memory(
                            photo.png,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '$count photos · ${selection.format!.sizeLabel} chacune · $paperLabel',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Imprime en taille réelle (100 %), sans « ajuster à la page ».',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CountButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _CountButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(icon),
  );
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 18,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: Theme.of(context).colorScheme.onPrimary,
    ),
  );
}
