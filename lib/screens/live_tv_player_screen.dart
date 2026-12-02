import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../models/live_tv_channel.dart';
import '../theme/app_theme.dart';
import '../widgets/cinematic_ui.dart';

class LiveTvPlayerScreen extends StatefulWidget {
  final LiveTvChannel channel;

  const LiveTvPlayerScreen({super.key, required this.channel});

  @override
  State<LiveTvPlayerScreen> createState() => _LiveTvPlayerScreenState();
}

class _LiveTvPlayerScreenState extends State<LiveTvPlayerScreen>
    with WidgetsBindingObserver {
  Player? _player;
  VideoController? _video;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  late final List<LiveTvStream> _sources;
  Timer? _timeout;
  Future<void> _opening = Future.value();
  int _sourceIndex = 0;
  int _request = 0;
  bool _connecting = true;
  bool _switching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sources = widget.channel.streams
        .where((stream) => !kIsWeb || stream.browserCompatible)
        .toList();
    try {
      MediaKit.ensureInitialized();
      final player = Player();
      _player = player;
      _video = VideoController(player);
      _subscriptions.add(player.stream.error.listen((_) {
        if (!_switching) _failed();
      }));
      _subscriptions.add(player.stream.position.listen((position) {
        if (!mounted ||
            !_connecting ||
            _switching ||
            position <= Duration.zero) {
          return;
        }
        _timeout?.cancel();
        setState(() => _connecting = false);
      }));
      _subscriptions.add(player.stream.completed.listen((completed) {
        if (completed && !_switching) _failed();
      }));
      _openSource(0);
    } catch (_) {
      _connecting = false;
      _error =
          'The live player couldn’t start. Close this screen and try again.';
    }
  }

  void _failed() {
    if (!mounted) return;
    _timeout?.cancel();
    setState(() {
      _connecting = false;
      _error =
          'This stream couldn’t be played. It may be offline or unavailable in your region. Retry or choose another source.';
    });
    unawaited(_player?.pause().catchError((Object _) {}));
  }

  Future<void> _openSource(int index) async {
    final player = _player;
    if (player == null || _sources.isEmpty) {
      _failed();
      return;
    }
    final request = ++_request;
    _timeout?.cancel();
    setState(() {
      _sourceIndex = index;
      _connecting = true;
      _switching = true;
      _error = null;
    });
    // Serialize stop/open so an older request cannot replace a newer source.
    _opening = _opening.catchError((Object _) {}).then((_) async {
      if (!mounted || request != _request) return;
      try {
        await player.stop();
        if (!mounted || request != _request) return;
        _switching = false;
        _timeout = Timer(const Duration(seconds: 25), () {
          if (mounted && request == _request && _connecting) _failed();
        });
        final source = _sources[index];
        await player.open(Media(source.url, httpHeaders: source.headers));
        if (mounted && request == _request && _error != null) {
          await player.pause();
        }
      } catch (_) {
        if (mounted && request == _request) _failed();
      }
    });
    await _opening;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_player?.pause().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    ++_request;
    WidgetsBinding.instance.removeObserver(this);
    _timeout?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const mobileTheme = MaterialVideoControlsThemeData(
      displaySeekBar: false,
      automaticallyImplySkipNextButton: false,
      automaticallyImplySkipPreviousButton: false,
      bottomButtonBar: [
        Text('LIVE', style: TextStyle(fontWeight: FontWeight.w700)),
        Spacer(),
        MaterialFullscreenButton(),
      ],
    );
    const desktopTheme = MaterialDesktopVideoControlsThemeData(
      displaySeekBar: false,
      automaticallyImplySkipNextButton: false,
      automaticallyImplySkipPreviousButton: false,
      bottomButtonBar: [
        MaterialDesktopPlayOrPauseButton(),
        MaterialDesktopVolumeButton(),
        Text('LIVE', style: TextStyle(fontWeight: FontWeight.w700)),
        Spacer(),
        MaterialDesktopFullscreenButton(),
      ],
    );
    final desktop = MediaQuery.sizeOf(context).width >= 800;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.channel.name,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: const [
          Center(
              child: Text('● LIVE',
                  style: TextStyle(
                      color: AppTheme.rating,
                      fontSize: 12,
                      fontWeight: FontWeight.w700))),
          SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: _error != null
                ? Center(
                    child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        CinematicEmptyState(
                          icon: Icons.signal_wifi_connected_no_internet_4,
                          title: 'Stream unavailable',
                          message: _error!,
                        ),
                        if (_player != null && _sources.isNotEmpty)
                          Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                CinematicButton(
                                    label: 'Retry stream',
                                    icon: Icons.refresh_rounded,
                                    onTap: () => _openSource(_sourceIndex)),
                                if (_sources.length > 1)
                                  CinematicButton(
                                      label: 'Next source',
                                      icon: Icons.skip_next_rounded,
                                      secondary: true,
                                      onTap: () => _openSource(
                                          (_sourceIndex + 1) %
                                              _sources.length)),
                              ]),
                        const SizedBox(height: 24),
                      ]),
                    ),
                  )
                : Stack(fit: StackFit.expand, children: [
                    if (_video != null)
                      MaterialDesktopVideoControlsTheme(
                        normal: desktopTheme,
                        fullscreen: desktopTheme,
                        child: MaterialVideoControlsTheme(
                          normal: mobileTheme,
                          fullscreen: mobileTheme,
                          child: Video(
                            controller: _video!,
                            controls: desktop
                                ? MaterialDesktopVideoControls
                                : MaterialVideoControls,
                          ),
                        ),
                      ),
                    if (_connecting)
                      const IgnorePointer(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      ),
                  ]),
          ),
          if (_sources.isNotEmpty)
            Container(
              width: double.infinity,
              color: AppTheme.surface,
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.3),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 12, runSpacing: 8, children: [
                      for (var index = 0; index < _sources.length; index++)
                        ChoiceChip(
                          label: Text(
                              'Source ${index + 1} · ${_sources[index].description}'),
                          selected: _sourceIndex == index,
                          onSelected: (_) => _openSource(index),
                        ),
                    ]),
                    const SizedBox(height: 8),
                    const Text(
                        'Public stream directory: iptv-org · Availability depends on the broadcaster and your region.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 11)),
                  ],
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
