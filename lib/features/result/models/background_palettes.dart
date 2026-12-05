import 'dart:ui';

/// A named background color.
typedef NamedColor = ({Color color, String name});

/// Background colors offered on the result screen. Soft tones flatter a
/// photo and come first; every previous vivid color stays available.
class BackgroundPalettes {
  BackgroundPalettes._();

  static const List<NamedColor> soft = [
    (color: Color(0xFFFFFFFF), name: 'Blanc'),
    (color: Color(0xFF17131F), name: 'Noir'),
    (color: Color(0xFFF4EFE6), name: 'Crème'),
    (color: Color(0xFFE9E0FD), name: 'Lilas'),
    (color: Color(0xFFCFE3F5), name: 'Ciel'),
    (color: Color(0xFFD9EAD3), name: 'Sauge'),
    (color: Color(0xFFF9D5C5), name: 'Pêche'),
    (color: Color(0xFFFDE9A9), name: 'Sable'),
    (color: Color(0xFF2F3A56), name: 'Marine'),
    (color: Color(0xFFEDEDED), name: 'Gris perle'),
    (color: Color(0xFF5B4636), name: 'Moka'),
    (color: Color(0xFFC9B6E4), name: 'Lavande'),
    (color: Color(0xFFB7E1DA), name: 'Menthe'),
    (color: Color(0xFFF4B7C5), name: 'Rose poudré'),
  ];

  static const List<NamedColor> vivid = [
    (color: Color(0xFF9E9E9E), name: 'Gris'),
    (color: Color(0xFFF44336), name: 'Rouge'),
    (color: Color(0xFF4CAF50), name: 'Vert'),
    (color: Color(0xFF2196F3), name: 'Bleu'),
    (color: Color(0xFFFFEB3B), name: 'Jaune'),
    (color: Color(0xFFFF9800), name: 'Orange'),
    (color: Color(0xFF9C27B0), name: 'Violet'),
    (color: Color(0xFFE91E63), name: 'Rose'),
    (color: Color(0xFF00BCD4), name: 'Cyan'),
    (color: Color(0xFF8BC34A), name: 'Vert clair'),
    (color: Color(0xFFFF5722), name: 'Orange foncé'),
    (color: Color(0xFF607D8B), name: 'Gris bleu'),
    (color: Color(0xFF795548), name: 'Marron'),
    (color: Color(0xFF3F51B5), name: 'Indigo'),
  ];

  /// Direct access on the result screen, after "Transparent".
  static List<NamedColor> get quick => soft.take(8).toList();
}
