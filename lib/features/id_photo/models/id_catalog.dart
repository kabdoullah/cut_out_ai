import 'dart:ui';

import 'package:equatable/equatable.dart';

/// Icon of a document card.
enum IdDocumentIcon { passport, card, car, visa, residence }

/// A three-band flag, drawn rather than shipped as images.
class IdFlag extends Equatable {
  final List<Color> colors;

  /// Bands side by side (France) or stacked (Germany).
  final bool vertical;

  /// Optional canton in the top-left corner (United States).
  final Color? canton;

  const IdFlag({required this.colors, required this.vertical, this.canton});

  factory IdFlag.fromJson(Map<String, dynamic> json) => IdFlag(
    colors: [for (final c in json['colors'] as List) _hex(c as String)],
    vertical: json['vertical'] as bool? ?? true,
    canton: json['canton'] == null ? null : _hex(json['canton'] as String),
  );

  @override
  List<Object?> get props => [colors, vertical, canton];
}

/// The photo an administration expects: size, head framing, background.
class IdFormat extends Equatable {
  final double widthMm;
  final double heightMm;

  /// Set for digital-only formats (e.g. a 600 × 600 px online form).
  final int? widthPx;
  final int? heightPx;

  /// Crown-to-chin height over the photo height.
  final double headRatio;

  /// Space above the crown over the photo height.
  final double crownRatio;
  final Color background;

  /// "blanc uni", "clair uni"…
  final String backgroundLabel;

  /// The document forbids retouching: the original background is kept and
  /// only checked.
  final bool keepBackground;

  const IdFormat({
    required this.widthMm,
    required this.heightMm,
    this.widthPx,
    this.heightPx,
    required this.headRatio,
    required this.crownRatio,
    required this.background,
    required this.backgroundLabel,
    this.keepBackground = false,
  });

  factory IdFormat.fromJson(Map<String, dynamic> json) => IdFormat(
    widthMm: (json['widthMm'] as num).toDouble(),
    heightMm: (json['heightMm'] as num).toDouble(),
    widthPx: json['widthPx'] as int?,
    heightPx: json['heightPx'] as int?,
    headRatio: (json['headRatio'] as num).toDouble(),
    crownRatio: (json['crownRatio'] as num).toDouble(),
    background: _hex(json['background'] as String),
    backgroundLabel: json['backgroundLabel'] as String,
    keepBackground: json['keepBackground'] as bool? ?? false,
  );

  static const printDpi = 300;

  bool get isDigital => widthPx != null && heightPx != null;

  /// Output size in pixels: the digital size, or the print size at 300 dpi.
  int get pixelWidth => widthPx ?? (widthMm / 25.4 * printDpi).round();
  int get pixelHeight => heightPx ?? (heightMm / 25.4 * printDpi).round();

  double get aspectRatio =>
      isDigital ? widthPx! / heightPx! : widthMm / heightMm;

  /// "35 × 45 mm" or "600 × 600 px".
  String get sizeLabel => isDigital
      ? '$widthPx × $heightPx px'
      : '${_mm(widthMm)} × ${_mm(heightMm)} mm';

  /// "35 × 45 mm, 300 dpi" or "600 × 600 px, carré".
  String get dimensionsDetail => isDigital
      ? '$sizeLabel${widthPx == heightPx ? ', carré' : ''}'
      : '$sizeLabel, $printDpi dpi';

  static String _mm(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v'.replaceAll('.', ',');

  @override
  List<Object?> get props => [
    widthMm,
    heightMm,
    widthPx,
    heightPx,
    headRatio,
    crownRatio,
    background,
    backgroundLabel,
    keepBackground,
  ];
}

/// One version of a document (e.g. a visa for a paper file or online).
class IdVariant extends Equatable {
  final String id;
  final String name;
  final String detail;
  final IdFormat format;

  const IdVariant({
    required this.id,
    required this.name,
    required this.detail,
    required this.format,
  });

  @override
  List<Object?> get props => [id, name, detail, format];
}

class IdDocument extends Equatable {
  final String id;
  final String name;
  final IdDocumentIcon icon;

