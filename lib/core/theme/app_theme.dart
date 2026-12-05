import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';

/// "Atelier de découpe" theme: the app is a cutting desk. Pages sit on a
/// gridded cutting mat, content sits on paper sheets, and cutouts are shown
/// as die-cut stickers. Violet is the single brand/action color.
class AppTheme {
  // Brand
  static const Color primaryViolet = Color(0xFF7C3AED);
  static const Color primaryVioletLight = Color(0xFFA78BFA);
  static const Color errorRed = Color(0xFFB91C1C);

  // Typefaces — one family (Bricolage Grotesque) at two optical sizes.
  static const String textFont = 'Bricolage';
  static const String displayFont = 'BricolageDisplay';

  // Light: lavender-grey mat, white paper, violet-black ink.
  static const Color _lightMat = Color(0xFFEEEBF5);
  static const Color _lightPaper = Color(0xFFFFFFFF);
  static const Color _lightInk = Color(0xFF17131F);
  static const Color _lightSubInk = Color(0xFF5E5670);
  static const Color _lightOutline = Color(0xFFD6CFE4);

  // Dark: night-violet mat, raised violet-grey paper.
  static const Color _darkMat = Color(0xFF130F1E);
  static const Color _darkPaper = Color(0xFF1F1930);
  static const Color _darkInk = Color(0xFFF3F0F9);
  static const Color _darkSubInk = Color(0xFFA9A1BD);
  static const Color _darkOutline = Color(0xFF372E4F);

