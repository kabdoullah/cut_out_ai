# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CutOut AI is a Flutter application that removes image backgrounds using **on-device** AI (ONNX Runtime) — no server, no API key, no network required. The app supports camera/gallery image selection, on-device background removal, custom background color/image compositing on the result, local gallery management ("Mes créations"), and an ID photo module (face check with on-device ML Kit, framing to each document's format, print sheet PDF).

## Development Commands

```bash
flutter pub get
flutter run                       # No API key or --dart-define needed
flutter analyze                   # Linting (flutter_lints)
flutter test                      # Run tests
flutter build apk
```

Note: `riverpod_lint` is a dev dependency in `pubspec.yaml` but is **not** wired into `analysis_options.yaml` (no `plugins:` section) — `flutter analyze` only runs `flutter_lints` today. There is no `custom_lint` step anymore.

## Architecture

### On-device ML pipeline (no cloud API)
Background removal runs entirely on-device via `image_background_remover` (wraps `flutter_onnxruntime`). There is no network call, no Remove.bg, no Dio/HTTP client anywhere in the app.

- The ONNX model is loaded **once** at startup in `main()` via `LocalMlBackgroundRemovalService.initialize()`, before `runApp`. Subsequent processing reuses the already-loaded model.
- `LocalMlBackgroundRemovalService` (`lib/core/services/local_ml_background_removal_service.dart`) implements the `BackgroundRemovalService` interface (`lib/core/services/background_removal_service.dart`):
  1. Reads image bytes, enforces `AppConfig.maxImageSizeMB` (10MB)
  2. Runs ONNX inference on the **main isolate** via `BackgroundRemover.instance.removeBg(bytes)` — this call returns a `ui.Image` and must not be moved off the main isolate
  3. Exports raw RGBA (`ui.ImageByteFormat.rawRgba`) from the `ui.Image`, then hands the raw bytes to a background `Isolate.run` for PNG (DEFLATE) encoding, keeping the main thread free
- Swapping in a different removal backend means implementing `BackgroundRemovalService` and rebinding it in `imageProcessingServiceProvider` (`lib/core/services/image_processing_service.dart`) — nothing else in the data flow needs to change.

### State Management (Riverpod 3.0)
- Uses Riverpod 3.0 `Notifier`/`NotifierProvider` syntax throughout (not legacy `StateNotifier`)
- **`imageViewModelProvider`** (`lib/features/image_processing/providers/image_view_model.dart`) is the central state store — all image operations go through `ImageViewModel`
- **`themeProvider`** (`lib/features/theme/providers/theme_provider.dart`) manages light/dark/system theme with `SharedPreferences` persistence
- Note: the app defines its own `ThemeMode` enum that conflicts with Flutter's. In `main.dart`, this is resolved with a `hide ThemeMode` import alias

### Navigation (GoRouter)
Routes are defined as constants in `AppRoutes` (`lib/core/router/app_router.dart`). A `StatefulShellRoute.indexedStack` holds the three tabs — Studio (`/`), Créations (`/creations`), Réglages (`/settings`) — inside `AppShell` (`lib/features/shell/app_shell.dart`, custom bottom bar). Tab pages have **no Scaffold of their own** (the shell provides it, so toasts sit above the bar). Flows are pushed on the root navigator, above the shell, which hides the bar: `/processing`, `/result`, `/creation?id=`, `/id-photo`. The `AppRouterExtension` on `BuildContext` provides:
- `context.goToHome()`, `context.goToGallery()` — switch tab, dropping any pushed flow
- `context.pushToProcessing(imagePath)` / `replaceWithProcessing(imagePath)` — encodes params as URI query strings
- `context.pushToResult({originalPath, processedPath, imageId})` / `context.replaceWithResult(...)` — result route also carries `imageId` so the result page can write back an updated `processedPath` (e.g. after background compositing) via `ImageViewModel.updateProcessedPath`
- `context.pushToCreation(imageId)`, `context.pushToIdPhoto()`, `context.popOrGoHome()`

### Data Flow
1. Studio / Créations / Result call `startCutout(context, ref, source)` (`lib/features/image_processing/start_cutout.dart`): picks through `PhotoPickerService` (camera permission handled there; a refusal opens the camera-denied sheet), fires `ImageViewModel.processImage(imagePath, imageName)` **without awaiting**, and pushes (or replaces with) `ProcessingPage`
2. `ImageViewModel.processImage`:
   - First persists the picker's transient cache file into permanent app storage via `ImageProcessingService.persistOriginalImage` (picker paths can be purged by the OS at any time — see doc comments in `FileService.persistOriginalImage`)
   - Creates an `AppImage`, adds it to state, marks it `processing`
   - Calls `ImageProcessingService.removeBackground(onStage:)` → `LocalMlBackgroundRemovalService` (ONNX inference) → `FileService.saveProcessedImage()`; each `RemovalStage` (preparing / removing / encoding) is mirrored in `AppState.processingStage`
   - Marks the image `completed`/`failed` (`AppState.failure`: `ProcessingFailure.tooLarge(sizeMB)` or `.failed()`) and persists state via `StorageService`; `retryProcessing(imageId)` reruns in place
