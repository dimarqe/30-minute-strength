import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../models/leaderboard_entry.dart';
import '../models/profile.dart';
import '../models/user_progress.dart' show LadderState;
import '../models/workout_session.dart';

/// Best-effort cloud sync. Every method is a no-op (or returns empty) when
/// Supabase is not configured or a call fails, so local/offline mode is never
/// broken by network problems.
class RemoteSync {
  SupabaseClient? get _client {
    if (!Env.hasSupabase) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null; // not initialized
    }
  }

  bool get isAvailable => _client != null;

  /// The signed-in (possibly anonymous) user id, if any.
  String? get userId => _client?.auth.currentUser?.id;

  bool get isAnonymous => _client?.auth.currentUser?.isAnonymous ?? false;
  String? get userEmail => _client?.auth.currentUser?.email;

  Future<void> upsertProfile(Profile profile) async {
    final c = _client;
    if (c == null) return;
    try {
      await c.from('profiles').upsert(profile.toJson());
    } catch (_) {/* best effort */}
  }

  Future<void> upsertLadder(String uid, LadderState ladder) async {
    final c = _client;
    if (c == null) return;
    try {
      await c
          .from('ladder_progress')
          .upsert({'user_id': uid, ...ladder.toJson()});
    } catch (_) {/* best effort */}
  }

  Future<void> insertSession(WorkoutSession session) async {
    final c = _client;
    if (c == null) return;
    try {
      await c.from('workout_sessions').insert(session.toJson());
    } catch (_) {/* best effort */}
  }

  /// Pull the server-side profile (e.g. after signing in on a new device).
  Future<Profile?> fetchProfile(String uid) async {
    final c = _client;
    if (c == null) return null;
    try {
      final row = await c.from('profiles').select().eq('id', uid).maybeSingle();
      return row == null ? null : Profile.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  Future<List<LeaderboardEntry>> leaderboard({String? fitnessLevel, int limit = 100}) async {
    final c = _client;
    if (c == null) return const [];
    try {
      final data = await c.rpc('get_leaderboard', params: {
        'p_fitness_level': fitnessLevel,
        'p_limit': limit,
      });
      return (data as List)
          .map((e) => LeaderboardEntry.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<int?> myRank({String? fitnessLevel}) async {
    final c = _client;
    if (c == null) return null;
    try {
      final data = await c.rpc('get_my_rank', params: {'p_fitness_level': fitnessLevel});
      return (data as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  /// Upgrade an anonymous account to an email/password account.
  Future<void> upgradeWithEmail(String email, String password) async {
    final c = _client;
    if (c == null) throw StateError('Cloud features are not configured.');
    await c.auth.updateUser(UserAttributes(email: email, password: password));
  }
}
