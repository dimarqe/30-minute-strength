/// Pure streak logic. A day is "active" when the user completes the prescribed
/// activity OR logs a rest/cardio day (rest does not break the streak). Missing
/// a day entirely breaks the streak.
library;

class StreakState {
  const StreakState({
    required this.current,
    required this.longest,
    required this.lastActive,
  });

  final int current;
  final int longest;
  final DateTime? lastActive; // date-only (midnight)

  const StreakState.empty()
      : current = 0,
        longest = 0,
        lastActive = null;

  StreakState copyWith({int? current, int? longest, DateTime? lastActive}) {
    return StreakState(
      current: current ?? this.current,
      longest: longest ?? this.longest,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}

class StreakCalculator {
  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _daysBetween(DateTime a, DateTime b) =>
      _dateOnly(b).difference(_dateOnly(a)).inDays;

  /// Record an active day ([today]) and return the new streak state.
  /// Calling twice on the same day is a no-op for the count.
  static StreakState recordActivity(StreakState state, DateTime today) {
    final t = _dateOnly(today);
    final last = state.lastActive;

    int newCurrent;
    if (last == null) {
      newCurrent = 1;
    } else {
      final gap = _daysBetween(last, t);
      if (gap == 0) {
        return state; // already counted today
      } else if (gap == 1) {
        newCurrent = state.current + 1; // consecutive day
      } else {
        newCurrent = 1; // streak was broken, this starts a new one
      }
    }

    return StreakState(
      current: newCurrent,
      longest: newCurrent > state.longest ? newCurrent : state.longest,
      lastActive: t,
    );
  }

  /// The streak as of [today] without recording new activity — used on app
  /// open. If more than one day has passed since the last active day, the
  /// running streak has lapsed and shows as 0 until the user trains again.
  static int currentAsOf(StreakState state, DateTime today) {
    final last = state.lastActive;
    if (last == null) return 0;
    final gap = _daysBetween(last, today);
    return gap <= 1 ? state.current : 0;
  }
}
