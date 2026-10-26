import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/file_service.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/services/image_processing_service.dart';
import '../../image_processing/providers/image_view_model.dart';

typedef ResultArgs = ({String processedPath, String imageId});

/// Background chosen on the result page. Color and image are mutually
/// exclusive — selecting one clears the other.
class ResultState extends Equatable {
  final Color? backgroundColor;
  final Uint8List? backgroundImageBytes;

  const ResultState({this.backgroundColor, this.backgroundImageBytes});

  bool get hasBackground =>
      backgroundColor != null || backgroundImageBytes != null;

  @override
  List<Object?> get props => [backgroundColor, backgroundImageBytes];
}

class ResultViewModel extends Notifier<ResultState> {
  ResultViewModel(this._args);

  final ResultArgs _args;

  @override
  ResultState build() => const ResultState();

  void selectBackgroundColor(Color? color) {
    state = ResultState(backgroundColor: color);
  }

  void selectBackgroundImage(Uint8List? bytes) {
    state = ResultState(backgroundImageBytes: bytes);
  }

  /// Returns the path to share: the processed image as-is, or a temp file
  /// composited with the selected background.
  Future<String> prepareShareFile() async {
    if (!state.hasBackground) return _args.processedPath;
    final fileService = ref.read(fileServiceProvider);
    final composited = await _composite(fileService, state);
    return fileService.saveTempImage(composited, 'cutout_share');
  }

  /// Saves the result to the system gallery and returns the saved file path.
  /// With a background selected, the composited image is also persisted and
  /// becomes the stored `processedPath` of the image.
  ///
  /// Throws [GalleryException] on permission issues.
  Future<String> saveToGallery() async {
    // Read dependencies before any await: the page may be popped (and this
    // auto-disposed notifier torn down) while the save is in flight.
    final fileService = ref.read(fileServiceProvider);
    final imageViewModel = ref.read(imageViewModelProvider.notifier);
    final selection = state;

    bool success;
    String savedPath = _args.processedPath;
    if (selection.hasBackground) {
      final composited = await _composite(fileService, selection);
      final prefix = selection.backgroundImageBytes != null ? 'bg_img' : 'bg';
      savedPath = await fileService.saveProcessedImage(
        composited,
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}',
      );
      if (_args.imageId.isNotEmpty) {
        await imageViewModel.updateProcessedPath(_args.imageId, savedPath);
      }
      success = await GalleryService.saveImageBytesToGallery(composited);
    } else {
      success = await GalleryService.saveImageToGallery(_args.processedPath);
    }

    if (!success) throw Exception('Échec de la sauvegarde');

    AdService.showInterstitialAd();
    return savedPath;
  }

  Future<Uint8List> _composite(FileService fileService, ResultState selection) {
    final imageBytes = selection.backgroundImageBytes;
    if (imageBytes != null) {
      return fileService.applyBackgroundImage(_args.processedPath, imageBytes);
    }
    return fileService.applyBackgroundColor(
      _args.processedPath,
      selection.backgroundColor!,
    );
  }
}

final resultViewModelProvider = NotifierProvider.autoDispose
    .family<ResultViewModel, ResultState, ResultArgs>(ResultViewModel.new);
