import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/section_label.dart';
import '../models/id_catalog.dart';
import '../providers/id_photo_view_model.dart';
import '../services/id_catalog_repository.dart';
import '../widgets/id_widgets.dart';

/// "Pour quel pays ?": search, popular countries, then all of them.
class IdCountryView extends ConsumerStatefulWidget {
  const IdCountryView({super.key});

  @override
  ConsumerState<IdCountryView> createState() => _IdCountryViewState();
}

class _IdCountryViewState extends ConsumerState<IdCountryView> {
  late final TextEditingController _search = TextEditingController(
    text: ref.read(idPhotoViewModelProvider).query,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(idCatalogProvider);
    final state = ref.watch(idPhotoViewModelProvider);
    final viewModel = ref.read(idPhotoViewModelProvider.notifier);
    final catalog = catalogAsync.value;
    final selected = catalog?.country(state.countryCode);

    if (catalogAsync.hasError) {
      return IdStepLayout(
        children: [
          const IdTitle('Pour quel pays ?'),
          const SizedBox(height: 32),
          _EmptyMessage(
            icon: Icons.cloud_off_rounded,
            title: 'Les formats ne sont pas disponibles',
            text:
                'La liste des pays n\'a pas pu être chargée. Mets '
                'l\'application à jour pour la récupérer.',
            actionLabel: 'Réessayer',
            onAction: () => ref.invalidate(idCatalogProvider),
          ),
        ],
      );
    }
    if (catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final query = state.query.trim();
    final results = catalog.search(query);

    Widget row(IdCountry country) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ChoiceTile(
        selected: country.code == state.countryCode,
        semanticLabel: country.name,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => viewModel.selectCountry(country.code),
        child: Row(
          children: [
            FlagSwatch(flag: country.flag),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                country.name,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: country.code == state.countryCode
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: country.code == state.countryCode ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: Icon(
                Icons.check_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );

    return IdStepLayout(
      actions: [
        FilledButton(
          onPressed: selected == null
              ? null
              : () => viewModel.goTo(IdStep.document),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          child: Text(
            selected == null
                ? 'Choisis un pays'
                : 'Continuer avec ${selected.name}',
          ),
        ),
      ],
      children: [
        const IdTitle('Pour quel pays ?'),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: viewModel.setQuery,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Rechercher un pays',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer la recherche',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      viewModel.setQuery('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 16),
        if (query.isEmpty) ...[
          const SectionLabel('Populaires'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final country in catalog.popular)
                ChoiceTile(
                  selected: country.code == state.countryCode,
                  semanticLabel: country.name,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  onTap: () => viewModel.selectCountry(country.code),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FlagSwatch(flag: country.flag, width: 22, height: 16),
                      const SizedBox(width: 8),
                      Text(
                        country.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        if (results.isEmpty)
          _EmptyMessage(
            icon: Icons.search_off_rounded,
            title: 'Aucun pays ne correspond à « $query »',
            text:
                'Vérifie l\'orthographe, ou essaie le nom du pays en anglais.',
            actionLabel: 'Effacer la recherche',
            onAction: () {
              _search.clear();
              viewModel.setQuery('');
            },
          )
        else ...[
          SectionLabel(
            query.isEmpty
                ? 'Tous les pays · ${catalog.countries.length}'
                : 'Résultats · ${results.length}',
          ),
          const SizedBox(height: 8),
          for (final country in results) row(country),
        ],
      ],
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        IconTile(icon: icon, size: 52),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
