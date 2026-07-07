import '../../data/models/exercise.dart';
import '../../data/models/user_progress.dart';

enum LadderOutcome {
  /// Base went up from consistent completions.
  bumped,

  /// Base went up because the adaptation window elapsed without a bump.
  autoBumped,

  /// Base went down after repeated non-completions.
  dropped,

  /// No change.
  held,
}

class LadderResult {
  const LadderResult(this.state, this.outcome);
  final LadderState state;
  final LadderOutcome outcome;
}

/// Moves the chin-up base in response to logged sessions:
///  1. A full training week of completed ladders in a row -> base +1.
///     ([successesNeeded] — the user's weekly ladder-day count — is supplied
///     by the caller; falls back to [config.successesToBump].)
///  2. [config.failuresToDrop] consecutive misses -> base −1 (floored).
///  3. Adaptation timer: if the base hasn't increased in [config.autoBumpDays]
///     while the user keeps logging sessions, bump anyway — average time to
///     build the strength/conditioning for one more rep.
class LadderProgression {
  LadderProgression(this.config);

  final ProgressionConfig config;

  LadderResult apply(
    LadderState state, {
    required bool finishedInTime,
    required DateTime today,
    int? successesNeeded,
  }) {
    final needed = (successesNeeded ?? config.successesToBump).clamp(1, 14);
    var s = state;
    LadderOutcome outcome = LadderOutcome.held;

    if (finishedInTime) {
      final successes = s.consecutiveSuccesses + 1;
      if (successes >= needed && s.base < config.maxBase) {
        s = s.copyWith(
          base: s.base + 1,
          consecutiveSuccesses: 0,
          consecutiveFailures: 0,
          lastBumpDate: today,
        );
        outcome = LadderOutcome.bumped;
      } else {
        s = s.copyWith(consecutiveSuccesses: successes, consecutiveFailures: 0);
      }
    } else {
      final failures = s.consecutiveFailures + 1;
      if (failures >= config.failuresToDrop && s.base > config.minBase) {
        s = s.copyWith(
          base: s.base - 1,
          consecutiveSuccesses: 0,
          consecutiveFailures: 0,
          lastBumpDate: today,
        );
        outcome = LadderOutcome.dropped;
      } else {
        s = s.copyWith(consecutiveFailures: failures, consecutiveSuccesses: 0);
      }
    }

    // Adaptation timer: the user is actively logging (this call is a session),
    // so if nothing has bumped the base upward in the window, bump it now.
    if (outcome == LadderOutcome.held && s.base < config.maxBase) {
      final last = s.lastBumpDate;
      if (last != null && today.difference(last).inDays >= config.autoBumpDays) {
        s = s.copyWith(
          base: s.base + 1,
          consecutiveSuccesses: 0,
          consecutiveFailures: 0,
          lastBumpDate: today,
        );
        outcome = LadderOutcome.autoBumped;
      }
    }

    return LadderResult(s, outcome);
  }

  /// Manual max retest — resets counters and the adaptation timer.
  LadderState retest(LadderState state,
      {required int newBase, required bool assisted, required DateTime today}) {
    return LadderState(
      base: newBase.clamp(config.minBase, config.maxBase),
      assisted: assisted,
      consecutiveSuccesses: 0,
      consecutiveFailures: 0,
      lastBumpDate: today,
    );
  }
}
