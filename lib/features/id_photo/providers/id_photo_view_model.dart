import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/photo_picker_service.dart';
import '../models/face_check.dart';
import '../models/id_catalog.dart';
import '../models/id_sheet.dart';
import '../services/face_analysis_service.dart';
import '../services/id_catalog_repository.dart';
import '../services/id_draft_store.dart';
import '../services/id_export_service.dart';
import '../services/id_photo_composer.dart';

/// Screens of the "Photo d'identité" flow, in order.
enum IdStep {
  intro,
  country,
  document,
  capture,
  analysis,
  check,
  preview,
  sheet,
  export;

  static const names = ['Pays', 'Document', 'Photo', 'Vérification', 'Export'];

  /// Position in the 5-step header (1–5), null on the intro.
  int? get progress => switch (this) {
    intro => null,
    country => 1,
    document => 2,
    capture || analysis || check => 3,
    preview => 4,
    sheet || export => 5,
  };

  /// Where "back" leads, choices kept. Null leaves the module.
  IdStep? get previous => switch (this) {
    intro => null,
    country => intro,
    document => country,
    capture => document,
    analysis || check || preview => capture,
    sheet || export => preview,
  };
}

/// Stages shown while the photo is analyzed.
const idAnalysisStages = [
  'Analyse de la photo',
  'Détection du visage',
  'Vérification du cadrage',
  'Préparation de la photo',
];

/// An export in progress.
enum IdExportTask { photo, pdf, share, print }

class IdPhotoState extends Equatable {
  final IdStep step;

  /// An unfinished photo, offered on the intro.
  final IdDraft? resumable;
  final String? countryCode;
  final String? documentId;
  final String? variantId;
  final String query;
  final bool cameraDenied;

  /// Index in [idAnalysisStages]; equals its length once done.
  final int analysisStage;
  final bool analysisFailed;

  /// The photo being analyzed, as picked (shown during the analysis).
  final String? pickedPath;
  final FaceVerdict? verdict;
  final ComposedIdPhoto? photo;

  /// The user went on despite the issues found: position and quality are
  /// "à vérifier".
  final bool continuedAnyway;

  /// Rotation applied to level the photo (degrees), and the automatic one.
  final double angle;
  final double autoAngle;

  /// Chosen background; null keeps the document's recommended one.
  final Color? background;

  /// The photo is being re-rendered (new angle or background).
  final bool recomposing;
  final IdPaper paper;
  final bool landscape;

  /// Photos requested on the sheet (clamped to the page's capacity).
  final int requestedCount;
  final bool asJpeg;
  final IdExportTask? exporting;
  final IdExportFailure? exportFailure;

  const IdPhotoState({
    this.step = IdStep.intro,
    this.resumable,
    this.countryCode,
    this.documentId,
    this.variantId,
    this.query = '',
    this.cameraDenied = false,
    this.analysisStage = 0,
    this.analysisFailed = false,
    this.pickedPath,
    this.verdict,
    this.photo,
    this.continuedAnyway = false,
    this.angle = 0,
    this.autoAngle = 0,
    this.background,
    this.recomposing = false,
    this.paper = IdPaper.a4,
    this.landscape = false,
    this.requestedCount = 8,
    this.asJpeg = true,
    this.exporting,
    this.exportFailure,
  });

  IdPhotoState copyWith({
    IdStep? step,
    IdDraft? Function()? resumable,
    String? Function()? countryCode,
    String? Function()? documentId,
    String? Function()? variantId,
    String? query,
    bool? cameraDenied,
    int? analysisStage,
    bool? analysisFailed,
    String? pickedPath,
    FaceVerdict? Function()? verdict,
    ComposedIdPhoto? Function()? photo,
    bool? continuedAnyway,
    double? angle,
    double? autoAngle,
    Color? Function()? background,
    bool? recomposing,
    IdPaper? paper,
    bool? landscape,
    int? requestedCount,
    bool? asJpeg,
    IdExportTask? Function()? exporting,
    IdExportFailure? Function()? exportFailure,
  }) => IdPhotoState(
    step: step ?? this.step,
    resumable: resumable != null ? resumable() : this.resumable,
    countryCode: countryCode != null ? countryCode() : this.countryCode,
    documentId: documentId != null ? documentId() : this.documentId,
    variantId: variantId != null ? variantId() : this.variantId,
    query: query ?? this.query,
    cameraDenied: cameraDenied ?? this.cameraDenied,
    analysisStage: analysisStage ?? this.analysisStage,
    analysisFailed: analysisFailed ?? this.analysisFailed,
    pickedPath: pickedPath ?? this.pickedPath,
    verdict: verdict != null ? verdict() : this.verdict,
    photo: photo != null ? photo() : this.photo,
    continuedAnyway: continuedAnyway ?? this.continuedAnyway,
    angle: angle ?? this.angle,
    autoAngle: autoAngle ?? this.autoAngle,
    background: background != null ? background() : this.background,
    recomposing: recomposing ?? this.recomposing,
    paper: paper ?? this.paper,
    landscape: landscape ?? this.landscape,
    requestedCount: requestedCount ?? this.requestedCount,
    asJpeg: asJpeg ?? this.asJpeg,
    exporting: exporting != null ? exporting() : this.exporting,
    exportFailure: exportFailure != null ? exportFailure() : this.exportFailure,
  );

