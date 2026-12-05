import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/services/gallery_service.dart';
import '../models/id_sheet.dart';

/// Why an export failed, as the export screen explains it.
enum IdExportFailure { failed, storageFull, galleryDenied }

class IdExportException implements Exception {
  final IdExportFailure failure;

  const IdExportException(this.failure);
}

/// Saves the photo to the gallery and builds, shares, prints and saves the
/// print sheet as a PDF.
class IdExportService {
  static const _enospc = 28;

  Future<void> savePhoto(Uint8List png, {required bool asJpeg}) async {
    try {
      final bytes = asJpeg
          ? await Isolate.run(
              () => Uint8List.fromList(
                img.encodeJpg(img.decodePng(png)!, quality: 95),
              ),
            )
          : png;
      await GalleryService.saveImageBytesToGallery(
        bytes,
        name: 'Photo_identite_${DateTime.now().millisecondsSinceEpoch}',
        extension: asJpeg ? 'jpg' : 'png',
      );
    } on GalleryException catch (e) {
      throw IdExportException(
        e.storageFull
            ? IdExportFailure.storageFull
            : e.permissionDenied
            ? IdExportFailure.galleryDenied
            : IdExportFailure.failed,
      );
    } on FileSystemException catch (e) {
      throw IdExportException(_fromFileSystem(e));
    }
  }

  Future<Uint8List> buildSheetPdf({
    required SheetLayout layout,
    required int count,
    required Uint8List photo,
  }) async {
    final image = pw.MemoryImage(photo);
    final doc = pw.Document(title: 'Planche photos d\'identité');
    const mm = PdfPageFormat.mm;
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          layout.pageWidth * mm,
          layout.pageHeight * mm,
        ),
        build: (_) => pw.Stack(
          children: [
            for (final slot in layout.slots(count))
              pw.Positioned(
                left: slot.left * mm,
                top: slot.top * mm,
                child: pw.Container(
                  width: slot.width * mm,
                  height: slot.height * mm,
                  // Hairline to guide the scissors.
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400, width: 0.3),
                  ),
                  child: pw.Image(image, fit: pw.BoxFit.fill),
                ),
              ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  Future<void> sharePdf(Uint8List pdf) =>
      Printing.sharePdf(bytes: pdf, filename: _pdfName());

  Future<void> printPdf(Uint8List pdf) =>
      Printing.layoutPdf(onLayout: (_) async => pdf, name: _pdfName());

  /// Writes the PDF in the app's documents; returns its path.
  Future<String> savePdf(Uint8List pdf) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/id_photo/${_pdfName()}');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(pdf, flush: true);
      return file.path;
    } on FileSystemException catch (e) {
      throw IdExportException(_fromFileSystem(e));
    }
  }

  Future<void> openFile(String path) => OpenFilex.open(path);

  static IdExportFailure _fromFileSystem(FileSystemException e) =>
      e.osError?.errorCode == _enospc
      ? IdExportFailure.storageFull
      : IdExportFailure.failed;

  static String _pdfName() =>
      'Planche_identite_${DateTime.now().millisecondsSinceEpoch}.pdf';
}

final idExportServiceProvider = Provider<IdExportService>(
  (ref) => IdExportService(),
);
