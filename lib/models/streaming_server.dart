class StreamingServer {
  final String name;
  final String description;
  final String host;
  final bool automaticFallback;

  const StreamingServer(this.name, this.description, this.host,
      {this.automaticFallback = true});

  static const defaultIndex = 1;

  static const all = [
    StreamingServer(
        'VidLink', 'Alternative movie & series player', 'vidlink.pro'),
    StreamingServer('VidSrc', 'Recommended movie & series player', 'vidsrc.sh'),
    // Its nested player returned HTTP 403 for movies and TV on Dec 2, 2026.
    StreamingServer(
        '2Embed', 'Manual source · upstream currently blocked', '2embed.cc',
        automaticFallback: false),
    StreamingServer(
        'Screenfetch', 'Additional movie & series source', 'screenfetch4.cyou'),
    StreamingServer('ScreenScape Hindi', 'Hindi audio when available',
        'web.screenscape.fun'),
  ];

  Uri embedUri(
      {required int titleId,
      required bool isTvShow,
      int season = 1,
      int episode = 1}) {
    switch (host) {
      case 'vidlink.pro':
        return Uri.https(host,
            isTvShow ? '/tv/$titleId/$season/$episode' : '/movie/$titleId', {
          'primaryColor': 'bacbff',
          'autoplay': 'true',
          // The default player can stall with SourceBuffer errors in Chrome.
          'player': 'jw',
        });
      case 'vidsrc.sh':
        return Uri.https(
            host,
            isTvShow
                ? '/embed/tv/$titleId/$season/$episode'
                : '/embed/movie/$titleId');
      case '2embed.cc':
        // This provider uses ampersands in the TV path, rather than a query.
        return Uri.parse(isTvShow
            ? 'https://www.2embed.cc/embedtv/$titleId&s=$season&e=$episode'
            : 'https://www.2embed.cc/embed/$titleId');
      case 'web.screenscape.fun':
        // https://screenscape.me/embed documents TMDB IDs and lan=hindi.
        return Uri.https(host, '/embed', {
          'tmdb': '$titleId',
          'type': isTvShow ? 'tv' : 'movie',
          if (isTvShow) 's': '$season',
          if (isTvShow) 'e': '$episode',
          'lan': 'hindi',
        });
      default:
        return Uri.https(host, '/embed/${isTvShow ? 'tv' : 'movie'}', {
          'tmdb': '$titleId',
          if (isTvShow) 'season': '$season',
          if (isTvShow) 'episode': '$episode',
        });
    }
  }

  static const _navigationHosts = [
    'vidlink.pro',
    'vidsrc.sh',
    'vidsrc.xyz',
    'vidsrc.me',
    '2embed.cc',
    'screenfetch4.cyou',
    'web.screenscape.fun',
  ];

  // Some providers place the actual player inside a frame on another host.
  static const _playbackHosts = [
    ..._navigationHosts,
    'stellarconductornexus.com',
    'vidsrc.buzz',
  ];

  static final _playbackPath = RegExp(
      r'^/(?:embed(?:/\d+|/(?:player/)?(?:movie|tv)(?:/\d+(?:/\d+/\d+)?)?)?|embedtv/\d+&s=\d+&e=\d+|(?:movie|tv)/\d+(?:/\d+/\d+)?)/?$');

  static bool isPlaybackDocument(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    final host = uri.host.toLowerCase();
    return _playbackHosts
            .any((allowed) => host == allowed || host.endsWith('.$allowed')) &&
        _playbackPath.hasMatch(uri.path);
  }

  static bool allowsNavigation(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    final host = uri.host.toLowerCase();
    return _navigationHosts
        .any((allowed) => host == allowed || host.endsWith('.$allowed'));
  }
}
