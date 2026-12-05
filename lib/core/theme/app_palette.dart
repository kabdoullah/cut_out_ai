import 'package:material_ui/material_ui.dart';

/// The "atelier lumineux" tokens that Material's [ColorScheme] has no slot
/// for: the cutting-mat grid, the soft segmented surface, the three status
/// colors (and their tinted backgrounds) and the modal scrim.
///
/// Read it with `AppPalette.of(context)`. With "couleurs du système" on, the
/// accent family is derived from the dynamic scheme; status colors stay fixed
/// because their meaning must not change with the wallpaper.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Page background (the cutting mat) and its grid lines.
  final Color mat;
  final Color grid;

  /// Soft surface: segmented controls, row separators, placeholder slots.
  final Color soft;

  /// Text on the accent-soft tint (selected tab, icon tiles).
  final Color accentInk;

  final Color ok;
  final Color okBackground;
  final Color ko;
  final Color koBackground;

  /// "À vérifier" / warning.
  final Color manual;
  final Color manualBackground;

  final Color scrim;

  const AppPalette({
    required this.mat,
    required this.grid,
    required this.soft,
    required this.accentInk,
    required this.ok,
    required this.okBackground,
    required this.ko,
    required this.koBackground,
    required this.manual,
    required this.manualBackground,
    required this.scrim,
  });

  static const light = AppPalette(
    mat: Color(0xFFEEEBF5),
    grid: Color(0xFFE0DAEC),
    soft: Color(0xFFF3F0F9),
    accentInk: Color(0xFF3B1384),
    ok: Color(0xFF15803D),
    okBackground: Color(0xFFDCFCE7),
    ko: Color(0xFFB91C1C),
    koBackground: Color(0xFFFEE2E2),
    manual: Color(0xFFB45309),
    manualBackground: Color(0xFFFEF3C7),
    scrim: Color(0x7317131F),
  );

  static const dark = AppPalette(
    mat: Color(0xFF130F1E),
    grid: Color(0xFF1B1629),
    soft: Color(0xFF29223D),
    accentInk: Color(0xFFEDE6FE),
    ok: Color(0xFF4ADE80),
    okBackground: Color(0xFF12301E),
    ko: Color(0xFFF87171),
    koBackground: Color(0xFF3B1515),
    manual: Color(0xFFFBBF24),
    manualBackground: Color(0xFF3A2A0A),
    scrim: Color(0x99000000),
  );

  /// Accent-related tokens taken from a dynamic (wallpaper) scheme.
  AppPalette harmonizedWith(ColorScheme scheme, Color mat) => copyWith(
    mat: mat,
    grid: Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.06), mat),
    soft: scheme.surfaceContainerHigh,
    accentInk: scheme.onPrimaryContainer,
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  AppPalette copyWith({
    Color? mat,
    Color? grid,
    Color? soft,
    Color? accentInk,
    Color? ok,
    Color? okBackground,
    Color? ko,
    Color? koBackground,
    Color? manual,
    Color? manualBackground,
    Color? scrim,
  }) => AppPalette(
    mat: mat ?? this.mat,
    grid: grid ?? this.grid,
    soft: soft ?? this.soft,
    accentInk: accentInk ?? this.accentInk,
    ok: ok ?? this.ok,
    okBackground: okBackground ?? this.okBackground,
    ko: ko ?? this.ko,
    koBackground: koBackground ?? this.koBackground,
    manual: manual ?? this.manual,
    manualBackground: manualBackground ?? this.manualBackground,
    scrim: scrim ?? this.scrim,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      mat: l(mat, other.mat),
      grid: l(grid, other.grid),
      soft: l(soft, other.soft),
      accentInk: l(accentInk, other.accentInk),
      ok: l(ok, other.ok),
      okBackground: l(okBackground, other.okBackground),
      ko: l(ko, other.ko),
      koBackground: l(koBackground, other.koBackground),
      manual: l(manual, other.manual),
      manualBackground: l(manualBackground, other.manualBackground),
      scrim: l(scrim, other.scrim),
    );
  }
}

/// Radii of the design system (base 4).
class AppRadii {
  AppRadii._();

  static const double chip = 8;
  static const double field = 12;
  static const double button = 16;
  static const double card = 20;
  static const double stage = 22;
  static const double sheet = 28;
}

/// Elevation shadows of the design system.
class AppShadows {
  AppShadows._();

  static const _ink = Color(0xFF17131F);

  /// 1 — hover, a placed image.
  static List<BoxShadow> get raised => [
    BoxShadow(
      color: _ink.withValues(alpha: 0.08),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  /// 2 — sheets, the final photo.
  static List<BoxShadow> get floating => [
    BoxShadow(
      color: _ink.withValues(alpha: 0.18),
      blurRadius: 34,
      offset: const Offset(0, 14),
    ),
  ];
}
