import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_minute_strength/features/streak/streak_calculator.dart';

void main() {
  DateTime d(int day) => DateTime(2026, 6, day);

  test('first activity starts a streak of 1', () {
    final s = StreakCalculator.recordActivity(const StreakState.empty(), d(1));
    expect(s.current, 1);
    expect(s.longest, 1);
    expect(s.lastActive, d(1));
  });

  test('consecutive days increment the streak', () {
    var s = StreakCalculator.recordActivity(const StreakState.empty(), d(1));
    s = StreakCalculator.recordActivity(s, d(2));
    s = StreakCalculator.recordActivity(s, d(3));
    expect(s.current, 3);
    expect(s.longest, 3);
  });

  test('a rest/cardio day logged the next day keeps the streak alive', () {
    // Days 1-6 trained, day 7 logged as rest -> still counts as an active day.
    var s = const StreakState.empty();
    for (var i = 1; i <= 7; i++) {
      s = StreakCalculator.recordActivity(s, d(i));
    }
    expect(s.current, 7);
  });

  test('recording twice on the same day does not double count', () {
    var s = StreakCalculator.recordActivity(const StreakState.empty(), d(1));
    s = StreakCalculator.recordActivity(s, d(1));
    expect(s.current, 1);
  });

  test('missing a full day resets the streak to 1', () {
    var s = StreakCalculator.recordActivity(const StreakState.empty(), d(1));
    s = StreakCalculator.recordActivity(s, d(2));
    // skips day 3 entirely
    s = StreakCalculator.recordActivity(s, d(4));
    expect(s.current, 1);
    expect(s.longest, 2); // longest preserved
  });

  test('currentAsOf lapses to 0 after more than a day of inactivity', () {
    final s = StreakState(current: 5, longest: 5, lastActive: d(1));
    expect(StreakCalculator.currentAsOf(s, d(1)), 5); // same day
    expect(StreakCalculator.currentAsOf(s, d(2)), 5); // yesterday -> still alive
    expect(StreakCalculator.currentAsOf(s, d(3)), 0); // gap -> lapsed
  });
}