  /// The single format, or null when the user picks among [variants].
  final IdFormat? format;
  final List<IdVariant> variants;

  const IdDocument({
    required this.id,
    required this.name,
    required this.icon,
    this.format,
    this.variants = const [],
  });

  bool get hasVariants => variants.isNotEmpty;

  /// "35 × 45 mm" or "2 versions".
  String get sizeLabel =>
      hasVariants ? '${variants.length} versions' : format!.sizeLabel;

  IdVariant? variant(String? id) =>
      variants.where((v) => v.id == id).firstOrNull;

  /// The format to produce, once a variant is chosen if needed.
  IdFormat? formatFor(String? variantId) =>
      hasVariants ? variant(variantId)?.format : format;

  @override
  List<Object?> get props => [id, name, icon, format, variants];
}

class IdCountry extends Equatable {
  final String code;
  final String name;
  final IdFlag flag;
  final List<IdDocument> documents;

  const IdCountry({
    required this.code,
    required this.name,
    required this.flag,
    required this.documents,
  });

  IdDocument? document(String? id) =>
      documents.where((d) => d.id == id).firstOrNull;

  @override
  List<Object?> get props => [code, name, flag, documents];
}

/// Countries, their documents and the expected photo formats.
class IdCatalog extends Equatable {
  /// Sorted by French name.
  final List<IdCountry> countries;
  final List<String> popularCodes;

  const IdCatalog({required this.countries, required this.popularCodes});

  factory IdCatalog.fromJson(Map<String, dynamic> json) {
    final formats = {
      for (final e in (json['formats'] as Map<String, dynamic>).entries)
        e.key: IdFormat.fromJson(e.value as Map<String, dynamic>),
    };
    IdFormat formatOf(Object? key) {
      final format = formats[key ?? 'std_35x45'];
      if (format == null) throw FormatException('Format inconnu : $key');
      return format;
    }

    final countries = [
      for (final c in json['countries'] as List)
        IdCountry(
          code: c['code'] as String,
          name: c['name'] as String,
          flag: IdFlag.fromJson(c['flag'] as Map<String, dynamic>),
          documents: [
            for (final d in c['documents'] as List)
              d['variants'] == null
                  ? IdDocument(
                      id: d['id'] as String,
                      name: d['name'] as String,
                      icon: IdDocumentIcon.values.byName(d['icon'] as String),
                      format: formatOf(d['format']),
                    )
                  : IdDocument(
                      id: d['id'] as String,
                      name: d['name'] as String,
                      icon: IdDocumentIcon.values.byName(d['icon'] as String),
                      variants: [
                        for (final v in d['variants'] as List)
                          IdVariant(
                            id: v['id'] as String,
                            name: v['name'] as String,
                            detail: v['detail'] as String,
                            format: formatOf(v['format']),
                          ),
                      ],
                    ),
          ],
        ),
    ]..sort((a, b) => foldForSearch(a.name).compareTo(foldForSearch(b.name)));

    return IdCatalog(
      countries: countries,
      popularCodes: [for (final p in json['popular'] as List) p as String],
    );
  }

  IdCountry? country(String? code) =>
      countries.where((c) => c.code == code).firstOrNull;

  List<IdCountry> get popular => [
    for (final code in popularCodes) ?country(code),
  ];

  /// Countries whose name contains [query], ignoring case and accents.
  List<IdCountry> search(String query) {
    final q = foldForSearch(query.trim());
    if (q.isEmpty) return countries;
    return [
      for (final c in countries)
        if (foldForSearch(c.name).contains(q)) c,
    ];
  }

  @override
  List<Object?> get props => [countries, popularCodes];
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'ã': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'õ': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'ñ': 'n',
  'œ': 'oe',
  'æ': 'ae',
  '’': '\'',
};

/// Lower case without accents: "Côte d'Ivoire" → "cote d'ivoire".
String foldForSearch(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

Color _hex(String hex) {
  final value = int.parse(hex.replaceFirst('#', ''), radix: 16);
  return Color(hex.length <= 7 ? 0xFF000000 | value : value);
}
