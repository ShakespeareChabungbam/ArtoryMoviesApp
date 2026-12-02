import 'package:artory_movies/services/streaming_playback_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<StreamingPlaybackController> create(WidgetTester tester,
      {int count = 5, Set<int> excludedFromFallback = const {}}) async {
    final controller = StreamingPlaybackController(
        serverCount: count, excludedFromFallback: excludedFromFallback);
    await tester.pumpWidget(_PlaybackOwner(controller: controller));
    return controller;
  }

  testWidgets('tries each source once before showing a playback error',
      (tester) async {
    final playback = await create(tester);
    for (var index = 0; index < 5; index++) {
      expect(playback.serverIndex, index);
      expect(playback.error, isNull);
      playback.failed(playback.attempt, 'Connection failed.');
    }
    expect(playback.phase, StreamingPlaybackPhase.failed);
    expect(playback.loading, isFalse);
    expect(playback.error, contains('None of the servers'));
    final attempt = playback.attempt;
    await tester.pump(const Duration(minutes: 3));
    expect(playback.attempt, attempt);
  });

  testWidgets('a slow page switches sources without showing an error',
      (tester) async {
    final playback = await create(tester);
    await tester.pump(const Duration(seconds: 25));
    expect(playback.serverIndex, 1);
    expect(playback.recovering, isTrue);
    expect(playback.error, isNull);
  });

  testWidgets('automatic recovery skips blocked sources but allows manual use',
      (tester) async {
    final playback = await create(tester, excludedFromFallback: {1});
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.serverIndex, 2);
    playback.selectServer(1);
    expect(playback.serverIndex, 1);
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.serverIndex, 2);
  });

  testWidgets('recovery stops after every eligible source has failed',
      (tester) async {
    final playback = await create(tester, count: 3, excludedFromFallback: {1});
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.serverIndex, 2);
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.phase, StreamingPlaybackPhase.failed);
    expect(playback.attempt, 1);
  });

  testWidgets('a loaded page can wait for the viewer to press Play',
      (tester) async {
    final playback = await create(tester);
    playback.pageLoaded(playback.attempt);
    await tester.pump(const Duration(minutes: 3));
    expect(playback.serverIndex, 0);
    expect(playback.phase, StreamingPlaybackPhase.ready);
    expect(playback.error, isNull);
  });

  testWidgets('page load completion does not cancel video buffering recovery',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'buffering');
    playback.pageLoaded(playback.attempt);
    await tester.pump(const Duration(seconds: 30));
    expect(playback.serverIndex, 1);
  });

  testWidgets('short buffering recovers on the current source', (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'playing');
    playback.playbackEvent(playback.attempt, 'buffering');
    await tester.pump(const Duration(seconds: 10));
    playback.playbackEvent(playback.attempt, 'playing');
    await tester.pump(const Duration(minutes: 2));
    expect(playback.serverIndex, 0);
    expect(playback.phase, StreamingPlaybackPhase.playing);
    expect(playback.loading, isFalse);
  });

  testWidgets('repeated stalls cannot postpone recovery indefinitely',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'buffering');
    await tester.pump(const Duration(seconds: 20));
    playback.playbackEvent(playback.attempt, 'buffering');
    await tester.pump(const Duration(seconds: 10));
    expect(playback.serverIndex, 1);
  });

  testWidgets('a pause or finished video does not trigger a source switch',
      (tester) async {
    final playback = await create(tester);
    for (final event in ['paused', 'ended']) {
      playback.playbackEvent(playback.attempt, 'buffering');
      playback.playbackEvent(playback.attempt, event);
      await tester.pump(const Duration(minutes: 2));
      expect(playback.serverIndex, 0);
      expect(playback.loading, isFalse);
    }
  });

  testWidgets('providers can recover a media error before switching sources',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'error');
    await tester.pump(const Duration(seconds: 7));
    playback.playbackEvent(playback.attempt, 'playing');
    await tester.pump(const Duration(minutes: 2));
    expect(playback.serverIndex, 0);
    expect(playback.phase, StreamingPlaybackPhase.playing);
  });

  testWidgets('a persistent media error triggers fallback once',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'error');
    await tester.pump(const Duration(seconds: 4));
    playback.playbackEvent(playback.attempt, 'error');
    await tester.pump(const Duration(seconds: 4));
    expect(playback.serverIndex, 1);
    expect(playback.attempt, 1);
    expect(playback.error, isNull);
  });

  testWidgets('callbacks from an old source cannot change the new source',
      (tester) async {
    final playback = await create(tester);
    final oldAttempt = playback.attempt;
    playback.selectServer(3);
    playback.failed(oldAttempt, 'Old request failed.');
    playback.pageLoaded(oldAttempt);
    playback.playbackEvent(oldAttempt, 'playing');
    expect(playback.serverIndex, 3);
    expect(playback.phase, StreamingPlaybackPhase.loadingPage);
    await tester.pump(const Duration(seconds: 25));
    expect(playback.serverIndex, 4);
  });

  testWidgets('retry resets the fallback cycle after all sources fail',
      (tester) async {
    final playback = await create(tester, count: 2);
    playback.failed(playback.attempt, 'Failed.');
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.error, isNotNull);
    playback.selectServer(playback.serverIndex, reload: true);
    expect(playback.error, isNull);
    expect(playback.phase, StreamingPlaybackPhase.loadingPage);
    playback.failed(playback.attempt, 'Failed.');
    expect(playback.serverIndex, 0);
    expect(playback.error, isNull);
  });

  testWidgets('selecting a source cancels the previous recovery timer',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'error');
    playback.selectServer(2);
    playback.pageLoaded(playback.attempt);
    await tester.pump(const Duration(minutes: 2));
    expect(playback.serverIndex, 2);
    expect(playback.phase, StreamingPlaybackPhase.ready);
  });

  testWidgets('a player pausing after a decoder failure still falls back',
      (tester) async {
    final playback = await create(tester);
    playback.consoleError(playback.attempt,
        "[SourceBufferSink] SourceBuffer append failed: This SourceBuffer has been removed from the parent media source.");
    playback.playbackEvent(playback.attempt, 'paused');
    await tester.pump(const Duration(seconds: 8));
    expect(playback.serverIndex, 1);
  });

  testWidgets('advertising console errors do not interrupt healthy playback',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'playing');
    playback.consoleError(
        playback.attempt, 'Failed to load resource: 403 (Forbidden)');
    playback.consoleError(
        playback.attempt, 'Permissions policy violation: accelerometer');
    playback.consoleError(
        playback.attempt, 'NotAllowedError: play() requires a user gesture');
    await tester.pump(const Duration(minutes: 2));
    expect(playback.serverIndex, 0);
    expect(playback.phase, StreamingPlaybackPhase.playing);
  });

  testWidgets('disposing cancels recovery and ignores late player events',
      (tester) async {
    final playback = await create(tester);
    final attempt = playback.attempt;
    await tester.pumpWidget(const SizedBox.shrink());
    playback.failed(attempt, 'Late failure.');
    playback.playbackEvent(attempt, 'playing');
    await tester.pump(const Duration(minutes: 2));
    expect(playback.attempt, attempt);
    expect(playback.isCurrent(attempt), isFalse);
  });

  testWidgets('frequent progress events do not rebuild a playing video',
      (tester) async {
    final playback = await create(tester);
    var changes = 0;
    playback.addListener(() => changes++);
    for (var index = 0; index < 100; index++) {
      playback.playbackEvent(playback.attempt, 'playing');
    }
    expect(changes, 1);
    expect(playback.phase, StreamingPlaybackPhase.playing);
  });

  testWidgets('a provider that stops sending expected progress falls back',
      (tester) async {
    final playback = await create(tester);
    playback.playbackEvent(playback.attempt, 'playing', expectProgress: true);
    await tester.pump(const Duration(seconds: 35));
    expect(playback.serverIndex, 1);
    expect(playback.recovering, isTrue);
  });

  testWidgets(
      'provider progress refreshes recovery without rebuilding the video',
      (tester) async {
    final playback = await create(tester);
    var changes = 0;
    playback.addListener(() => changes++);
    for (var index = 0; index < 8; index++) {
      playback.playbackEvent(playback.attempt, 'playing', expectProgress: true);
      await tester.pump(const Duration(seconds: 5));
    }
    expect(playback.serverIndex, 0);
    expect(changes, 1);
    playback.playbackEvent(playback.attempt, 'paused', expectProgress: true);
    await tester.pump(const Duration(minutes: 2));
    expect(playback.serverIndex, 0);
    expect(playback.phase, StreamingPlaybackPhase.paused);
  });
}

class _PlaybackOwner extends StatefulWidget {
  final StreamingPlaybackController controller;

  const _PlaybackOwner({required this.controller});

  @override
  State<_PlaybackOwner> createState() => _PlaybackOwnerState();
}

class _PlaybackOwnerState extends State<_PlaybackOwner> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