  @override
  List<Object?> get props => [
    step,
    resumable,
    countryCode,
    documentId,
    variantId,
    query,
    cameraDenied,
    analysisStage,
    analysisFailed,
    pickedPath,
    verdict,
    photo,
    continuedAnyway,
    angle,
    autoAngle,
    background,
    recomposing,
    paper,
    landscape,
    requestedCount,
    asJpeg,
    exporting,
    exportFailure,
  ];
}

/// The selection resolved against the catalog.
class IdSelection {
  final IdCountry? country;
  final IdDocument? document;
  final IdVariant? variant;

  const IdSelection(this.country, this.document, this.variant);

  /// The format to produce, once document (and version) are chosen.
  IdFormat? get format => document?.formatFor(variant?.id);

  /// "Passeport" or "Visa · Formulaire en ligne".
  String get documentLabel => [
    if (document != null) document!.name,
    if (variant != null) variant!.name,
  ].join(' · ');
}

class IdPhotoViewModel extends Notifier<IdPhotoState> {
  /// Bumped to discard an analysis that was cancelled or superseded.
  int _generation = 0;
  String? _lastPickedPath;

  /// Kept to re-render without running the background removal again.
  IdSubject? _subject;
  DetectedFace? _face;
  int _renderGeneration = 0;
  Future<void> Function()? _lastExport;

  @override
  IdPhotoState build() {
    Future.microtask(_loadDraft);
    return const IdPhotoState();
  }

  Future<void> _loadDraft() async {
    final draft = await ref.read(idDraftStoreProvider).load();
    if (ref.mounted && draft != null && state.step == IdStep.intro) {
      state = state.copyWith(resumable: () => draft);
    }
  }

  IdCatalog? get _catalog => ref.read(idCatalogProvider).value;

  IdSelection selectionIn(IdCatalog? catalog) {
    final country = catalog?.country(state.countryCode);
    final document = country?.document(state.documentId);
    return IdSelection(country, document, document?.variant(state.variantId));
  }

  IdSelection get _selection => selectionIn(_catalog);

  SheetLayout? sheetLayout() {
    final format = _selection.format;
    if (format == null || format.isDigital) return null;
    return SheetLayout(
      paper: state.paper,
      landscape: state.landscape,
      photoWidth: format.widthMm,
      photoHeight: format.heightMm,
    );
  }

  int sheetCount() {
    final layout = sheetLayout();
    if (layout == null) return 0;
    return state.requestedCount.clamp(1, layout.capacity);
  }

  // ── Navigation ─────────────────────────────────────────────────────────

  /// "Créer une photo": a new photo, from the country.
  void start() {
    _generation++;
    state = IdPhotoState(step: IdStep.country, resumable: state.resumable);
  }

  /// Back to the previous step, choices kept. False when leaving the module.
  bool back() {
    final previous = state.step.previous;
    if (previous == null) return false;
    if (state.step == IdStep.analysis) _generation++;
    state = state.copyWith(
      step: previous,
      exportFailure: () => null,
      analysisFailed: false,
    );
    return true;
  }

  void goTo(IdStep step) =>
      state = state.copyWith(step: step, exportFailure: () => null);

  // ── Resume ─────────────────────────────────────────────────────────────

  Future<void> resume() async {
    final draft = state.resumable;
    if (draft == null) return;
    state = IdPhotoState(
      step: IdStep.country,
      countryCode: draft.countryCode,
      documentId: draft.documentId,
      variantId: draft.variantId,
    );
    final selection = _selection;
    if (selection.country == null) return;
    if (selection.format == null) {
      state = state.copyWith(step: IdStep.document);
      return;
    }
    final photo = draft.photoPath;
    if (photo != null && File(photo).existsSync()) {
      await analyze(photo);
    } else {
      state = state.copyWith(step: IdStep.capture);
    }
  }

  Future<void> discardDraft() async {
    state = state.copyWith(resumable: () => null);
    await ref.read(idDraftStoreProvider).clear();
  }

  /// "Terminer": the photo is done, nothing left to resume.
  Future<void> finish() => ref.read(idDraftStoreProvider).clear();

