/// One row of the public leaderboard (from the `get_leaderboard` RPC).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.displayName,
    required this.fitnessLevel,
    required this.currentStreak,
    required this.longestStreak,
    required this.isMe,
  });

  final int rank;
  final String displayName;
  final String fitnessLevel;
  final int currentStreak;
  final int longestStreak;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: (json['rank'] as num).toInt(),
      displayName: (json['display_name'] as String?) ?? 'Anonymous',
      fitnessLevel: (json['fitness_level'] as String?) ?? 'beginner',
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      isMe: (json['is_me'] as bool?) ?? false,
    );
  }
}
