import '../../../core/models/app_image.dart';

/// A dated group of creations in "Mes créations".
class CreationSection {
  final String title;
  final List<AppImage> images;

  const CreationSection(this.title, this.images);
}

/// Groups creations (already sorted newest first) into "Aujourd'hui",
/// "Cette semaine" (the 6 days before today) and "Plus ancien". Empty groups
/// are left out.
List<CreationSection> groupCreationsByDate(
  List<AppImage> images,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final weekStart = today.subtract(const Duration(days: 6));
  final groups = <String, List<AppImage>>{
    'Aujourd\'hui': [],
    'Cette semaine': [],
    'Plus ancien': [],
  };
  for (final image in images) {
    final created = image.createdAt;
    final day = DateTime(created.year, created.month, created.day);
    final key = !day.isBefore(today)
        ? 'Aujourd\'hui'
        : !day.isBefore(weekStart)
        ? 'Cette semaine'
        : 'Plus ancien';
    groups[key]!.add(image);
  }
  return [
    for (final entry in groups.entries)
      if (entry.value.isNotEmpty) CreationSection(entry.key, entry.value),
  ];
}

const _months = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

/// "4 déc. 2026".
String formatCreationDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';
