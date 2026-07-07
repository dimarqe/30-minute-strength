/// Fitness level shown on the leaderboard. No longer chosen by the user —
/// derived from the chin-up base.
library;

enum FitnessLevel { beginner, intermediate, advanced }

extension FitnessLevelX on FitnessLevel {
  String get id => name;

  String get label => switch (this) {
        FitnessLevel.beginner => 'Beginner',
        FitnessLevel.intermediate => 'Intermediate',
        FitnessLevel.advanced => 'Advanced',
      };

  static FitnessLevel fromId(String? id) => switch (id) {
        'intermediate' => FitnessLevel.intermediate,
        'advanced' => FitnessLevel.advanced,
        _ => FitnessLevel.beginner,
      };

  /// Derive the level from the chin-up base (assisted counts as beginner).
  static FitnessLevel fromBase(int base, {bool assisted = false}) {
    if (assisted) return FitnessLevel.beginner;
    if (base >= 10) return FitnessLevel.advanced;
    if (base >= 5) return FitnessLevel.intermediate;
    return FitnessLevel.beginner;
  }
}
