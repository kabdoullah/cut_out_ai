import 'dart:ui';

import 'package:equatable/equatable.dart';

enum IdPaper {
  a4('A4', 210, 297),
  a5('A5', 148, 210),
  letter('Letter', 216, 279);

  final String label;
  final double widthMm;
  final double heightMm;

  const IdPaper(this.label, this.widthMm, this.heightMm);
}

/// The print sheet: identical photos in a grid, 10 mm margins, 4 mm gaps,
/// columns centered on the page. All values in millimetres.
class SheetLayout extends Equatable {
  static const margin = 10.0;
  static const gap = 4.0;

  final double pageWidth;
  final double pageHeight;
  final double photoWidth;
  final double photoHeight;
  final int columns;
  final int rows;

  const SheetLayout._({
    required this.pageWidth,
    required this.pageHeight,
    required this.photoWidth,
    required this.photoHeight,
    required this.columns,
    required this.rows,
  });

  factory SheetLayout({
    required IdPaper paper,
    required bool landscape,
    required double photoWidth,
    required double photoHeight,
  }) {
    final pageWidth = landscape ? paper.heightMm : paper.widthMm;
    final pageHeight = landscape ? paper.widthMm : paper.heightMm;
    int fit(double page, double photo) =>
        ((page - 2 * margin + gap) / (photo + gap)).floor().clamp(1, 1000);
    return SheetLayout._(
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      photoWidth: photoWidth,
      photoHeight: photoHeight,
      columns: fit(pageWidth, photoWidth),
      rows: fit(pageHeight, photoHeight),
    );
  }

  int get capacity => columns * rows;

  /// Places of the first [count] photos (clamped to 1…[capacity]).
  List<Rect> slots(int count) {
    final n = count.clamp(1, capacity);
    final left = (pageWidth - (columns * photoWidth + (columns - 1) * gap)) / 2;
    return [
      for (var i = 0; i < n; i++)
        Rect.fromLTWH(
          left + (i % columns) * (photoWidth + gap),
          margin + (i ~/ columns) * (photoHeight + gap),
          photoWidth,
          photoHeight,
        ),
    ];
  }

  @override
  List<Object?> get props => [
    pageWidth,
    pageHeight,
    photoWidth,
    photoHeight,
    columns,
    rows,
  ];
}
