import 'dart:async';

import 'package:flutter/foundation.dart';

enum StreamingPlaybackPhase {
  loadingPage,
  ready,
  playing,
  buffering,
  paused,
  ended,
  failed
}

/// Recovers from failed sources without timing out a player waiting for a tap.
class StreamingPlaybackController extends ChangeNotifier {
  static final _mediaFailure = RegExp(
      r'SourceBuffer.*(?:has been removed|append failed)|MEDIA_ERR_(?:DECODE|SRC_NOT_SUPPORTED)|no compatible source was found',
      caseSensitive: false);

  final int serverCount;
  final Set<int> excludedFromFallback;
  final Set<int> _attempted = {};
  Timer? _timeout;
  bool _disposed = false;
  bool _mediaError = false;
  int _serverIndex;
  int _attempt = 0;
  bool _recovering = false;
  String? _error;
  StreamingPlaybackPhase _phase = StreamingPlaybackPhase.loadingPage;

  StreamingPlaybackController(
      {required this.serverCount,
      int initialServerIndex = 0,
      Set<int> excludedFromFallback = const {}})
      : assert(serverCount > 0),
        assert(initialServerIndex >= 0 && initialServerIndex < serverCount),
        excludedFromFallback = Set.unmodifiable(excludedFromFallback),
        _serverIndex = initialServerIndex {
    _attempted.add(initialServerIndex);
    _watch(const Duration(seconds: 25), 'The server took too long to respond.');
  }

  int get serverIndex => _serverIndex;
  int get attempt => _attempt;
  bool get recovering => _recovering;
  String? get error => _error;
  StreamingPlaybackPhase get phase => _phase;
  bool get loading =>
      _phase == StreamingPlaybackPhase.loadingPage ||
      _phase == StreamingPlaybackPhase.buffering;

  bool isCurrent(int attempt) => !_disposed && attempt == _attempt;

  void _cancelTimeout() {
    _timeout?.cancel();
    _timeout = null;
    _mediaError = false;
  }

  void _watch(Duration duration, String message) {
    _cancelTimeout();
    final attempt = _attempt;
    _timeout = Timer(duration, () => failed(attempt, message));
  }

  void _open(int index, {required bool recovering}) {
    _cancelTimeout();
    _serverIndex = index;
    _attempted.add(index);
    _attempt++;
    _phase = StreamingPlaybackPhase.loadingPage;
    _recovering = recovering;
    _error = null;
    _watch(const Duration(seconds: 25), 'The server took too long to respond.');
    notifyListeners();
  }

  void selectServer(int index, {bool reload = false}) {
    if (_disposed || index < 0 || index >= serverCount) return;
    if (index == _serverIndex && !reload) return;
    _attempted.clear();
    _open(index, recovering: false);
  }

  void pageLoaded(int attempt) {
    if (!isCurrent(attempt) || _phase != StreamingPlaybackPhase.loadingPage) {
      return;
    }
    _cancelTimeout();
    _phase = StreamingPlaybackPhase.ready;
    _recovering = false;
    notifyListeners();
  }

  void playbackEvent(int attempt, String event, {bool expectProgress = false}) {
    if (!isCurrent(attempt) || _phase == StreamingPlaybackPhase.failed) return;
    switch (event) {
      case 'playing':
        _cancelTimeout();
        if (expectProgress) {
          _watch(const Duration(seconds: 35),
              'The player stopped reporting video progress.');
        }
        if (_phase == StreamingPlaybackPhase.playing) return;
        _phase = StreamingPlaybackPhase.playing;
        _recovering = false;
      case 'buffering':
        if (_phase == StreamingPlaybackPhase.buffering) return;
        _phase = StreamingPlaybackPhase.buffering;
        _watch(const Duration(seconds: 30), 'The video buffered for too long.');
      case 'error':
        // Give HLS players time to refresh a segment or replace their source.
        if (_mediaError) return;
        _phase = StreamingPlaybackPhase.buffering;
        _watch(const Duration(seconds: 8), 'The video could not be played.');
        _mediaError = true;
      case 'paused':
        // A fatal player error can pause the video as part of its cleanup.
        if (_mediaError) return;
        _cancelTimeout();
        if (_phase == StreamingPlaybackPhase.paused) return;
        _phase = StreamingPlaybackPhase.paused;
        _recovering = false;
      case 'ended':
        _cancelTimeout();
        if (_phase == StreamingPlaybackPhase.ended) return;
        _phase = StreamingPlaybackPhase.ended;
        _recovering = false;
      default:
        return;
    }
    notifyListeners();
  }

  void consoleError(int attempt, String message) {
    if (_mediaFailure.hasMatch(message)) playbackEvent(attempt, 'error');
  }

  void failed(int attempt, String message) {
    if (!isCurrent(attempt) || _phase == StreamingPlaybackPhase.failed) return;
    _cancelTimeout();
    for (var offset = 1; offset < serverCount; offset++) {
      final next = (_serverIndex + offset) % serverCount;
      if (!_attempted.contains(next) && !excludedFromFallback.contains(next)) {
        _open(next, recovering: true);
        return;
      }
    }
    _phase = StreamingPlaybackPhase.failed;
    _recovering = false;
    _error = 'None of the servers could connect to this title. '
        'Check your connection, retry, or open the source in your browser. '
        '$message';
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimeout();
    super.dispose();
  }
}
