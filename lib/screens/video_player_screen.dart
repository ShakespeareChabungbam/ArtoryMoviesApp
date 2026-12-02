import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/streaming_server.dart';
import '../models/tmdb_movie.dart';
import '../providers/watch_history_provider.dart';
import '../services/embedded_player_scripts.dart';
import '../services/player_message.dart';
import '../services/player_message_listener.dart';
import '../services/streaming_playback_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/player_chrome.dart';
import '../widgets/server_picker.dart';

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final int movieId;
  final String movieTitle;
  final bool isTvShow;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? posterPath;
  final String? backdropPath;
  final double voteAverage;
  final String overview;

  const VideoPlayerScreen({
    super.key,
    required this.movieId,
    required this.movieTitle,
    this.isTvShow = false,
    this.seasonNumber,
    this.episodeNumber,
    this.posterPath,
    this.backdropPath,
    this.voteAverage = 0,
    this.overview = '',
  });

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  final PlayerChromeController _chrome = PlayerChromeController();
  final ValueNotifier<double> _progress = ValueNotifier(0);
  late final StreamingPlaybackController _playback;
  VoidCallback? _removePlayerMessages;
  bool _fullscreen = false;
  bool _choosingServer = false;

  StreamingServer get _server => StreamingServer.all[_playback.serverIndex];

  Uri get _embedUri => _server.embedUri(
        titleId: widget.movieId,
        isTvShow: widget.isTvShow,
        season: widget.seasonNumber ?? 1,
        episode: widget.episodeNumber ?? 1,
      );

  static final _activityScripts = UnmodifiableListView<UserScript>([
    UserScript(
      source: playerActivityScript,
      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
      forMainFrameOnly: false,
    ),
    UserScript(
      source: playerPlaybackScript,
      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
      forMainFrameOnly: false,
    ),
  ]);

  URLRequest get _request => URLRequest(url: WebUri(_embedUri.toString()));

  @override
  void initState() {
    super.initState();
    _playback = StreamingPlaybackController(
        serverCount: StreamingServer.all.length,
        initialServerIndex: StreamingServer.defaultIndex,
        excludedFromFallback: {
          for (var index = 0; index < StreamingServer.all.length; index++)
            if (!StreamingServer.all[index].automaticFallback) index,
        })
      ..addListener(_playbackChanged);
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeRight, DeviceOrientation.landscapeLeft]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(watchHistoryProvider.notifier).addToHistory(
            TmdbMovie(
              id: widget.movieId,
              title: widget.movieTitle,
              posterPath: widget.posterPath,
              backdropPath: widget.backdropPath,
              voteAverage: widget.voteAverage,
              overview: widget.overview,
              isTvShow: widget.isTvShow,
            ),
            seasonNumber: widget.isTvShow ? widget.seasonNumber ?? 1 : null,
            episodeNumber: widget.isTvShow ? widget.episodeNumber ?? 1 : null,
          );
    });
  }

  void _playbackChanged() {
    if (!mounted) return;
    if (_playback.phase == StreamingPlaybackPhase.loadingPage) {
      _removePlayerMessages?.call();
      _removePlayerMessages = null;
      _progress.value = 0;
      _fullscreen = false;
    } else if (!_playback.loading) {
      _progress.value = 1;
    }
    setState(() {});
    _chrome.reveal();
  }

  void _switchServer(int index, {bool reload = false}) {
    HapticFeedback.selectionClick();
    _playback.selectServer(index, reload: reload);
  }

  Future<void> _openInBrowser() async {
    try {
      if (await launchUrl(_embedUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Keep retry and server selection available if no browser can be opened.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t open the browser. Try again.')));
  }

  Future<void> _showServers() async {
    setState(() => _choosingServer = true);
    try {
      final index = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.7),
        constraints: const BoxConstraints(maxWidth: 560),
        sheetAnimationStyle: MediaQuery.of(context).disableAnimations
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: Duration(milliseconds: 340),
                reverseDuration: Duration(milliseconds: 260)),
        builder: (sheetContext) => PointerInterceptor(
          child: ServerPicker(
            selectedIndex: _playback.serverIndex,
            onSelected: (value) => Navigator.of(sheetContext).pop(value),
          ),
        ),
      );
      if (!mounted || index == null) return;
      _switchServer(index, reload: index == _playback.serverIndex);
    } finally {
      if (mounted) {
        setState(() => _choosingServer = false);
        _chrome.reveal();
      }
    }
  }

  @override
  void dispose() {
    _removePlayerMessages?.call();
    _playback.dispose();
    _chrome.dispose();
    _progress.dispose();
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Replacing the WebView isolates callbacks and stops audio from old sources.
    final attempt = _playback.attempt;
    return Scaffold(
      backgroundColor: Colors.black,
      body: PlayerChrome(
        controller: _chrome,
        title: widget.movieTitle,
        subtitle: widget.isTvShow
            ? 'Season ${widget.seasonNumber ?? 1} · Episode ${widget.episodeNumber ?? 1}'
            : 'ARTORY PLAYER',
        serverName: _server.name,
        onBack: () => Navigator.maybePop(context),
        onServers: _showServers,
        fullscreen: _fullscreen,
        pinned: _choosingServer ||
            _playback.error != null ||
            _playback.recovering ||
            (kIsWeb && _playback.phase != StreamingPlaybackPhase.playing),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_playback.error == null)
              InAppWebView(
                key: ValueKey('streaming-attempt-$attempt'),
                initialUrlRequest: _request,
                initialUserScripts: kIsWeb ? null : _activityScripts,
                initialSettings: InAppWebViewSettings(
                  mediaPlaybackRequiresUserGesture: false,
                  allowsInlineMediaPlayback: true,
                  allowsPictureInPictureMediaPlayback: true,
                  iframeAllowFullscreen: true,
                  iframeAllow:
                      'autoplay; fullscreen; picture-in-picture; encrypted-media',
                  javaScriptEnabled: true,
                  domStorageEnabled: true,
                  thirdPartyCookiesEnabled: true,
                  transparentBackground: false,
                  useShouldOverrideUrlLoading: true,
                  supportMultipleWindows: true,
                  javaScriptCanOpenWindowsAutomatically: false,
                  disableContextMenu: true,
                ),
                onWebViewCreated: (controller) async {
                  if (kIsWeb) {
                    final playerUri = _embedUri;
                    final frameId = await controller.getIFrameId();
                    if (frameId == null || !_playback.isCurrent(attempt)) {
                      return;
                    }
                    _removePlayerMessages?.call();
                    _removePlayerMessages =
                        listenForPlayerMessages(frameId, (origin, message) {
                      if (playerActivityFromMessage(
                          origin: origin,
                          playerUri: playerUri,
                          message: message)) {
                        _chrome.reveal();
                      }
                      final state = playerStateFromMessage(
                        origin: origin,
                        playerUri: playerUri,
                        message: message,
                        titleId: widget.movieId,
                        isTvShow: widget.isTvShow,
                        season: widget.seasonNumber ?? 1,
                        episode: widget.episodeNumber ?? 1,
                      );
                      if (state != null) {
                        _playback.playbackEvent(attempt, state,
                            expectProgress: playerUri.host == 'vidlink.pro');
                      }
                    });
                    return;
                  }
                  controller.addJavaScriptHandler(
                    handlerName: 'artoryPlayerActivity',
                    callback: (_) {
                      if (mounted && _playback.isCurrent(attempt)) {
                        _chrome.reveal();
                      }
                      return null;
                    },
                  );
                  controller.addJavaScriptHandler(
                    handlerName: 'artoryPlayerPlayback',
                    callback: (arguments) {
                      if (arguments.isNotEmpty && arguments.first is Map) {
                        final event = arguments.first as Map;
                        final state = event['state'];
                        final url = event['url'];
                        if (state is String &&
                            url is String &&
                            StreamingServer.isPlaybackDocument(
                                Uri.parse(url))) {
                          // The injected observer reports video progress once
                          // per second, even when the provider has no messages.
                          _playback.playbackEvent(attempt, state,
                              expectProgress: true);
                        }
                      }
                      return null;
                    },
                  );
                },
                onCreateWindow: (controller, action) async => false,
                shouldOverrideUrlLoading: (controller, action) async {
                  final uri = action.request.url;
                  if (uri == null || !action.isForMainFrame) {
                    return NavigationActionPolicy.ALLOW;
                  }
                  return StreamingServer.allowsNavigation(
                          Uri.parse(uri.toString()))
                      ? NavigationActionPolicy.ALLOW
                      : NavigationActionPolicy.CANCEL;
                },
                onProgressChanged: (controller, value) {
                  if (mounted &&
                      _playback.isCurrent(attempt) &&
                      _playback.phase == StreamingPlaybackPhase.loadingPage) {
                    _progress.value = value / 100;
                  }
                },
                onLoadStop: (controller, url) => _playback.pageLoaded(attempt),
                onConsoleMessage: (controller, message) {
                  if (message.messageLevel == ConsoleMessageLevel.ERROR) {
                    _playback.consoleError(attempt, message.message);
                  }
                },
                onReceivedError: (controller, request, error) {
                  if (error.type == WebResourceErrorType.CANCELLED) return;
                  if (request.isForMainFrame == true) {
                    _playback.failed(
                        attempt, 'The server couldn’t be reached.');
                  } else if (StreamingServer.isPlaybackDocument(
                      Uri.parse(request.url.toString()))) {
                    _playback.playbackEvent(attempt, 'error');
                  }
                },
                onReceivedHttpError: (controller, request, response) {
                  if ((response.statusCode ?? 0) < 400) return;
                  if (request.isForMainFrame == true) {
                    _playback.failed(attempt,
                        'The server returned an error (${response.statusCode}).');
                  } else if (StreamingServer.isPlaybackDocument(
                      Uri.parse(request.url.toString()))) {
                    _playback.playbackEvent(attempt, 'error');
                  }
                },
                onEnterFullscreen: (controller) {
                  if (mounted && _playback.isCurrent(attempt)) {
                    setState(() => _fullscreen = true);
                  }
                },
                onExitFullscreen: (controller) {
                  if (mounted && _playback.isCurrent(attempt)) {
                    setState(() => _fullscreen = false);
                  }
                },
              ),
            if (_playback.loading)
              IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _progress,
                    builder: (context, value, child) => LinearProgressIndicator(
                      value: value > 0 && value < 1 ? value : null,
                      minHeight: 2,
                      color: AppTheme.accent,
                      backgroundColor: Colors.white10,
                    ),
                  ),
                ),
              ),
            if (_playback.recovering)
              IgnorePointer(
                child: SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      margin: const EdgeInsets.all(20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('Connecting to ${_server.name}…',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13)),
                    ),
                  ),
                ),
              ),
            if (_playback.error != null)
              ColoredBox(
                color: AppTheme.background,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Column(
                      children: [
                        CinematicEmptyState(
                          icon: Icons.play_disabled_rounded,
                          title: 'Unable to connect right now',
                          message: _playback.error!,
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            CinematicButton(
                                label: 'Choose server',
                                icon: Icons.dns_outlined,
                                onTap: _showServers,
                                compact: true),
                            CinematicButton(
                                label: 'Retry servers',
                                icon: Icons.refresh_rounded,
                                secondary: true,
                                onTap: () => _switchServer(
                                    _playback.serverIndex,
                                    reload: true),
                                compact: true),
                            CinematicButton(
                                label: 'Open in browser',
                                icon: Icons.open_in_new_rounded,
                                secondary: true,
                                onTap: _openInBrowser,
                                compact: true),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
