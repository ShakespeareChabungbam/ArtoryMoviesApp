import 'dart:math' as math;
import 'dart:typed_data';

import 'splash_chime_stub.dart'
    if (dart.library.io) 'splash_chime_native.dart'
    if (dart.library.js_interop) 'splash_chime_web.dart';

/// A single quiet, original two-note ident. Playback is optional and never
/// blocks startup. No remote audio, new plugin or large audio asset is needed.
class SplashChime {
  final _backend = SplashChimeBackend();
  bool _played = false;
  bool _disposed = false;

  Future<void> play() async {
    if (_played || _disposed) return;
    _played = true;
    try {
      await _backend.play(createSplashChime());
    } catch (_) {
      // Audio output and browser autoplay are optional capabilities.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _backend.dispose();
    } catch (_) {
      // Cleanup must not delay navigation.
    }
  }
}

/// 0.95 seconds of mono PCM with a gentle attack and a zero-amplitude tail.
Uint8List createSplashChime() {
  const rate = 22050;
  const duration = 0.95;
  const samples = (rate * duration) ~/ 1;
  final bytes = ByteData(44 + samples * 2);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  bytes.setUint32(4, 36 + samples * 2, Endian.little);
  text(8, 'WAVEfmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, rate, Endian.little);
  bytes.setUint32(28, rate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  text(36, 'data');
  bytes.setUint32(40, samples * 2, Endian.little);
  for (var i = 0; i < samples; i++) {
    final t = i / rate;
    var signal = 0.0;
    for (final note in [(523.25, 0.0), (783.99, 0.12)]) {
      final elapsed = t - note.$2;
      if (elapsed < 0) continue;
      final attack = (elapsed / 0.035).clamp(0.0, 1.0);
      final tail = ((duration - t) / 0.16).clamp(0.0, 1.0);
      final envelope = attack * attack * math.exp(-elapsed * 5.5) * tail * tail;
      signal += math.sin(2 * math.pi * note.$1 * elapsed) * envelope * 0.13;
      signal +=
          math.sin(2 * math.pi * note.$1 * 2 * elapsed) * envelope * 0.014;
    }
    bytes.setInt16(44 + i * 2, (signal * 32767).round(), Endian.little);
  }
  return bytes.buffer.asUint8List();
}
