import '../data/catalog/exercise_catalog.dart';
import '../data/models/exercise.dart' show workLeadInSeconds;
import '../data/models/session_plan.dart';
import '../data/models/user_progress.dart';

/// Generates the day's descending ladder from the user's chin-up base.
/// No time cap — the ladder always runs the full descent from the base; the
/// estimate is informational only.
class LadderBuilder {
  LadderBuilder(this.catalog)
      : _resolver = EquipmentResolver(catalog.equipmentCapabilities);

  final ExerciseCatalog catalog;
  final EquipmentResolver _resolver;

  LadderPlan build({
    required LadderState state,
    required Set<String> ownedEquipment,
  }) {
    final notes = <String>[];
    final caps = _resolver.capabilitiesFor(ownedEquipment);

    // Chin-ups need an anchor (onboarding guarantees one, but note it
    // defensively rather than crash).
    final unavailable = catalog.exercises
        .where((e) => !_resolver.exerciseAvailable(e, caps))
        .toList();
    if (unavailable.isNotEmpty) {
      notes.add('Missing equipment for: '
          '${unavailable.map((e) => e.displayName(state.assisted)).join(', ')}. '
          'Add a pull-up anchor in your profile.');
    }

    final base = state.base.clamp(
        catalog.progression.minBase, catalog.progression.maxBase);

    // The ladder opens one below the tested max — the first rung is hard but
    // never an all-out set.
    final top = (base - 1).clamp(1, base);

    final rungs = <Rung>[
      for (var c = top; c >= 1; c--)
        Rung(chinups: c, reps: {
          for (final e in catalog.exercises) e.id: e.multiplier * c,
        }),
    ];

    return LadderPlan(
      base: base,
      assisted: state.assisted,
      exercises: catalog.exercises,
      rungs: rungs,
      estimatedSeconds: estimateSeconds(top),
      notes: notes,
    );
  }

  /// Estimated seconds for a full descent from [top] to 1:
  /// per rung — each exercise's lead-in + work (reps × tempo) + a short rest
  /// between exercises; a long rest between rungs (none after the final rung).
  int estimateSeconds(int top) {
    final rests = catalog.rests;
    var total = 0;
    for (var c = top; c >= 1; c--) {
      for (final e in catalog.exercises) {
        total += workLeadInSeconds + e.multiplier * c * e.secondsPerRep;
      }
      total += rests.shortSeconds * (catalog.exercises.length - 1);
      if (c > 1) total += rests.longSeconds;
    }
    return total;
  }
}
