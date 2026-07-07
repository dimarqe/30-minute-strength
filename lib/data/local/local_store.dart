import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/profile.dart';
import '../models/user_progress.dart';
import '../models/workout_session.dart';

/// SharedPreferences-backed JSON store. Source of truth for the user's own data
/// so the app is fully usable offline; Supabase sync is layered on top.
class LocalStore {
  LocalStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kProfile = 'profile';
  static const _kLadder = 'ladder_state';
  static const _kSessions = 'sessions';
  static const _kLocalUserId = 'local_user_id';
  static const _kWarmup = 'warmup_enabled';
  static const _kCoachIntro = 'coach_intro_seen';
  static const _kReminderOn = 'reminder_enabled';
  static const _kReminderHour = 'reminder_hour';
  static const _kReminderMinute = 'reminder_minute';

  // --- Local user id (used when Supabase is not configured) ----------------
  String localUserId() {
    var id = _prefs.getString(_kLocalUserId);
    if (id == null) {
      id = 'local-${DateTime.now().microsecondsSinceEpoch}';
      _prefs.setString(_kLocalUserId, id);
    }
    return id;
  }

  // --- Profile -------------------------------------------------------------
  Profile? readProfile() {
    final raw = _prefs.getString(_kProfile);
    if (raw == null) return null;
    return Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> writeProfile(Profile profile) =>
      _prefs.setString(_kProfile, jsonEncode(profile.toJson()));

  // --- Ladder state ----------------------------------------------------------
  LadderState? readLadder() {
    final raw = _prefs.getString(_kLadder);
    if (raw == null) return null;
    return LadderState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> writeLadder(LadderState state) =>
      _prefs.setString(_kLadder, jsonEncode(state.toJson()));

  // --- Sessions ------------------------------------------------------------
  List<WorkoutSession> readSessions() {
    final raw = _prefs.getString(_kSessions);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => WorkoutSession.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> writeSessions(List<WorkoutSession> sessions) {
    final list = sessions.map((s) => s.toJson()).toList();
    return _prefs.setString(_kSessions, jsonEncode(list));
  }

  // --- Settings ------------------------------------------------------------
  bool warmupEnabled() => _prefs.getBool(_kWarmup) ?? false;
  Future<void> setWarmupEnabled(bool v) => _prefs.setBool(_kWarmup, v);

  bool coachIntroSeen() => _prefs.getBool(_kCoachIntro) ?? false;
  Future<void> setCoachIntroSeen() => _prefs.setBool(_kCoachIntro, true);

  bool reminderEnabled() => _prefs.getBool(_kReminderOn) ?? false;
  Future<void> setReminderEnabled(bool v) => _prefs.setBool(_kReminderOn, v);

  int reminderHour() => _prefs.getInt(_kReminderHour) ?? 18;
  int reminderMinute() => _prefs.getInt(_kReminderMinute) ?? 0;
  Future<void> setReminderTime(int hour, int minute) async {
    await _prefs.setInt(_kReminderHour, hour);
    await _prefs.setInt(_kReminderMinute, minute);
  }

  Future<void> clearAll() async {
    await _prefs.remove(_kProfile);
    await _prefs.remove(_kLadder);
    await _prefs.remove(_kSessions);
  }
}