3. `ProcessingPage` renders stage/failure from `AppState` and, on completion, replaces itself with `ResultPage` (`originalPath`, `processedPath`, `imageId` query params)
4. On `ResultPage`, background selection and the share/save commands live in `ResultViewModel` (`lib/features/result/providers/result_view_model.dart`, an auto-dispose family `Notifier` keyed by `(processedPath, imageId)`); it also keeps the last picked background image (`pickedImageBytes`) and the `isSaving`/`isSaved` status (any background change resets `isSaved`). The page only handles dialogs/toasts. Colors: 8 soft tones in direct access, the rest in the "Plus de couleurs" sheet (`BackgroundPalettes`). Compositing happens off the main thread in `FileService.applyBackgroundColor`/`applyBackgroundImage` (decode → composite → PNG-encode inside `Isolate.run`). Saving with a background selected re-composites, writes a new file, and updates the stored `AppImage.processedPath` via `updateProcessedPath`
5. `GalleryPage` ("Mes créations") reads from `completedImagesProvider` and groups by date with `groupCreationsByDate` (`lib/features/gallery/models/creation_sections.dart`); a tile opens `CreationPage` (share / delete)

### Photo d'identité module (`lib/features/id_photo/`)
A single `IdPhotoPage` (one route, `AnimatedSwitcher` over `views/`) driven by `IdPhotoViewModel` (auto-dispose `Notifier`, `IdStep`: intro → country → document → capture → analysis → check → preview → sheet → export). System back = previous step, choices kept; changing country resets the document; digital formats skip the sheet.
- **Catalog**: `assets/id_photo/catalog.json` (countries, documents, versions, formats) loaded by `idCatalogProvider`. The data is **sample data from the design — verify against the administrations before relying on it**
- **Analysis** (`FaceAnalysisService`): EXIF-normalized JPEG in app support storage (`Isolate.run`), Google ML Kit face detection (on-device, bundled model), Laplacian-variance sharpness. Rules live in the pure `evaluateFace` (`models/face_check.dart`); thresholds in `FaceCheckThresholds`
- **Composition** (`IdPhotoComposer`), in two steps: `prepareSubject` (the costly part, once per photo: background removed via the same `BackgroundRemovalService`, inference on the main isolate — or the photo kept as is when the format sets `keepBackground`, e.g. France) then `render` (`renderIdPhoto` in `Isolate.run`: rotation about the face, crop from `idCropRect`, chosen background, exact pixel size). The analysis levels the eyes automatically (`autoStraightenAngle`, ML Kit eye landmarks, up to ±20°); on the preview, `IdAdjustCard` lets the user fine-tune the angle and pick the background (`idBackgroundOptions`: the document's recommended one first), each change re-rendering only. A kept background's luminance is checked
- **Export** (`IdExportService`): photo to the gallery (JPEG/PNG), print sheet PDF (`SheetLayout`: 10 mm margins, 4 mm gaps) shared/printed via `printing`, or saved in the app documents folder
- An unfinished photo is kept by `IdDraftStore` (SharedPreferences) and offered on the intro ("Reprendre")
- No ads anywhere in this module

### Core Services (all exposed as Riverpod providers except the static ones noted)
- **`imageProcessingServiceProvider`** — composes `BackgroundRemovalService` (currently `LocalMlBackgroundRemovalService`) + `FileService`
- **`fileServiceProvider`** — saves processed/original images to the app documents directory; also does background color/image compositing
- **`storageServiceProvider`** — persists `List<AppImage>` to `SharedPreferences` as JSON (encode/decode offloaded to `Isolate.run`); auto-clears storage if corrupted JSON is detected on load
- **`GalleryService`** (static, not a provider) — saves images to the system gallery via `gal`, which handles its own access (`Gal.hasPermission`/`requestPermission`, with `toAlbum: true`); no media-read permission is involved. `GalleryException.permissionDenied` / `.storageFull` drive the error toasts
- **Stickers** — `FileService.createSticker` runs `StickerRenderer.render` (`lib/core/services/sticker_renderer.dart`: trim, white outline via an exact distance transform, transparent PNG, max 1024 px) in `Isolate.run`; the "Sticker" sheet (`lib/features/result/widgets/sticker_sheet.dart`, opened from the result and creation pages) saves, copies or shares it
- **`ClipboardImageService`** — copies an image file to the clipboard through the `cutout_ai/clipboard` method channel (`MainActivity.kt`: FileProvider `${applicationId}.clipboard` on `cache/clipboard/`; `AppDelegate.swift`: `UIPasteboard`). `CopyImageOnLongPress` wires it to long presses (result stage, creation page, creation tiles); no app toast on Android 13+, where the system confirms
- **`photoPickerServiceProvider`** — `PhotoPickerService.pick(source)` returns `PickedPhoto` (`picked` / `cancelled` / `cameraDenied`); camera permission is requested there
- **`AdService`** (static) — banner (`BannerAdWidget`, labelled "Publicité") at the bottom of Studio and Créations only; the interstitial only when leaving the result screen, at most every 3 minutes (`showInterstitialIfDue`). Never on save, during processing, in sheets or in the ID module
- **`PermissionService`** (static, not a provider) — camera permission + opening app settings. There is deliberately **no gallery permission**: picking goes through the system photo picker (`image_picker`), and `READ_MEDIA_IMAGES/VIDEO/AUDIO` are stripped in `AndroidManifest.xml` (`tools:node="remove"`, `open_filex` declares them) to comply with Google Play's photo/video permissions policy — don't reintroduce them
- **`ShareService`** / `showShareSheet` + `ShareActions` (`lib/core/widgets/share_bottom_sheet.dart`) — share sheet (the cutout, all creations, recommend the app) with the failure toast

### Key Models
- **`AppImage`** (`lib/core/models/app_image.dart`) — immutable, `Equatable`, has `id` (timestamp-based), `originalPath`, `processedPath`, `status: AppImageStatus`
- **`AppState`** (`lib/core/models/app_state.dart`) — immutable Equatable state with extension methods (`startProcessing`, `completeProcessing`, `failProcessing`) that return new instances
- **`AppImageStatus`** — enum: `pending | processing | completed | failed`

### UI Infrastructure
- Sizes are plain logical pixels (no screen-size scaling); layouts adapt with `Breakpoints` / `ContentWidthLimiter` (`lib/core/utils/breakpoints.dart`), `Expanded`, `AspectRatio` and scroll views
- App-level wrapper in `main.dart` builder: `ErrorHandler` only (there is no connectivity banner/service — the app has no network dependency). There is no global loading overlay: `ProcessingPage` owns the processing UI
- Design tokens Material's `ColorScheme` has no slot for (mat, grid, soft, accent ink, ok/ko/"à vérifier" status colors, scrim) are in the `AppPalette` theme extension (`lib/core/theme/app_palette.dart`, read with `AppPalette.of(context)`), with `AppRadii` and `AppShadows`
- Shared building blocks in `lib/core/widgets/`: `AppToast.show` (dark toast with dot + action pill — use it instead of raw SnackBars), `showAppSheet` + `SheetTitle`/`SheetActionRow`/`SheetCancelButton`, `showConfirmDialog`, `SegmentedChoice`, `ProgressSteps`/`IndeterminateBar`, `Rise` (entrance motion), `SquareIconButton`, `IconTile`, `SectionLabel`. All motion respects reduce-motion (`MediaQuery.disableAnimations`)
- Visual identity ("atelier de découpe"): pages sit on `CuttingMat` (gridded background), cutouts are shown as die-cut stickers via `Sticker` (white outline from the child's dilated alpha — needs room around it inside clipping parents), transparency uses the themed `Checkerboard`, dashed cut lines use `CutLinePainter` — all in `lib/core/widgets/`. Violet is the only accent; type is Bricolage Grotesque (`AppTheme.textFont` / `AppTheme.displayFont` for the 96pt optical size)

## Configuration

- `lib/core/config/app_config.dart` — constants (10MB image size limit, Play Store link)
- `assets/id_photo/catalog.json` — ID photo formats per country/document (sample data, to verify)
- Assets: `assets/icons/` (app icon), `assets/splash/` (splash screen), `assets/fonts/` (Bricolage Grotesque, OFL — text and 96pt display cuts)
- Android splash screen configured manually per the [Android 12+ SplashScreen API](https://docs.flutter.dev/platform-integration/android/splash-screen) (no `flutter_native_splash` dependency): `android/app/src/main/res/{values,values-night}/styles.xml` (pre-Android 12 `windowBackground`) and `{values-v31,values-night-v31}/styles.xml` (`windowSplashScreenBackground`/`windowSplashScreenAnimatedIcon`/`windowSplashScreenIconBackgroundColor`). Edit the XML/drawables directly to change the splash — there's no generator step to rerun

## Platform Support
- Android: minSdk from Flutter default, targetSdk 36 (Play Store 2026 compliance)
- iOS: minimum deployment target 16.0 (required by `flutter_onnxruntime`; ML Kit face detection needs 15.5+). The ML Kit pods ship no arm64 simulator slice: run the ID module on a device or an x86_64/Rosetta simulator
- Web/desktop: configured but not primary targets
