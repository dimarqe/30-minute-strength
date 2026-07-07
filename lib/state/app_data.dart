import '../data/models/profile.dart';
import '../data/models/user_progress.dart';
import '../data/models/workout_session.dart';
import '../features/streak/streak_calculator.dart';

/// The user-scoped application state held by [AppController].
class AppData {
  const AppData({
    this.profile,
    this.ladder,
    this.sessions = const [],
  });

  final Profile? profile;
  final LadderState? ladder;
  final List<WorkoutSession> sessions; // chronological (oldest first)

  bool get onboarded => profile != null && ladder != null;

  /// Ladder (strength) sessions completed in the rolling last-7-days window.
  int get ladderSessionsThisWeek {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return sessions
        .where((s) => s.dayType == DayType.ladder && s.date.isAfter(cutoff))
        .length;
  }

  /// Training days per week from the user's rest-day schedule.
  int get weeklyTarget => profile?.weeklyTrainingTarget ?? 5;

  /// Whether today is one of the user's chosen rest days.
  bool get todayIsRestDay => profile?.isRestDay(DateTime.now()) ?? false;

  bool get restRecommended => ladderSessionsThisWeek >= weeklyTarget;

  /// Whether the user has already logged any session today.
  bool get hasTrainedToday {
    final now = DateTime.now();
    return sessions.any((s) =>
        s.date.year == now.year &&
        s.date.month == now.month &&
        s.date.day == now.day);
  }

  StreakState get streakState => StreakState(
        current: profile?.currentStreak ?? 0,
        longest: profile?.longestStreak ?? 0,
        lastActive: profile?.lastActiveDate,
      );

  int get currentStreak => StreakCalculator.currentAsOf(streakState, DateTime.now());

  List<WorkoutSession> get recentSessions =>
      sessions.reversed.take(30).toList(growable: false);

  AppData copyWith({
    Profile? profile,
    LadderState? ladder,
    List<WorkoutSession>? sessions,
    bool clearProfile = false,
  }) {
    return AppData(
      profile: clearProfile ? null : (profile ?? this.profile),
      ladder: clearProfile ? null : (ladder ?? this.ladder),
      sessions: sessions ?? this.sessions,
    );
  }
}
