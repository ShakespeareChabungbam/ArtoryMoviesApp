import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:media_kit/media_kit.dart';

class SplashChimeBackend {
  Player? _player;
  bool _disposed = false;
  Future<void>? _opening;

  Future<void> play(Uint8List bytes) {
    if (_disposed) return Future.value();
    return _opening = _open(bytes);
  }

  Future<void> _open(Uint8List bytes) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.ambient,
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
    ));
    if (_disposed) return;
    MediaKit.ensureInitialized();
    final player = _player = Player();
    await player.setVolume(32);
    if (_disposed) return;
    final media = await Media.memory(bytes, type: 'audio/wav');
    if (_disposed) return;
    await player.open(media, play: false);
    if (!_disposed) await player.play();
  }

  Future<void> dispose() async {
    _disposed = true;
    try {
      await _opening;
    } catch (_) {
      // Release a partially initialized player too.
    }
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}
