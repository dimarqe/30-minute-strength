import 'package:audio_session/audio_session.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import 'tone_generator.dart';

/// Drives the hands-free experience: spoken announcements (TTS) plus synthesized
/// cue/metronome tones, mixed so beeps duck under speech. Every call is guarded
/// so a missing audio backend never crashes a workout.
class AudioCoach {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _beat = AudioPlayer();
  final AudioPlayer _go = AudioPlayer();
  final AudioPlayer _rest = AudioPlayer();
  final AudioPlayer _finish = AudioPlayer();

  bool _ready = false;
  bool enabled = true;

  Future<void> init() async {
    if (_ready) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());

      await _configureVoice();
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      try {
        // QUEUE_ADD: short cadence cues append instead of cutting each other
        // off. Long announcements still flush via speak()'s stop().
        await _tts.setQueueMode(1);
      } catch (_) {/* platform without queue modes */}

      final beat = await ToneGenerator.writeTemp(
          'beat.wav', ToneGenerator.wav(freqHz: 880, milliseconds: 90));
      final go = await ToneGenerator.writeTemp(
          'go.wav', ToneGenerator.wav(freqHz: 1320, milliseconds: 220));
      final rest = await ToneGenerator.writeTemp(
          'rest.wav', ToneGenerator.wav(freqHz: 520, milliseconds: 260));
      final finish = await ToneGenerator.writeTemp(
          'finish.wav', ToneGenerator.wav(freqHz: 990, milliseconds: 600));

      await _beat.setFilePath(beat);
      await _go.setFilePath(go);
      await _rest.setFilePath(rest);
      await _finish.setFilePath(finish);
      _ready = true;
    } catch (_) {
      _ready = false; // degrade silently
    }
  }

  /// Pick a natural FEMALE voice, preferring LOCAL voices — network voices
  /// synthesize with round-trip latency, which made rapid rep cues arrive
  /// late and get flushed by the next cue (numbers going silent mid-set).
  Future<void> _configureVoice() async {
    try {
      final engines = await _tts.getEngines;
      if (engines is List && engines.contains('com.google.android.tts')) {
        await _tts.setEngine('com.google.android.tts');
      }
    } catch (_) {/* not Android or engine query unsupported */}

    try {
      await _tts.setLanguage('en-US');
      final voices = await _tts.getVoices;
      if (voices is List) {
        final enVoices = voices
            .whereType<Map>()
            .where((v) => '${v['locale']}'.toLowerCase().startsWith('en'))
            .toList();

        // Known female voice markers: explicit "female", Google's female
        // variants (tpf/sfg/iob/ioa), Samsung's SMTf.
        const femaleTokens = ['female', 'tpf', 'sfg', 'iob', 'ioa', 'smtf'];
        int score(Map v) {
          final name = '${v['name']}'.toLowerCase();
          var s = 0;
          if (femaleTokens.any(name.contains)) s += 100;
          if (!name.contains('network')) s += 10; // local = low latency
          if ('${v['locale']}'.toLowerCase().startsWith('en-us')) s += 1;
          return s;
        }

        Map? pick;
        var best = 0;
        for (final v in enVoices) {
          final s = score(v);
          if (s > best) {
            best = s;
            pick = v;
          }
        }
        if (pick != null && best >= 100) {
          await _tts.setVoice(
              {'name': '${pick['name']}', 'locale': '${pick['locale']}'});
        }
      }
    } catch (_) {/* keep device default voice */}
  }

  /// Announcements: flush whatever is playing, then speak.
  Future<void> speak(String text) async {
    if (!enabled) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {/* ignore */}
  }

  /// Short rhythm cues ("Up", "Down", rep numbers, countdown digits): queue
  /// after the current utterance instead of cutting it off, so no cue is ever
  /// silently dropped.
  Future<void> cue(String text) async {
    if (!enabled) return;
    try {
      await _tts.speak(text);
    } catch (_) {/* ignore */}
  }

  Future<void> _play(AudioPlayer p) async {
    if (!enabled || !_ready) return;
    try {
      await p.seek(Duration.zero);
      await p.play();
    } catch (_) {/* ignore */}
  }

  Future<void> beat() => _play(_beat);
  Future<void> go() => _play(_go);
  Future<void> rest() => _play(_rest);
  Future<void> finish() => _play(_finish);

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
    await _beat.dispose();
    await _go.dispose();
    await _rest.dispose();
    await _finish.dispose();
  }
}
