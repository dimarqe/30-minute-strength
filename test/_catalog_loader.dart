import 'dart:io';

import 'package:thirty_minute_strength/data/catalog/exercise_catalog.dart';

/// Loads the real bundled catalog from disk so tests validate the JSON content
/// as well as the parsing/logic.
ExerciseCatalog loadRealCatalog() {
  final file = File('assets/exercises.json');
  if (!file.existsSync()) {
    throw StateError('assets/exercises.json not found at ${file.absolute.path}');
  }
  return ExerciseCatalog.parse(file.readAsStringSync());
}
