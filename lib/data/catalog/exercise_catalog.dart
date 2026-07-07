import 'dart:convert';

import '../models/exercise.dart';

/// Parsed, in-memory representation of `assets/exercises.json` (v2 —
/// descending-ladder program).
class ExerciseCatalog {
  ExerciseCatalog({
    required this.exercises,
    required this.rests,
    required this.progression,
    required this.equipmentCapabilities,
    required this.equipmentCatalog,
    required this.warmup,
  });

  /// The ladder exercises in rung order (chin-ups first, burpees last).
  final List<LadderExercise> exercises;
  final RestConfig rests;
  final ProgressionConfig progression;

  /// capability token -> list of owned-equipment ids that grant it.
  final Map<String, List<String>> equipmentCapabilities;

  /// The list of selectable equipment for onboarding.
  final List<EquipmentOption> equipmentCatalog;

  /// Optional warm-up routine (off by default).
  final List<WarmupItem> warmup;

  LadderExercise exercise(String id) =>
      exercises.firstWhere((e) => e.id == id,
          orElse: () => throw StateError('Unknown exercise: $id'));

  factory ExerciseCatalog.parse(String jsonString) =>
      ExerciseCatalog.fromMap(jsonDecode(jsonString) as Map<String, dynamic>);

  factory ExerciseCatalog.fromMap(Map<String, dynamic> map) {
    return ExerciseCatalog(
      exercises: ((map['exercises'] as List?) ?? const [])
          .map((e) => LadderExercise.fromJson((e as Map).cast<String, dynamic>()))
          .toList(growable: false),
      rests: RestConfig.fromJson(
          (map['rests'] as Map? ?? const {}).cast<String, dynamic>()),
      progression: ProgressionConfig.fromJson(
          (map['progression'] as Map? ?? const {}).cast<String, dynamic>()),
      equipmentCapabilities:
          ((map['equipmentCapabilities'] as Map?) ?? const {})
              .cast<String, dynamic>()
              .map((token, owners) =>
                  MapEntry(token, (owners as List).cast<String>())),
      equipmentCatalog: ((map['equipmentCatalog'] as List?) ?? const [])
          .map((e) => EquipmentOption.fromJson((e as Map).cast<String, dynamic>()))
          .toList(growable: false),
      warmup: (((map['warmup'] as Map?) ?? const {})['items'] as List? ?? const [])
          .map((e) => WarmupItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(growable: false),
    );
  }
}

/// A selectable piece of equipment in onboarding.
class EquipmentOption {
  const EquipmentOption({
    required this.id,
    required this.label,
    required this.mandatory,
    required this.help,
  });

  final String id;
  final String label;
  final bool mandatory;
  final String help;

  factory EquipmentOption.fromJson(Map<String, dynamic> json) => EquipmentOption(
        id: json['id'] as String,
        label: json['label'] as String,
        mandatory: (json['mandatory'] as bool?) ?? false,
        help: (json['help'] as String?) ?? '',
      );
}

/// Resolves owned equipment ids into capability tokens.
class EquipmentResolver {
  EquipmentResolver(this._capabilities);

  final Map<String, List<String>> _capabilities;

  Set<String> capabilitiesFor(Set<String> ownedEquipment) {
    final caps = <String>{};
    _capabilities.forEach((token, ownerIds) {
      if (ownerIds.isEmpty || ownerIds.any(ownedEquipment.contains)) {
        caps.add(token);
      }
    });
    return caps;
  }

  bool exerciseAvailable(LadderExercise e, Set<String> capabilities) =>
      e.requiredEquipment.every(capabilities.contains);
}

/// One warm-up movement.
class WarmupItem {
  const WarmupItem({required this.name, required this.prescription, this.note});
  final String name;
  final String prescription;
  final String? note;

  factory WarmupItem.fromJson(Map<String, dynamic> json) => WarmupItem(
        name: json['name'] as String,
        prescription: (json['prescription'] as String?) ?? '',
        note: json['note'] as String?,
      );
}
