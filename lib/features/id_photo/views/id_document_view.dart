import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/icon_tile.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_widgets.dart';

/// "Quel document ?": the country's documents, then the version if any.
class IdDocumentView extends ConsumerWidget {
  const IdDocumentView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final selection = viewModel.selectionIn(ref.watch(idCatalogProvider).value);
    final country = selection.country;
    final document = selection.document;
    if (country == null) return const SizedBox.shrink();

    final countryLink = Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () => viewModel.goTo(IdStep.country),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: colorScheme.onSurface,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlagSwatch(flag: country.flag, width: 22, height: 16),
            const SizedBox(width: 8),
            Text('${country.name} · '),
            Text(
              'changer',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );

    if (country.documents.isEmpty) {
      return IdStepLayout(
        children: [
          const IdTitle('Quel document ?'),
          countryLink,
          const SizedBox(height: 28),
          const Center(
            child: IconTile(icon: Icons.description_outlined, size: 52),
          ),
          const SizedBox(height: 12),
          Text(
            'Pas encore de document pour ${country.name}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Nous ajoutons les pays petit à petit. En attendant, tu peux '
            'choisir un autre pays.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => viewModel.goTo(IdStep.country),
              child: const Text('Choisir un autre pays'),
            ),
          ),
        ],
      );
    }

    return IdStepLayout(
      actions: [
        FilledButton(
          onPressed: selection.format == null
              ? null
              : () => viewModel.goTo(IdStep.capture),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          child: const Text('Continuer'),
        ),
      ],
      children: [
        const IdTitle('Quel document ?'),
        countryLink,
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
          children: [
            for (final doc in country.documents)
              ChoiceTile(
                selected: doc.id == document?.id,
                semanticLabel: '${doc.name}, ${doc.sizeLabel}',
                onTap: () => viewModel.selectDocument(doc.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconTile(icon: idDocumentIcon(doc.icon)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          doc.sizeLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (document != null && document.hasVariants) ...[
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text('Quelle version ?', style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          for (final variant in document.variants)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceTile(
                selected: variant.id == selection.variant?.id,
                semanticLabel: '${variant.name}, ${variant.detail}',
                onTap: () => viewModel.selectVariant(variant.id),
                child: Row(
                  children: [
                    Icon(
                      variant.id == selection.variant?.id
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: variant.id == selection.variant?.id
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            variant.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            variant.detail,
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
              ),
            ),
        ],
      ],
    );
  }
}
