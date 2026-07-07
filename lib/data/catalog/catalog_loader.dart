import 'package:flutter/services.dart' show rootBundle;

import 'exercise_catalog.dart';

/// Loads the bundled exercise catalog from the app's asset bundle.
///
/// Kept separate from [ExerciseCatalog.parse] so the pure parsing/logic can be
/// unit-tested without a Flutter binding.
class CatalogLoader {
  static const assetPath = 'assets/exercises.json';

  static Future<ExerciseCatalog> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return ExerciseCatalog.parse(raw);
  }
}
