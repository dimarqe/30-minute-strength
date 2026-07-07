import 'exercise.dart';

/// One rung of the ladder: a chin-up count and the scaled reps for every
/// exercise (multiplier × chinups), in catalog order.
class Rung {
  const Rung({required this.chinups, required this.reps});

  final int chinups;

  /// exercise id -> reps for this rung.
  final Map<String, int> reps;

  int repsFor(LadderExercise e) => reps[e.id] ?? e.multiplier * chinups;
}

/// The generated session: rungs descending from the base to 1.
class LadderPlan {
  const LadderPlan({
    required this.base,
    required this.assisted,
    required this.exercises,
    required this.rungs,
    required this.estimatedSeconds,
    required this.notes,
  });

  /// The user's tested chin-up base — the ladder's top rung.
  final int base;

  /// Whether chin-ups run in assisted mode.
  final bool assisted;

  /// Catalog exercises in rung order.
  final List<LadderExercise> exercises;

  /// Descending: rungs.first.chinups == base … rungs.last.chinups == 1.
  final List<Rung> rungs;

  final int estimatedSeconds;
  final List<String> notes;

  /// Where the ladder opens (base − 1, floored at 1).
  int get topRung => rungs.isEmpty ? 0 : rungs.first.chinups;
  int get estimatedMinutes => (estimatedSeconds / 60).round();

  /// Total reps across the ladder for one exercise.
  int totalRepsFor(LadderExercise e) =>
      rungs.fold(0, (sum, r) => sum + r.repsFor(e));
}
