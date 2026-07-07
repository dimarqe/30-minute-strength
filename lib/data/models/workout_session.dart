/// A logged training day. Mirrors the `workout_sessions` table.
enum DayType { ladder, rest }

extension DayTypeX on DayType {
  String get id => switch (this) {
        DayType.ladder => 'ladder',
        DayType.rest => 'rest',
      };

  String get label => switch (this) {
        DayType.ladder => 'Ladder',
        DayType.rest => 'Rest',
      };

  static DayType fromId(String id) => switch (id) {
        // 'A'/'B' map legacy RR sessions logged before the ladder redesign.
        'ladder' || 'A' || 'B' => DayType.ladder,
        _ => DayType.rest,
      };
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.userId,
    required this.date,
    required this.dayType,
    this.durationSeconds,
    this.completed = true,
    this.completedAt,
    this.rungReached,
  });

  final String id;
  final String userId;
  final DateTime date;
  final DayType dayType;
  final int? durationSeconds;

  /// For ladder days: whether the full ladder was finished within the time.
  final bool completed;
  final DateTime? completedAt;

  /// For unfinished ladders: the rung's chin-up count the user got down to.
  final int? rungReached;

  static String _d(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    return WorkoutSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      date: DateTime.parse(json['date'] as String),
      dayType: DayTypeX.fromId(json['day_type'] as String),
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      completed: (json['completed'] as bool?) ?? true,
      completedAt: json['completed_at'] == null
          ? null
          : DateTime.tryParse(json['completed_at'].toString()),
      rungReached: (json['rung_reached'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'date': _d(date),
        'day_type': dayType.id,
        'duration_seconds': durationSeconds,
        'completed': completed,
        'completed_at': completedAt?.toIso8601String(),
        'rung_reached': rungReached,
      };
}
