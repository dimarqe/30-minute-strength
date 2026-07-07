/// Domain models for the descending-ladder catalog (assets/exercises.json).
///
/// Plain immutable Dart (no Flutter dependency) so the programming logic can be
/// unit-tested with `dart test`.
library;

/// Breathing room between the spoken "Go!" and the first rep cue, so the user
/// has a moment to get into position.
const int workLeadInSeconds = 2;

/// One of the five ladder exercises. Reps per rung = [multiplier] × the rung's
/// chin-up count.
class LadderExercise {
  const LadderExercise({
    required this.id,
    required this.name,
    required this.multiplier,
    required this.secondsPerRep,
    required this.requiredEquipment,
    required this.muscle,
    required this.cues,
    this.assistedName,
    this.assistedCues,
  });

  final String id;
  final String name;
  final int multiplier;

  /// Estimated tempo used for the time box and the metronome cadence.
  final int secondsPerRep;

  /// Capability tokens that must ALL be satisfied (empty = bodyweight/floor).
  final List<String> requiredEquipment;
  final String muscle;
  final String cues;

  /// Assisted variant (used when the user can't do a full chin-up yet).
  final String? assistedName;
  final String? assistedCues;

  /// Display name given the user's assisted flag.
  String displayName(bool assisted) =>
      assisted && assistedName != null ? assistedName! : name;

  String displayCues(bool assisted) =>
      assisted && assistedCues != null ? assistedCues! : cues;

  factory LadderExercise.fromJson(Map<String, dynamic> json) {
    return LadderExercise(
      id: json['id'] as String,
      name: json['name'] as String,
      multiplier: (json['multiplier'] as num).toInt(),
      secondsPerRep: (json['secondsPerRep'] as num?)?.toInt() ?? 2,
      requiredEquipment:
          (json['requiredEquipment'] as List? ?? const []).cast<String>(),
      muscle: (json['muscle'] as String?) ?? '',
      cues: (json['cues'] as String?) ?? '',
      assistedName: json['assistedName'] as String?,
      assistedCues: json['assistedCues'] as String?,
    );
  }
}

/// Rest durations for the ladder structure.
class RestConfig {
  const RestConfig({required this.shortSeconds, required this.longSeconds});

  /// Between exercises within a rung.
  final int shortSeconds;

  /// Between rungs (before descending).
  final int longSeconds;

  factory RestConfig.fromJson(Map<String, dynamic> json) => RestConfig(
        shortSeconds: (json['shortSeconds'] as num?)?.toInt() ?? 20,
        longSeconds: (json['longSeconds'] as num?)?.toInt() ?? 75,
      );
}

/// Progression tuning: how the chin-up base moves.
class ProgressionConfig {
  const ProgressionConfig({
    required this.successesToBump,
    required this.failuresToDrop,
    required this.autoBumpDays,
    required this.minBase,
    required this.maxBase,
  });

  final int successesToBump;
  final int failuresToDrop;

  /// If the base hasn't increased in this many days while the user is actively
  /// logging sessions, bump it anyway (average adaptation window).
  final int autoBumpDays;
  final int minBase;
  final int maxBase;

  factory ProgressionConfig.fromJson(Map<String, dynamic> json) =>
      ProgressionConfig(
        successesToBump: (json['successesToBump'] as num?)?.toInt() ?? 2,
        failuresToDrop: (json['failuresToDrop'] as num?)?.toInt() ?? 2,
        autoBumpDays: (json['autoBumpDays'] as num?)?.toInt() ?? 14,
        minBase: (json['minBase'] as num?)?.toInt() ?? 1,
        maxBase: (json['maxBase'] as num?)?.toInt() ?? 30,
      );
}
