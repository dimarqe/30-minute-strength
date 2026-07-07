import '../../data/catalog/exercise_catalog.dart';
import '../../data/models/exercise.dart';
import '../../data/models/session_plan.dart';

enum PhaseKind { work, rest, done }

/// One step in the guided session the audio coach walks through.
class SessionPhase {
  const SessionPhase({
    required this.kind,
    required this.title,
    required this.detail,
    required this.speech,
    required this.seconds,
    this.isHold = false,
    this.reps = 0,
    this.beatSeconds = 0,
  });

  final PhaseKind kind;
  final String title;
  final String detail;
  final String speech;
  final int seconds; // duration for work/rest; 0 for done
  final bool isHold;
  final int reps;

  /// Seconds per rep for spoken "up / down" cadence (0 = no cadence).
  final int beatSeconds;

  factory SessionPhase.work({
    required String title,
    required String detail,
    required String speech,
    required int seconds,
    required bool isHold,
    required int reps,
    int beatSeconds = 0,
  }) =>
      SessionPhase(
        kind: PhaseKind.work,
        title: title,
        detail: detail,
        speech: speech,
        seconds: seconds,
        isHold: isHold,
        reps: reps,
        beatSeconds: beatSeconds,
      );

  factory SessionPhase.rest(
          {required int seconds, required String detail, required String speech}) =>
      SessionPhase(
          kind: PhaseKind.rest,
          title: 'Rest',
          detail: detail,
          speech: speech,
          seconds: seconds);

  static const done = SessionPhase(
    kind: PhaseKind.done,
    title: 'Done',
    detail: '',
    speech: 'Ladder complete. Great work — your streak is safe.',
    seconds: 0,
  );
}

/// Seconds the coach counts down before the first exercise begins.
const int prepSeconds = 10;

/// Flatten a [LadderPlan] into ordered phases: a 10-second narrated countdown
/// into the first exercise, then for each rung every exercise with a short
/// rest between them and a long rest before descending. Every rest ends in a
/// spoken countdown (handled by the player), so the whole session can be
/// followed by ear alone.
List<SessionPhase> buildTimeline(
  LadderPlan plan,
  RestConfig rests, {
  List<WarmupItem> warmup = const [],
}) {
  final phases = <SessionPhase>[];

  for (final w in warmup) {
    phases.add(SessionPhase.work(
      title: w.name,
      detail: 'Warm-up · ${w.prescription}',
      speech: '${w.name}. ${w.prescription}.',
      seconds: 30,
      isHold: true,
      reps: 0,
    ));
  }

  final rungCount = plan.rungs.length;
  if (rungCount > 0 && plan.exercises.isNotEmpty) {
    final first = plan.exercises.first;
    final firstReps = plan.rungs.first.repsFor(first);
    phases.add(SessionPhase.rest(
      seconds: prepSeconds,
      detail:
          'First up: ${first.displayName(plan.assisted)} · $firstReps reps',
      speech: 'First up: $firstReps ${first.displayName(plan.assisted)}. '
          'Get ready.',
    ));
  }

  for (var r = 0; r < rungCount; r++) {
    final rung = plan.rungs[r];
    final isLastRung = r == rungCount - 1;

    for (var i = 0; i < plan.exercises.length; i++) {
      final ex = plan.exercises[i];
      final reps = rung.repsFor(ex);
      final name = ex.displayName(plan.assisted);
      final isLastExercise = i == plan.exercises.length - 1;

      phases.add(SessionPhase.work(
        title: name,
        detail: 'Rung ${r + 1} of $rungCount · $reps reps',
        speech: 'Go!',
        // A short lead-in after "Go!" lets the user get into position before
        // the first "Up" cue.
        seconds: workLeadInSeconds + reps * ex.secondsPerRep,
        isHold: false,
        reps: reps,
        beatSeconds: ex.secondsPerRep,
      ));

      if (!isLastExercise) {
        final next = plan.exercises[i + 1];
        phases.add(SessionPhase.rest(
          seconds: rests.shortSeconds,
          detail: 'Next: ${next.displayName(plan.assisted)} · '
              '${rung.repsFor(next)} reps',
          speech: 'Done. Rest. Next: ${rung.repsFor(next)} '
              '${next.displayName(plan.assisted)}.',
        ));
      } else if (!isLastRung) {
        final nextRung = plan.rungs[r + 1];
        final nextFirst = plan.exercises.first;
        phases.add(SessionPhase.rest(
          seconds: rests.longSeconds,
          detail: 'Rung done! Next rung: ${nextRung.chinups} chin-ups',
          speech: 'Rung complete. Long rest. Next rung: '
              '${nextRung.repsFor(nextFirst)} '
              '${nextFirst.displayName(plan.assisted)}.',
        ));
      }
    }
  }

  phases.add(SessionPhase.done);
  return phases;
}
