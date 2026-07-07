import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Synthesizes short PCM WAV tones at runtime and writes them to temp files, so
/// the app needs no bundled audio assets for the metronome / cue beeps.
class ToneGenerator {
  /// Generate a 16-bit mono PCM WAV with a short fade in/out to avoid clicks.
  static Uint8List wav({
    required double freqHz,
    required int milliseconds,
    int sampleRate = 44100,
    double volume = 0.7,
  }) {
    final numSamples = (sampleRate * milliseconds / 1000).round();
    final fade = (sampleRate * 0.005).round(); // 5ms fade
    final byteData = ByteData(44 + numSamples * 2);

    // RIFF header
    _writeString(byteData, 0, 'RIFF');
    byteData.setUint32(4, 36 + numSamples * 2, Endian.little);
    _writeString(byteData, 8, 'WAVE');
    // fmt chunk
    _writeString(byteData, 12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little); // PCM chunk size
    byteData.setUint16(20, 1, Endian.little); // audio format = PCM
    byteData.setUint16(22, 1, Endian.little); // channels = 1
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    byteData.setUint16(32, 2, Endian.little); // block align
    byteData.setUint16(34, 16, Endian.little); // bits per sample
    // data chunk
    _writeString(byteData, 36, 'data');
    byteData.setUint32(40, numSamples * 2, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      var env = volume;
      if (i < fade) env *= i / fade;
      if (i > numSamples - fade) env *= (numSamples - i) / fade;
      final sample = (sin(2 * pi * freqHz * t) * env * 32767).round().clamp(-32768, 32767);
      byteData.setInt16(44 + i * 2, sample, Endian.little);
    }
    return byteData.buffer.asUint8List();
  }

  static void _writeString(ByteData d, int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      d.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  /// Write [bytes] to a named temp file and return its path.
  static Future<String> writeTemp(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
