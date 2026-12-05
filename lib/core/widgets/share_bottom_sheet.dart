import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../services/share_service.dart';
import 'app_sheet.dart';
import 'app_toast.dart';

/// The "Partager" sheet: the cutout, all creations, or the app itself.
///
/// [prepareImage] resolves the file to share for "La découpe" (it may have
/// to composite the chosen background first); leave it null to hide that
/// row. [allImagePaths] feeds "Toutes mes découpes".
Future<void> showShareSheet(
  BuildContext context, {
  Future<String> Function()? prepareImage,
  String imageSubtitle = 'L\'image sans son fond',
  List<String> allImagePaths = const [],
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Partager'),
        if (prepareImage != null)
          SheetActionRow(
            icon: Icons.image_outlined,
            title: 'La découpe',
            subtitle: imageSubtitle,
            onTap: () {
              Navigator.of(sheetContext).pop();
              ShareActions.run(
                context,
                () async => ShareService.shareImage(await prepareImage()),
              );
            },
          ),
        if (allImagePaths.isNotEmpty)
          SheetActionRow(
            icon: Icons.photo_library_outlined,
            title: 'Toutes mes découpes',
            subtitle: ShareActions.countLabel(allImagePaths.length),
            onTap: () {
              Navigator.of(sheetContext).pop();
              ShareActions.shareAll(context, allImagePaths);
            },
          ),
        SheetActionRow(
          icon: Icons.favorite_outline_rounded,
          title: 'Recommander ${AppConfig.appName}',
          subtitle: 'Envoie le lien de l\'app à quelqu\'un',
          onTap: () {
            Navigator.of(sheetContext).pop();
            ShareActions.shareApp(context);
          },
        ),
        const SheetCancelButton(),
      ],
    ),
  );
}

/// Share commands with the design's failure toast ("Réessayer").
class ShareActions {
  ShareActions._();

  static String countLabel(int count) =>
      count > 1 ? '$count images en une fois' : '1 image';

  static Future<void> shareAll(BuildContext context, List<String> paths) =>
      run(context, () => ShareService.shareImages(paths));

  static Future<void> shareApp(BuildContext context) => run(
    context,
    () => ShareService.shareText(
      'Découvre ${AppConfig.appName} : le fond de tes photos disparaît en '
      'quelques secondes, directement sur ton téléphone, même hors '
      'connexion.\n\n${AppConfig.appStoreLink}',
      subject: 'Découvre ${AppConfig.appName}',
    ),
  );

  /// Runs [share]; on failure shows the toast, whose action retries.
  static Future<void> run(
    BuildContext context,
    Future<Object?> Function() share,
  ) async {
    try {
      await share();
    } catch (_) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        message: 'Le partage n\'a pas abouti.',
        kind: ToastKind.error,
        actionLabel: 'Réessayer',
        onAction: () => run(context, share),
      );
    }
  }
}
