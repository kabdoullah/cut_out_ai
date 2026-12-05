import 'package:material_ui/material_ui.dart' hide ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/rise.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/segmented_choice.dart';
import '../../../core/widgets/share_bottom_sheet.dart';
import '../../theme/providers/theme_provider.dart';
import '../widgets/cutout_tips_sheet.dart';

/// App version, e.g. "1.0.1 (19)".
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Réglages: appearance, privacy, help and about — only existing features.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeProvider);
    final dynamicColor = ref.watch(dynamicColorEnabledProvider);
    final version = ref.watch(appVersionProvider).value;
    final palette = AppPalette.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: ContentWidthLimiter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Rise(
              child: Semantics(
                header: true,
                child: Text('Réglages', style: theme.textTheme.headlineLarge),
              ),
            ),
            const SizedBox(height: 20),
            _Section(
              index: 1,
              title: 'Apparence',
              padded: true,
              children: [
                SegmentedChoice<ThemeMode>(
                  semanticLabel: 'Thème',
                  selected: themeMode,
                  onChanged: ref.read(themeProvider.notifier).setTheme,
                  options: const [
                    SegmentOption(ThemeMode.light, 'Clair'),
                    SegmentOption(ThemeMode.dark, 'Sombre'),
                    SegmentOption(ThemeMode.system, 'Système'),
                  ],
                ),
                const SizedBox(height: 14),
                MergeSemantics(
                  child: Row(
                    children: [
                      Expanded(
                        child: _RowText(
                          title: 'Couleurs du système',
                          subtitle:
                              'Remplace le violet par les couleurs de ton fond '
                              'd\'écran (Android 12 et plus).',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Switch(
                        value: dynamicColor,
                        onChanged: ref
                            .read(dynamicColorEnabledProvider.notifier)
                            .setEnabled,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            _Section(
              index: 2,
              title: 'Confidentialité',
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(
                        icon: Icons.verified_user_outlined,
                        background: palette.okBackground,
                        foreground: palette.ok,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: _RowText(
                          title: 'Tes photos restent sur ton téléphone',
                          subtitle:
                              'Le détourage se fait hors connexion. Aucune '
                              'photo n\'est envoyée.',
                        ),
                      ),
                    ],
                  ),
                ),
                _LinkRow(
                  icon: Icons.campaign_outlined,
                  title: 'Publicité et suivi',
                  subtitle: 'Gérer dans les réglages du téléphone',
                  onTap: PermissionService.openDeviceSettings,
                ),
              ],
            ),
            _Section(
              index: 3,
              title: 'Aide',
              children: [
                _LinkRow(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'Conseils pour un bon détourage',
                  first: true,
                  onTap: () => showCutoutTipsSheet(context),
                ),
              ],
            ),
            _Section(
              index: 4,
              title: 'À propos',
              children: [
                _LinkRow(
                  icon: Icons.favorite_outline_rounded,
                  title: 'Recommander ${AppConfig.appName}',
                  subtitle: 'Envoie le lien de l\'app à quelqu\'un',
                  first: true,
                  onTap: () => ShareActions.shareApp(context),
                ),
                _LinkRow(
                  icon: Icons.star_outline_rounded,
                  title: 'Noter l\'app',
                  subtitle: 'Sur le Play Store',
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.appStoreLink),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                _LinkRow(
                  icon: Icons.description_outlined,
                  title: 'Licences',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConfig.appName,
                    applicationVersion: version,
                  ),
                ),
                _Divided(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      version == null
                          ? AppConfig.appName
                          : '${AppConfig.appName} · version $version',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final int index;
  final String title;
  final List<Widget> children;
  final bool padded;

  const _Section({
    required this.index,
    required this.title,
    required this.children,
    this.padded = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Rise(
      delay: Rise.step(index),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel(title, padding: const EdgeInsets.fromLTRB(4, 0, 0, 8)),
            Container(
              clipBehavior: Clip.antiAlias,
              padding: padded ? const EdgeInsets.all(14) : null,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorScheme.outline),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowText extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _RowText({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 13,
              height: 1.35,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// A row separated from the previous one by a soft hairline.
class _Divided extends StatelessWidget {
  final Widget child;

  const _Divided({required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: AppPalette.of(context).soft)),
    ),
    child: child,
  );
}

class _LinkRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool first;

  const _LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.first = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              IconTile(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: _RowText(title: title, subtitle: subtitle),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
    return first ? row : _Divided(child: row);
  }
}
