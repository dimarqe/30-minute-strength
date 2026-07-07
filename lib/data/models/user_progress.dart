/// The user's ladder calibration state. Mirrors the `ladder_progress` table.
class LadderState {
  const LadderState({
    required this.base,
    required this.assisted,
    this.consecutiveSuccesses = 0,
    this.consecutiveFailures = 0,
    this.lastBumpDate,
  });

  /// Tested chin-up max — the number everything scales from.
  final int base;

  /// True when the user trains assisted chin-ups (can't do a full one yet).
  final bool assisted;

  /// Sessions in a row finished within the time.
  final int consecutiveSuccesses;

  /// Sessions in a row NOT finished within the time.
  final int consecutiveFailures;

  /// Last time the base changed (bump, drop, or retest). Drives the
  /// adaptation-timer auto-bump.
  final DateTime? lastBumpDate;

  LadderState copyWith({
    int? base,
    bool? assisted,
    int? consecutiveSuccesses,
    int? consecutiveFailures,
    DateTime? lastBumpDate,
  }) {
    return LadderState(
      base: base ?? this.base,
      assisted: assisted ?? this.assisted,
      consecutiveSuccesses: consecutiveSuccesses ?? this.consecutiveSuccesses,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      lastBumpDate: lastBumpDate ?? this.lastBumpDate,
    );
  }

  static String? _d(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

  factory LadderState.fromJson(Map<String, dynamic> json) => LadderState(
        base: (json['base'] as num?)?.toInt() ?? 1,
        assisted: (json['assisted'] as bool?) ?? false,
        consecutiveSuccesses:
            (json['consecutive_successes'] as num?)?.toInt() ?? 0,
        consecutiveFailures:
            (json['consecutive_failures'] as num?)?.toInt() ?? 0,
        lastBumpDate: json['last_bump_date'] == null
            ? null
            : DateTime.tryParse(json['last_bump_date'].toString()),
      );

  Map<String, dynamic> toJson() => {
        'base': base,
        'assisted': assisted,
        'consecutive_successes': consecutiveSuccesses,
        'consecutive_failures': consecutiveFailures,
        'last_bump_date': _d(lastBumpDate),
      };

  @override
  String toString() =>
      'LadderState(base=$base${assisted ? ' assisted' : ''}, +$consecutiveSuccesses/-$consecutiveFailures)';
}
