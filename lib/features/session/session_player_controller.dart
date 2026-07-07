import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/exercise.dart' show workLeadInSeconds;
import '../../services/audio_coach.dart';
import 'session_timeline.dart';

/// Drives the guided session on a 1-second tick, narrating the whole
/// experience so it can be followed without looking at the phone:
///  - rests end in a spoken "get ready" + 5-4-3-2-1 countdown into the work
///  - rep work is paced by a spoken "up / down" cadence at each exercise's own
///    tempo, with a "last one" cue on the final rep.
class SessionPlayerController extends ChangeNotifier {
  SessionPlayerController({
    required this.phases,
    required this.coach,
    required this.secondsPerRep,
    required this.onFinished,
  });

  final List<SessionPhase> phases;
  final AudioCoach coach;

  /// Fallback cadence when a phase doesn't carry its own.
  final int secondsPerRep;
  final VoidCallback onFinished;

  Timer? _timer;
  int _index = 0;
  int _elapsed = 0; // seconds elapsed in the current phase
  bool _paused = false;
  bool _finished = false;

  SessionPhase get phase => phases[_index];
  int get index => _index;
  int get total => phases.length;
  bool get paused => _paused;
  bool get finished => _finished;

  int get secondsRemaining => (phase.seconds - _elapsed).clamp(0, phase.seconds);
  double get phaseProgress =>
      phase.seconds == 0 ? 1 : (_elapsed / phase.seconds).clamp(0.0, 1.0);

  /// Fraction of the whole session completed (by phase count).
  double get overallProgress =>
      phases.isEmpty ? 0 : _index / (phases.length - 1).clamp(1, 9999);

  void start() {
    _enter(0);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void togglePause() {
    _paused = !_paused;
    if (_paused) {
      coach.stop();
      coach.speak('Paused.');
    } else {
      coach.speak('Resuming. ${phase.kind == PhaseKind.work ? "Go!" : ""}');
    }
    notifyListeners();
  }

  void skip() {
    if (phase.kind == PhaseKind.done) return;
    _advance();
  }

  void _enter(int i) {
    _index = i;
    _elapsed = 0;
    final p = phase;
    switch (p.kind) {
      case PhaseKind.work:
        if (!p.isHold) coach.go(); // accent tone under the "Go!"
        coach.speak(p.speech);
        break;
      case PhaseKind.rest:
        coach.rest();
        coach.speak(p.speech);
        break;
      case PhaseKind.done:
        _finished = true;
        coach.finish();
        coach.speak(p.speech);
        _timer?.cancel();
        onFinished();
        break;
    }
    notifyListeners();
  }

  void _tick() {
    if (_paused || _finished) return;
    final p = phase;
    if (p.kind == PhaseKind.done) return;

    _elapsed++;

    if (p.kind == PhaseKind.work && !p.isHold) {
      _narrateCadence(p);
    } else if (p.kind == PhaseKind.work && p.isHold) {
      // Hold (warm-up) phases: tick the last 3 seconds.
      final remaining = p.seconds - _elapsed;
      if (remaining > 0 && remaining <= 3) coach.beat();
    } else if (p.kind == PhaseKind.rest) {
      _narrateRestCountdown(p);
    }

    if (_elapsed >= p.seconds) {
      _advance();
    } else {
      notifyListeners();
    }
  }

  /// Spoken rep pacing, offset by a short lead-in after "Go!":
  /// the first rep opens with "Up", every later rep opens with its NUMBER, and
  /// every rep gets a "Down" mid-rep (longer eccentric than concentric):
  ///   Go! … Up… down… two… down… three… down…
  void _narrateCadence(SessionPhase p) {
    final beat = p.beatSeconds > 0 ? p.beatSeconds : secondsPerRep;
    if (_elapsed >= p.seconds) return;
    final shifted = _elapsed - workLeadInSeconds;
    if (shifted < 0) return; // still in the post-"Go!" breather
    final local = shifted % beat;
    final downOffset = beat == 1 ? 0 : (beat ~/ 2).clamp(1, beat - 1);
    if (local == 0) {
      final repNumber = (shifted ~/ beat) + 1; // rep starting now
      coach.cue(repNumber == 1 ? 'Up.' : '$repNumber');
    } else if (local == downOffset) {
      coach.cue('Down.');
    }
  }

  /// Rests narrate their tail: "ten seconds" at T-10, then 5-4-3-2-1.
  void _narrateRestCountdown(SessionPhase p) {
    final remaining = p.seconds - _elapsed;
    if (remaining == 10) {
      coach.speak('Ten seconds. Get ready.');
    } else if (remaining >= 1 && remaining <= 5) {
      coach.cue('$remaining');
    }
  }

  void _advance() {
    if (_index >= phases.length - 1) {
      _enter(phases.length - 1); // done
    } else {
      _enter(_index + 1);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    coach.stop();
    super.dispose();
  }
}
