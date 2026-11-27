import 'dart:io';

import 'package:visionvoice_ai/dashboard_translations.dart';

void main() {
  final requiredLanguages = <String>[
    'Assamese',
    'Bengali',
    'Bodo',
    'Dogri',
    'Gujarati',
    'Hindi',
    'Kannada',
    'Kashmiri',
    'Konkani',
    'Maithili',
    'Malayalam',
    'Manipuri',
    'Marathi',
    'Nepali',
    'Odia',
    'Punjabi',
    'Sanskrit',
    'Santali',
    'Sindhi',
    'Tamil',
    'Telugu',
    'Urdu',
  ];

  final requiredKeys =
      DashboardTranslations.labels['Hindi']!.keys.toSet();

  stdout.writeln('VisionVoice AI — Indian language coverage');
  stdout.writeln('Required labels per language: ${requiredKeys.length}');
  stdout.writeln('');

  for (final language in requiredLanguages) {
    final translations =
        DashboardTranslations.labels[language] ?? {};

    final missing = requiredKeys
        .where((key) =>
            !translations.containsKey(key) ||
            translations[key]!.trim().isEmpty)
        .length;

    final complete = requiredKeys.length - missing;

    stdout.writeln(
      '$language: $complete/${requiredKeys.length} labels'
    );
  }
}