  /// "Nouvelle photo d'identité": the flow starts over from the country,
  /// with the last country and document preselected.
  Future<void> restart() async {
    _generation++;
    _renderGeneration++;
    _subject = null;
    _face = null;
    _lastPickedPath = null;
    _lastExport = null;
    state = IdPhotoState(
      step: IdStep.country,
      countryCode: state.countryCode,
      documentId: state.documentId,
      variantId: state.variantId,
    );
    await ref.read(idDraftStoreProvider).clear();
  }

  Future<void> _saveDraft({String? photoPath}) async {
    final code = state.countryCode;
    if (code == null) return;
    await ref
        .read(idDraftStoreProvider)
        .save(
          IdDraft(
            countryCode: code,
            documentId: state.documentId,
            variantId: state.variantId,
            photoPath: photoPath,
          ),
        );
  }

  // ── Country & document ─────────────────────────────────────────────────

  void setQuery(String query) => state = state.copyWith(query: query);

  /// Changing country resets the document.
  void selectCountry(String code) {
    if (code == state.countryCode) return;
    state = state.copyWith(
      countryCode: () => code,
      documentId: () => null,
      variantId: () => null,
    );
    _saveDraft();
  }

  void selectDocument(String id) {
    if (id == state.documentId) return;
    state = state.copyWith(documentId: () => id, variantId: () => null);
    _saveDraft();
  }

  void selectVariant(String id) {
    state = state.copyWith(variantId: () => id);
    _saveDraft();
  }

  // ── Photo & analysis ───────────────────────────────────────────────────

  /// Picks a portrait (front camera by default) and analyzes it.
  Future<void> pickPhoto(ImageSource source) async {
    final picked = await ref
        .read(photoPickerServiceProvider)
        .pick(source, preferredCamera: CameraDevice.front);
    if (!ref.mounted) return;
    switch (picked.outcome) {
      case PickOutcome.cancelled:
        return;
      case PickOutcome.cameraDenied:
        state = state.copyWith(cameraDenied: true);
      case PickOutcome.picked:
        state = state.copyWith(cameraDenied: false);
        await analyze(picked.path!);
    }
  }

  Future<void> analyze(String path) async {
    final format = _selection.format;
    if (format == null) return;
    final generation = ++_generation;
    bool current() => ref.mounted && generation == _generation;
    _lastPickedPath = path;
    state = state.copyWith(
      step: IdStep.analysis,
      analysisStage: 0,
      analysisFailed: false,
      pickedPath: path,
      verdict: () => null,
      photo: () => null,
      continuedAnyway: false,
    );

    final analysis = ref.read(faceAnalysisServiceProvider);
    final composer = ref.read(idPhotoComposerProvider);
    try {
      final PreparedPhoto prepared;
      try {
        prepared = await analysis.prepare(path);
      } on UnreadablePhotoException {
        if (current()) {
          _showVerdict(const FaceVerdict.rejected(IdRejection.unusable));
        }
        return;
      }
      if (!current()) return;
      state = state.copyWith(analysisStage: 1);

      final faces = await analysis.detectFaces(prepared.path);
      if (!current()) return;
      state = state.copyWith(analysisStage: 2);

      final sharpness = faces.length == 1
          ? await analysis.measureSharpness(prepared.path, faces.single.box)
          : null;
      if (!current()) return;
      final verdict = evaluateFace(
        imageWidth: prepared.width,
        imageHeight: prepared.height,
        faces: faces,
        sharpness: sharpness,
      );
      if (verdict.isRejected) {
        _showVerdict(verdict);
        return;
      }
      state = state.copyWith(analysisStage: 3);

      final face = verdict.face!;
      final subject = await composer.prepareSubject(
        photoPath: prepared.path,
        keepBackground: format.keepBackground,
      );
      if (!current()) return;
      final angle = autoStraightenAngle(face);
      final photo = await composer.render(
        subject: subject,
        face: face,
        format: format,
        angleDegrees: angle,
        background: format.background,
      );
      if (!current()) return;
      _subject = subject;
      _face = face;
      state = state.copyWith(
        angle: angle,
        autoAngle: angle,
        background: () => null,
      );
      _showVerdict(verdict, photo: photo);
      await _saveDraft(photoPath: prepared.path);
    } catch (_) {
      if (current()) state = state.copyWith(analysisFailed: true);
    }
  }

  void _showVerdict(FaceVerdict verdict, {ComposedIdPhoto? photo}) {
    state = state.copyWith(
      step: IdStep.check,
      analysisStage: idAnalysisStages.length,
      verdict: () => verdict,
      photo: () => photo,
    );
  }

  Future<void> retryAnalysis() async {
    final path = _lastPickedPath;
    if (path != null) await analyze(path);
  }

  void cancelAnalysis() {
    _generation++;
    state = state.copyWith(step: IdStep.capture, analysisFailed: false);
  }

