import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../features/gallery/pages/creation_page.dart';
import '../../features/gallery/pages/gallery_page.dart';
import '../../features/home/pages/home_page.dart';
import '../../features/id_photo/pages/id_photo_page.dart';
import '../../features/image_processing/pages/processing_page.dart';
import '../../features/result/pages/result_page.dart';
import '../../features/settings/pages/settings_page.dart';
import '../../features/shell/app_shell.dart';

// Routes constantes pour éviter les erreurs de typo
class AppRoutes {
  // Les trois sections, sous la barre de navigation.
  static const String home = '/';
  static const String gallery = '/creations';
  static const String settings = '/settings';

  // Les parcours, en plein écran par-dessus (barre masquée).
  static const String processing = '/processing';
  static const String result = '/result';
  static const String creation = '/creation';
  static const String idPhoto = '/id-photo';
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

// Configuration du router principal
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true, // Pour le debug en développement

  routes: [
    // Studio · Créations · Réglages — chaque onglet garde sa pile.
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              name: 'home',
              builder: (context, state) => const HomePage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.gallery,
              name: 'gallery',
              builder: (context, state) => const GalleryPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              name: 'settings',
              builder: (context, state) => const SettingsPage(),
            ),
          ],
        ),
      ],
    ),

    // Détourage (avec paramètre image)
    GoRoute(
      path: AppRoutes.processing,
      name: 'processing',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final imagePath = state.uri.queryParameters['imagePath'] ?? '';
        return ProcessingPage(imagePath: imagePath);
      },
    ),

    // Résultat (avec paramètres)
    GoRoute(
      path: AppRoutes.result,
      name: 'result',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final originalPath = state.uri.queryParameters['originalPath'] ?? '';
        final processedPath = state.uri.queryParameters['processedPath'] ?? '';
        final imageId = state.uri.queryParameters['imageId'] ?? '';
        return ResultPage(
          originalImagePath: originalPath,
          processedImagePath: processedPath,
          imageId: imageId,
        );
      },
    ),

    // Une création, en grand
    GoRoute(
      path: AppRoutes.creation,
      name: 'creation',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          CreationPage(imageId: state.uri.queryParameters['id'] ?? ''),
    ),

    // Module Photo d'identité
    GoRoute(
      path: AppRoutes.idPhoto,
      name: 'id-photo',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const IdPhotoPage(),
    ),
  ],

  // Gestion des erreurs de navigation
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(
      title: const Text('Page introuvable'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Retour au Studio',
        onPressed: () => context.go(AppRoutes.home),
      ),
    ),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cette page n\'existe pas',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Retour au Studio'),
            ),
          ],
        ),
      ),
    ),
  ),
);

String _resultLocation(String originalPath, String processedPath, String id) =>
    '${AppRoutes.result}?originalPath=${Uri.encodeComponent(originalPath)}'
    '&processedPath=${Uri.encodeComponent(processedPath)}'
    '&imageId=${Uri.encodeComponent(id)}';

// Extensions pour simplifier la navigation
extension AppRouterExtension on BuildContext {
  // Onglets (remplacent la pile : on quitte le parcours en cours)
  void goToHome() => go(AppRoutes.home);
  void goToGallery() => go(AppRoutes.gallery);

  // Parcours (empilés par-dessus les onglets)
  void pushToProcessing(String imagePath) {
    push('${AppRoutes.processing}?imagePath=${Uri.encodeComponent(imagePath)}');
  }

  /// Starts over from the processing screen (e.g. "Choisir une autre photo").
  void replaceWithProcessing(String imagePath) {
    pushReplacement(
      '${AppRoutes.processing}?imagePath=${Uri.encodeComponent(imagePath)}',
    );
  }

  void pushToResult({
    required String originalPath,
    required String processedPath,
    required String imageId,
  }) => push(_resultLocation(originalPath, processedPath, imageId));

  // Navigation avec remplacement (pour éviter le retour)
  void replaceWithResult({
    required String originalPath,
    required String processedPath,
    required String imageId,
  }) => pushReplacement(_resultLocation(originalPath, processedPath, imageId));

  void pushToCreation(String imageId) =>
      push('${AppRoutes.creation}?id=${Uri.encodeComponent(imageId)}');

  void pushToIdPhoto() => push(AppRoutes.idPhoto);

  // Méthodes de retour
  void popOrGoHome() {
    if (canPop()) {
      pop();
    } else {
      go(AppRoutes.home);
    }
  }
}
