import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class SplashChimeBackend {
  web.HTMLAudioElement? _audio;
  bool _disposed = false;

  Future<void> play(Uint8List bytes) async {
    if (_disposed) return;
    final audio = web.HTMLAudioElement()
      ..src = Uri.dataFromBytes(bytes, mimeType: 'audio/wav').toString()
      ..volume = 0.32;
    _audio = audio;
    try {
      await audio.play().toDart;
    } catch (_) {
      // Leave a browser that blocks autoplay silent; never queue a later chime.
      await dispose();
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    final audio = _audio;
    _audio = null;
    if (audio == null) return;
    audio.pause();
    audio.removeAttribute('src');
    audio.load();
  }
}
