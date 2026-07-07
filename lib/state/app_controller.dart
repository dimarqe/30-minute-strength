import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/local_store.dart';
import '../data/models/fitness.dart';
import '../data/models/profile.dart';
import '../data/models/user_progress.dart';
import '../data/models/workout_session.dart';
import '../data/supabase/remote_sync.dart';
import '../features/progression/progression_engine.dart';
import '../features/streak/streak_calculator.dart';
import 'app_data.dart';
import 'providers.dart';

/// Owns the user-scoped state, persists it locally, and best-effort syncs to
/// Supabase. The single place workouts, the ladder base, and streaks change.
class AppController extends Notifier<AppData> {
  late final LocalStore _store = ref.read(localStoreProvider);
  late final RemoteSync _remote = ref.read(remoteSyncProvider);
  late final LadderProgression _engine = ref.read(ladderProgressionProvider);

  @override
  AppData build() {
    return AppData(
      profile: _store.readProfile(),
      ladder: _store.readLadder(),
      sessions: _store.readSessions(),
    );
  }

  String get _userId => _remote.userId ?? _store.localUserId();

  Future<void> completeOnboarding({
    required Set<String> equipment,
    required int base,
    required bool assisted,
    required Set<int> restDays,
    String? displayName,
  }) async {
    final today = DateTime.now();
    final ladder = LadderState(
      base: base,
      assisted: assisted,
      lastBumpDate: DateTime(today.year, today.month, today.day),
    );
    final profile = Profile(
      id: _userId,
      displayName: (displayName ?? '').trim().isEmpty ? null : displayName!.trim(),
      fitnessLevel: FitnessLevelX.fromBase(base, assisted: assisted),
      equipment: equipment,
      restDays: restDays,
    );

    await _store.writeProfile(profile);
    await _store.writeLadder(ladder);
    state = state.copyWith(profile: profile, ladder: ladder);

    await _remote.upsertProfile(profile);
    await _remote.upsertLadder(_userId, ladder);
  }

  /// Record a ladder session. [finishedInTime] drives the base adjustment;
  /// [rungReached] (chin-up count of the lowest rung reached) is stored for
  /// unfinished ladders.
  Future<SessionSummary> recordWorkout({
    required bool finishedInTime,
    int? rungReached,
    required int durationSeconds,
  }) async {
    final current = state.ladder;
    final changes = <String>[];
    LadderState? updated;

    if (current != null) {
      // The base grows only after a FULL training week of completed ladders.
      final needed = state.profile?.weeklyTrainingTarget ?? 5;
      final result = _engine.apply(
        current,
        finishedInTime: finishedInTime,
        today: DateTime.now(),
        successesNeeded: needed,
      );
      updated = result.state;
      switch (result.outcome) {
        case LadderOutcome.bumped:
          changes.add('A full week of completed ladders — base up to '
              '${updated.base} chin-ups 💪');
        case LadderOutcome.autoBumped:
          changes.add("It's been a while at ${current.base} — bumped you to "
              '${updated.base}. Your body has had time to adapt.');
        case LadderOutcome.dropped:
          changes.add('Eased the base back to ${updated.base} so you can own '
              'every rung.');
        case LadderOutcome.held:
          if (finishedInTime) {
            final left = needed - updated.consecutiveSuccesses;
            changes.add('Completed! $left more clean '
                '${left == 1 ? "session" : "sessions"} this week and the '
                'ladder grows.');
          }
      }
      await _store.writeLadder(updated);
      await _remote.upsertLadder(_userId, updated);
    }

    final streak = await _logDay(
      DayType.ladder,
      durationSeconds: durationSeconds,
      completed: finishedInTime,
      rungReached: rungReached,
      ladderOverride: updated,
    );
    return SessionSummary(streak: streak, changes: changes);
  }

  /// Log a rest or cardio day — counts toward the streak so resting doesn't
  /// break it.
  Future<int> logDay(DayType type, {int? durationSeconds}) =>
      _logDay(type, durationSeconds: durationSeconds);

  Future<int> _logDay(
    DayType type, {
    int? durationSeconds,
    bool completed = true,
    int? rungReached,
    LadderState? ladderOverride,
  }) async {
    final today = DateTime.now();
    final session = WorkoutSession(
      id: 'sess-${today.microsecondsSinceEpoch}',
      userId: _userId,
      date: DateTime(today.year, today.month, today.day),
      dayType: type,
      durationSeconds: durationSeconds,
      completed: completed,
      completedAt: today,
      rungReached: rungReached,
    );
    final sessions = [...state.sessions, session];

    final newStreak = StreakCalculator.recordActivity(state.streakState, today);
    final ladder = ladderOverride ?? state.ladder;
    final profile = state.profile?.copyWith(
      currentStreak: newStreak.current,
      longestStreak: newStreak.longest,
      lastActiveDate: newStreak.lastActive,
      fitnessLevel: ladder == null
          ? null
          : FitnessLevelX.fromBase(ladder.base, assisted: ladder.assisted),
    );

    await _store.writeSessions(sessions);
    if (profile != null) await _store.writeProfile(profile);
    state = state.copyWith(sessions: sessions, profile: profile, ladder: ladder);

    await _remote.insertSession(session);
    if (profile != null) await _remote.upsertProfile(profile);
    return newStreak.current;
  }

  /// Manually nudge the ladder up or down by the user's own judgement.
  /// Resets the streak counters and the adaptation timer like a retest.
  Future<int> adjustBase(int delta) async {
    final current = state.ladder;
    if (current == null) return 0;
    await retestMax(newBase: current.base + delta, assisted: current.assisted);
    return state.ladder?.base ?? current.base;
  }

  /// Manual chin-up max retest from the profile screen.
  Future<void> retestMax({required int newBase, required bool assisted}) async {
    final current = state.ladder;
    if (current == null) return;
    final updated = _engine.retest(
      current,
      newBase: newBase,
      assisted: assisted,
      today: DateTime.now(),
    );
    final profile = state.profile?.copyWith(
      fitnessLevel: FitnessLevelX.fromBase(updated.base, assisted: updated.assisted),
    );
    await _store.writeLadder(updated);
    if (profile != null) await _store.writeProfile(profile);
    state = state.copyWith(ladder: updated, profile: profile);
    await _remote.upsertLadder(_userId, updated);
    if (profile != null) await _remote.upsertProfile(profile);
  }

  Future<void> updateProfile({
    Set<String>? equipment,
    Set<int>? restDays,
    String? displayName,
    bool clearDisplayName = false,
  }) async {
    final current = state.profile;
    if (current == null) return;
    final updated = current.copyWith(
      equipment: equipment,
      restDays: restDays,
      displayName: displayName,
      clearDisplayName: clearDisplayName,
    );
    await _store.writeProfile(updated);
    state = state.copyWith(profile: updated);
    await _remote.upsertProfile(updated);
  }

  Future<void> resetAll() async {
    await _store.clearAll();
    state = const AppData();
  }
}

/// Result of logging a workout, for end-of-session feedback.
class SessionSummary {
  const SessionSummary({required this.streak, required this.changes});
  final int streak;
  final List<String> changes;
}
