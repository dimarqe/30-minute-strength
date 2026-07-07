import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_minute_strength/data/models/fitness.dart';
import 'package:thirty_minute_strength/data/models/user_progress.dart';
import 'package:thirty_minute_strength/features/progression/progression_engine.dart';

import '_catalog_loader.dart';

void main() {
  final catalog = loadRealCatalog();
  final engine = LadderProgression(catalog.progression);
  final day0 = DateTime(2026, 6, 1);

  LadderState state({
    int base = 5,
    int successes = 0,
    int failures = 0,
    DateTime? lastBump,
  }) =>
      LadderState(
        base: base,
        assisted: false,
        consecutiveSuccesses: successes,
        consecutiveFailures: failures,
        lastBumpDate: lastBump ?? day0,
      );

  test('one finished session counts but does not bump yet', () {
    final r = engine.apply(state(), finishedInTime: true, today: day0);
    expect(r.outcome, LadderOutcome.held);
    expect(r.state.base, 5);
    expect(r.state.consecutiveSuccesses, 1);
  });

  test('reaching the needed streak bumps the base and resets counters', () {
    final r = engine.apply(state(successes: 1),
        finishedInTime: true, today: day0.add(const Duration(days: 1)));
    expect(r.outcome, LadderOutcome.bumped); // config default = 2
    expect(r.state.base, 6);
    expect(r.state.consecutiveSuccesses, 0);
    expect(r.state.lastBumpDate, day0.add(const Duration(days: 1)));
  });

  test('week-straight rule: with 5 training days, only the 5th completion bumps',
      () {
    var s = state();
    for (var i = 1; i <= 4; i++) {
      final r = engine.apply(s,
          finishedInTime: true, today: day0, successesNeeded: 5);
      expect(r.outcome, LadderOutcome.held, reason: 'session $i holds');
      expect(r.state.base, 5);
      expect(r.state.consecutiveSuccesses, i);
      s = r.state;
    }
    final r5 =
        engine.apply(s, finishedInTime: true, today: day0, successesNeeded: 5);
    expect(r5.outcome, LadderOutcome.bumped);
    expect(r5.state.base, 6);
  });

  test('a miss mid-week resets the week-straight counter', () {
    var s = state(successes: 3);
    final r = engine.apply(s,
        finishedInTime: false, today: day0, successesNeeded: 5);
    expect(r.state.consecutiveSuccesses, 0);
    expect(r.state.base, 5);
  });

  test('a miss resets the success counter', () {
    final r = engine.apply(state(successes: 1), finishedInTime: false, today: day0);
    expect(r.state.consecutiveSuccesses, 0);
    expect(r.state.consecutiveFailures, 1);
    expect(r.state.base, 5);
  });

  test('two consecutive misses drop the base', () {
    final r = engine.apply(state(failures: 1), finishedInTime: false, today: day0);
    expect(r.outcome, LadderOutcome.dropped);
    expect(r.state.base, 4);
    expect(r.state.consecutiveFailures, 0);
  });

  test('the base never drops below the floor', () {
    final r = engine.apply(state(base: 1, failures: 1),
        finishedInTime: false, today: day0);
    expect(r.state.base, 1);
    expect(r.outcome, LadderOutcome.held);
  });

  test('adaptation timer: 14+ days without a bump auto-bumps on a logged session',
      () {
    final r = engine.apply(
      state(lastBump: day0),
      finishedInTime: false, // even a missed session triggers it
      today: day0.add(const Duration(days: 14)),
    );
    expect(r.outcome, LadderOutcome.autoBumped);
    expect(r.state.base, 6);
    expect(r.state.lastBumpDate, day0.add(const Duration(days: 14)));
  });

  test('adaptation timer does not fire when a normal bump just happened', () {
    final r = engine.apply(
      state(successes: 1, lastBump: day0),
      finishedInTime: true,
      today: day0.add(const Duration(days: 20)),
    );
    // The 2-success bump wins; base +1 once, not twice.
    expect(r.outcome, LadderOutcome.bumped);
    expect(r.state.base, 6);
  });

  test('manual retest resets everything', () {
    final s = engine.retest(state(base: 5, successes: 1),
        newBase: 9, assisted: false, today: day0);
    expect(s.base, 9);
    expect(s.consecutiveSuccesses, 0);
    expect(s.lastBumpDate, day0);
  });

  test('fitness level derives from the base', () {
    expect(FitnessLevelX.fromBase(3), FitnessLevel.beginner);
    expect(FitnessLevelX.fromBase(5), FitnessLevel.intermediate);
    expect(FitnessLevelX.fromBase(10), FitnessLevel.advanced);
    expect(FitnessLevelX.fromBase(12, assisted: true), FitnessLevel.beginner);
  });
}
