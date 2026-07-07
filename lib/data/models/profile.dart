import 'fitness.dart';

/// Weekly rest-day schedule: user-chosen, capped at [maxRestDays]. (With only
/// two rest days a week, back-to-back training days are guaranteed, so no
/// further rules are needed.)
class Schedule {
  static const int maxRestDays = 2;

  /// Valid iff at most [maxRestDays] rest days, all valid weekday numbers
  /// (DateTime.monday(1)..DateTime.sunday(7)).
  static bool isValid(Set<int> restDays) {
    if (restDays.length > maxRestDays) return false;
    return restDays.every((d) => d >= 1 && d <= 7);
  }
}

/// The user's profile. Mirrors the `profiles` table; also persisted locally so
/// the app works fully offline.
class Profile {
  const Profile({
    required this.id,
    required this.fitnessLevel,
    required this.equipment,
    this.displayName,
    this.restDays = const {6, 7},
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDate,
  });

  final String id;
  final String? displayName;
  final FitnessLevel fitnessLevel;
  final Set<String> equipment;

  /// Weekday numbers (1=Mon..7=Sun) the user rests. Defaults to the weekend.
  final Set<int> restDays;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;

  int get weeklyTrainingTarget => 7 - restDays.length;
  bool isRestDay(DateTime date) => restDays.contains(date.weekday);

  /// Whether the user opted into the public leaderboard (by setting a name).
  bool get onLeaderboard => (displayName ?? '').trim().isNotEmpty;

  Profile copyWith({
    String? id,
    String? displayName,
    FitnessLevel? fitnessLevel,
    Set<String>? equipment,
    Set<int>? restDays,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastActiveDate,
    bool clearDisplayName = false,
  }) {
    return Profile(
      id: id ?? this.id,
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      fitnessLevel: fitnessLevel ?? this.fitnessLevel,
      equipment: equipment ?? this.equipment,
      restDays: restDays ?? this.restDays,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
    );
  }

  static DateTime? _parseDate(Object? v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  static String? _formatDate(DateTime? d) =>
      d == null ? null : '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      displayName: json['display_name'] as String?,
      fitnessLevel: FitnessLevelX.fromId(json['fitness_level'] as String?),
      equipment: ((json['equipment'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet(),
      restDays: ((json['rest_days'] as List?) ?? const [6, 7])
          .map((e) => (e as num).toInt())
          .toSet(),
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      lastActiveDate: _parseDate(json['last_active_date']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'display_name': displayName,
        'fitness_level': fitnessLevel.id,
        'equipment': equipment.toList(),
        'rest_days': restDays.toList(),
        'current_streak': currentStreak,
        'longest_streak': longestStreak,
        'last_active_date': _formatDate(lastActiveDate),
      };
}