  /// "Voir ma photo d'identité" / "Continuer quand même".
  void showPreview({required bool continuedAnyway}) => state = state.copyWith(
    step: IdStep.preview,
    continuedAnyway: continuedAnyway,
  );

  // ── Adjustments ────────────────────────────────────────────────────────

  /// While dragging: shows the value, renders on [commitAngle].
  void setAngle(double angle) => state = state.copyWith(angle: angle);

  Future<void> commitAngle() => _rerender();

  Future<void> resetAngle() async {
    state = state.copyWith(angle: state.autoAngle);
    await _rerender();
  }

  /// [color] null goes back to the document's recommended background.
  Future<void> selectBackground(Color? color) async {
    state = state.copyWith(background: () => color);
    await _rerender();
  }

  Future<void> _rerender() async {
    final subject = _subject, face = _face, format = _selection.format;
    if (subject == null || face == null || format == null) return;
    final generation = ++_renderGeneration;
    state = state.copyWith(recomposing: true);
    try {
      final photo = await ref
          .read(idPhotoComposerProvider)
          .render(
            subject: subject,
            face: face,
            format: format,
            angleDegrees: state.angle,
            background: state.background ?? format.background,
          );
      if (!ref.mounted || generation != _renderGeneration) return;
      state = state.copyWith(photo: () => photo, recomposing: false);
    } catch (_) {
      // Keep the previous photo.
      if (ref.mounted && generation == _renderGeneration) {
        state = state.copyWith(recomposing: false);
      }
    }
  }

  // ── Sheet & export ─────────────────────────────────────────────────────

  void setPaper(IdPaper paper) => state = state.copyWith(paper: paper);
  void setLandscape(bool landscape) =>
      state = state.copyWith(landscape: landscape);

  void changeCount(int delta) {
    final layout = sheetLayout();
    if (layout == null) return;
    state = state.copyWith(
      requestedCount: (sheetCount() + delta).clamp(1, layout.capacity),
    );
  }

  void fillSheet() {
    final layout = sheetLayout();
    if (layout != null) {
      state = state.copyWith(requestedCount: layout.capacity);
    }
  }

  void setJpeg(bool asJpeg) => state = state.copyWith(asJpeg: asJpeg);

  void dismissExportFailure() =>
      state = state.copyWith(exportFailure: () => null);

  Future<void> retryExport() async {
    dismissExportFailure();
    await _lastExport?.call();
  }

  /// Saves the photo alone to the gallery. True on success.
  Future<bool> savePhoto() async {
    final png = state.photo?.png;
    if (png == null) return false;
    final asJpeg = state.asJpeg;
    return _export(
      IdExportTask.photo,
      () => ref.read(idExportServiceProvider).savePhoto(png, asJpeg: asJpeg),
    );
  }

  /// Saves the sheet as a PDF; returns its path, or null on failure.
  Future<String?> savePdf() async {
    String? path;
    final ok = await _export(IdExportTask.pdf, () async {
      final service = ref.read(idExportServiceProvider);
      path = await service.savePdf(await _buildPdf());
    });
    return ok ? path : null;
  }

  Future<bool> sharePdf() => _export(IdExportTask.share, () async {
    final service = ref.read(idExportServiceProvider);
    await service.sharePdf(await _buildPdf());
  });

  Future<bool> printPdf() => _export(IdExportTask.print, () async {
    final service = ref.read(idExportServiceProvider);
    await service.printPdf(await _buildPdf());
  });

  Future<void> openFile(String path) =>
      ref.read(idExportServiceProvider).openFile(path);

  Future<Uint8List> _buildPdf() {
    final layout = sheetLayout();
    final png = state.photo?.png;
    if (layout == null || png == null) {
      throw const IdExportException(IdExportFailure.failed);
    }
    return ref
        .read(idExportServiceProvider)
        .buildSheetPdf(layout: layout, count: sheetCount(), photo: png);
  }

  Future<bool> _export(IdExportTask task, Future<void> Function() run) async {
    if (state.exporting != null) return false;
    _lastExport = () => _export(task, run);
    state = state.copyWith(exporting: () => task, exportFailure: () => null);
    try {
      await run();
      if (ref.mounted) state = state.copyWith(exporting: () => null);
      return true;
    } on IdExportException catch (e) {
      _fail(e.failure);
    } catch (_) {
      _fail(IdExportFailure.failed);
    }
    return false;
  }

  void _fail(IdExportFailure failure) {
    if (!ref.mounted) return;
    state = state.copyWith(exporting: () => null, exportFailure: () => failure);
  }
}

final idPhotoViewModelProvider =
    NotifierProvider.autoDispose<IdPhotoViewModel, IdPhotoState>(
      IdPhotoViewModel.new,
    );