  static const ColorScheme _brandLightScheme = ColorScheme.light(
    primary: primaryViolet,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE9E0FD),
    onPrimaryContainer: Color(0xFF3B1384),
    secondary: Color(0xFF5E5670),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE6E1EF),
    onSecondaryContainer: _lightInk,
    surface: _lightPaper,
    onSurface: _lightInk,
    onSurfaceVariant: _lightSubInk,
    surfaceContainerLowest: _lightPaper,
    surfaceContainerLow: Color(0xFFF7F5FB),
    surfaceContainer: Color(0xFFF3F0F9),
    surfaceContainerHigh: _lightMat,
    surfaceContainerHighest: Color(0xFFE4DFEE),
    error: errorRed,
    onError: Colors.white,
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF7F1D1D),
    outline: _lightOutline,
    outlineVariant: Color(0xFFE6E1EF),
    inverseSurface: _lightInk,
    onInverseSurface: _darkInk,
    inversePrimary: primaryVioletLight,
    shadow: Color(0xFF17131F),
    scrim: Color(0xFF17131F),
  );

  static const ColorScheme _brandDarkScheme = ColorScheme.dark(
    primary: primaryVioletLight,
    onPrimary: Color(0xFF1D0B45),
    primaryContainer: Color(0xFF3B2470),
    onPrimaryContainer: Color(0xFFEDE6FE),
    secondary: Color(0xFFA9A1BD),
    onSecondary: _darkMat,
    secondaryContainer: Color(0xFF2B2440),
    onSecondaryContainer: _darkInk,
    surface: _darkPaper,
    onSurface: _darkInk,
    onSurfaceVariant: _darkSubInk,
    surfaceContainerLowest: _darkMat,
    surfaceContainerLow: Color(0xFF1A1529),
    surfaceContainer: Color(0xFF221C34),
    surfaceContainerHigh: Color(0xFF29223D),
    surfaceContainerHighest: Color(0xFF312947),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF5B1A1A),
    onErrorContainer: Color(0xFFFDE2E2),
    outline: _darkOutline,
    outlineVariant: Color(0xFF2A2340),
    inverseSurface: _darkInk,
    onInverseSurface: _lightInk,
    inversePrimary: primaryViolet,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  /// Light theme. Pass a harmonized dynamic [ColorScheme] (e.g. from
  /// `DynamicColorBuilder`) to theme the app from the system wallpaper
  /// (Material You) instead of the brand palette.
  static ThemeData light([ColorScheme? dynamicScheme]) {
    if (dynamicScheme == null) {
      return _build(_brandLightScheme, AppPalette.light);
    }
    final mat = dynamicScheme.surfaceContainerHigh;
    return _build(
      dynamicScheme,
      AppPalette.light.harmonizedWith(dynamicScheme, mat),
    );
  }

  /// Dark theme. Pass a harmonized dynamic [ColorScheme] (e.g. from
  /// `DynamicColorBuilder`) to theme the app from the system wallpaper
  /// (Material You) instead of the brand palette.
  static ThemeData dark([ColorScheme? dynamicScheme]) {
    if (dynamicScheme == null) {
      return _build(_brandDarkScheme, AppPalette.dark);
    }
    final mat = dynamicScheme.surfaceContainerLowest;
    return _build(
      dynamicScheme,
      AppPalette.dark.harmonizedWith(dynamicScheme, mat),
    );
  }

  static TextStyle _display(
    double size,
    double tracking,
    Color color, {
    double height = 0.98,
  }) => TextStyle(
    fontFamily: displayFont,
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: tracking,
    height: height,
    color: color,
  );

  static TextStyle _text(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.45,
    double tracking = 0,
  }) => TextStyle(
    fontFamily: textFont,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: tracking,
    color: color,
  );

  // Modular scale ~1.25 from a 16px body.
  static TextTheme _textTheme(Color color) {
    return TextTheme(
      // Display · 52/1.0 · 800 (Studio uses 44).
      displayLarge: _display(52, -1.04, color),
      displayMedium: _display(44, -0.88, color),
      displaySmall: _display(36, -0.72, color),
      // Titre 1 · 28/1.15 · 800.
      headlineLarge: _display(28, -0.28, color, height: 1.15),
      headlineMedium: _display(26, -0.26, color, height: 1.15),
      // Titre 2 · 22/1.2 · 700.
      headlineSmall: _text(22, FontWeight.w700, color, height: 1.2),
      titleLarge: _text(19, FontWeight.w700, color, height: 1.25),
      // Titre 3 · 17/1.3 · 700.
      titleMedium: _text(17, FontWeight.w700, color, height: 1.3),
      titleSmall: _text(14, FontWeight.w600, color, height: 1.3),
      bodyLarge: _text(16, FontWeight.w400, color, height: 1.5),
      bodyMedium: _text(14, FontWeight.w400, color),
      bodySmall: _text(12.5, FontWeight.w400, color, height: 1.4),
      labelLarge: _text(15, FontWeight.w600, color, height: 1.2),
      labelMedium: _text(13, FontWeight.w500, color, height: 1.2),
      // Légende · 12/1.3 · 600.
      labelSmall: _text(12, FontWeight.w600, color, height: 1.3),
    );
  }

  static ThemeData _build(ColorScheme colorScheme, AppPalette palette) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final mat = palette.mat;
    final textTheme = _textTheme(colorScheme.onSurface);
    // Buttons: 52 high (56 at the bottom of a screen), radius 16.
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadii.button)),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    final buttonText = _text(16, FontWeight.w700, colorScheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      fontFamily: textFont,
      textTheme: textTheme,
      scaffoldBackgroundColor: mat,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: mat,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              ),
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.card)),
          side: BorderSide(color: colorScheme.outline),
        ),
        color: colorScheme.surface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: buttonPadding,
          shape: buttonShape,
          foregroundColor: colorScheme.onSurface,
          backgroundColor: colorScheme.surface,
          side: BorderSide(color: colorScheme.outline),
          textStyle: buttonText.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 48),
          shape: buttonShape,
          textStyle: buttonText.copyWith(fontSize: 15.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outline,
        space: 1,
        thickness: 1,
      ),
      iconTheme: IconThemeData(color: colorScheme.onSurface, size: 24),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          side: BorderSide(color: colorScheme.outline),
        ),
        textStyle: textTheme.bodyMedium,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.outline,
        thumbColor: colorScheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.outline,
      ),
      // Toast: always the dark "ink" bar, in both themes (see AppToast).
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        backgroundColor: _lightInk,
        contentTextStyle: _text(14, FontWeight.w600, _darkInk, height: 1.35),
        actionTextColor: Colors.white,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colorScheme.primary
              : colorScheme.outline,
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
        // AppSheet draws its own handle.
        showDragHandle: false,
        modalBarrierColor: palette.scrim,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        extendedTextStyle: buttonText,
        shape: buttonShape,
      ),
    );
  }
}
