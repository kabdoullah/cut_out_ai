import 'dart:ui';

import 'id_catalog.dart';

/// A background the user can pick for an editable ID photo.
typedef IdBackgroundOption = ({Color color, String name, bool recommended});

/// The document's own background first (recommended), then common
/// alternatives, without duplicates.
List<IdBackgroundOption> idBackgroundOptions(IdFormat format) {
  final options = <IdBackgroundOption>[
    (color: format.background, name: format.backgroundLabel, recommended: true),
  ];
  const alternatives = [
    (Color(0xFFFFFFFF), 'blanc'),
    (Color(0xFFE5E7EB), 'gris clair'),
    (Color(0xFFD6E6F5), 'bleu clair'),
  ];
  for (final (color, name) in alternatives) {
    if (options.every((o) => o.color != color)) {
      options.add((color: color, name: name, recommended: false));
    }
  }
  return options;
}
