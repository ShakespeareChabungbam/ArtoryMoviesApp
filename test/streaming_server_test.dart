import 'package:artory_movies/models/streaming_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every configured server builds allowed movie and episode URLs', () {
    expect(StreamingServer.all, hasLength(5));
    for (final server in StreamingServer.all) {
      final movie = server.embedUri(titleId: 550, isTvShow: false);
      final episode =
          server.embedUri(titleId: 1399, isTvShow: true, season: 3, episode: 7);
      expect(movie.toString(), contains('550'), reason: server.name);
      expect(episode.toString(), contains('1399'), reason: server.name);
      expect(StreamingServer.allowsNavigation(movie), isTrue,
          reason: server.name);
      expect(StreamingServer.allowsNavigation(episode), isTrue,
          reason: server.name);
    }
  });

  test('VidSrc uses the reachable documented movie and TV paths', () {
    final source = StreamingServer.all[1];
    expect(source.embedUri(titleId: 550, isTvShow: false).toString(),
        'https://vidsrc.sh/embed/movie/550');
    expect(
        source
            .embedUri(titleId: 1399, isTvShow: true, season: 2, episode: 4)
            .toString(),
        'https://vidsrc.sh/embed/tv/1399/2/4');
  });

  test('VidLink uses its JW player for movies and episodes', () {
    final source = StreamingServer.all.first;
    for (final tv in [false, true]) {
      final uri = source.embedUri(
          titleId: tv ? 1399 : 550, isTvShow: tv, season: 2, episode: 4);
      expect(uri.queryParameters['player'], 'jw');
      expect(uri.queryParameters['autoplay'], 'true');
      expect(uri.path, tv ? '/tv/1399/2/4' : '/movie/550');
    }
  });

  test('the blocked 2Embed source is excluded only from automatic fallback',
      () {
    final source = StreamingServer.all.singleWhere((s) => s.name == '2Embed');
    expect(source.automaticFallback, isFalse);
    expect(source.description, contains('blocked'));
    expect(
        StreamingServer.allowsNavigation(
            source.embedUri(titleId: 550, isTvShow: false)),
        isTrue);
    expect(
        StreamingServer.all
            .where((server) => server.automaticFallback)
            .map((server) => server.name),
        ['VidLink', 'VidSrc', 'Screenfetch', 'ScreenScape Hindi']);
  });

  test('the Hindi server receives the TMDB title, season, and audio preference',
      () {
    expect(StreamingServer.all.take(4).map((server) => server.name),
        ['VidLink', 'VidSrc', '2Embed', 'Screenfetch']);
    final source = StreamingServer.all.last;
    final movie = source.embedUri(titleId: 157336, isTvShow: false);
    final episode =
        source.embedUri(titleId: 1396, isTvShow: true, season: 3, episode: 7);
    expect(source.name, 'ScreenScape Hindi');
    expect(movie.queryParameters,
        {'tmdb': '157336', 'type': 'movie', 'lan': 'hindi'});
    expect(episode.queryParameters,
        {'tmdb': '1396', 'type': 'tv', 's': '3', 'e': '7', 'lan': 'hindi'});
    expect(StreamingServer.allowsNavigation(movie), isTrue);
    expect(
        StreamingServer.allowsNavigation(
            Uri.parse('https://web.screenscape.fun.attacker.example/')),
        isFalse);
  });

  test('season and episode reach each provider in its expected format', () {
    for (final server in StreamingServer.all) {
      final url =
          server.embedUri(titleId: 1399, isTvShow: true, season: 3, episode: 7);
      if (server.host == 'vidlink.pro' || server.host == 'vidsrc.sh') {
        expect(url.path, endsWith('/1399/3/7'));
      } else if (server.host == '2embed.cc') {
        expect(url.path, '/embedtv/1399&s=3&e=7');
      } else if (server.host == 'web.screenscape.fun') {
        expect(url.queryParameters['s'], '3');
        expect(url.queryParameters['e'], '7');
      } else {
        expect(url.queryParameters['season'], '3');
        expect(url.queryParameters['episode'], '7');
      }
    }
  });

  test('navigation permits provider subdomains and rejects lookalike hosts',
      () {
    expect(
        StreamingServer.allowsNavigation(
            Uri.parse('https://www.2embed.cc/embed/550')),
        isTrue);
    expect(
        StreamingServer.allowsNavigation(
            Uri.parse('https://vidsrc.sh/embed/movie/550')),
        isTrue);
    expect(
        StreamingServer.allowsNavigation(
            Uri.parse('https://vidlink.pro.attacker.example/')),
        isFalse);
    expect(
        StreamingServer.allowsNavigation(Uri.parse('https://fakevidsrc.sh/')),
        isFalse);
    expect(
        StreamingServer.allowsNavigation(
            Uri.parse('https://unrelated.example/')),
        isFalse);
    expect(StreamingServer.allowsNavigation(Uri.parse('javascript:alert(1)')),
        isFalse);
  });

  test(
      'nested playback documents are recognized without treating ads as players',
      () {
    for (final url in [
      'https://vidsrc.buzz/embed/movie/550',
      'https://stellarconductornexus.com/embed/player/tv/1399/1/1',
      'https://www.2embed.cc/embed/550',
      'https://www.2embed.cc/embedtv/1399&s=1&e=1',
      'https://screenfetch4.cyou/embed/movie?tmdb=550',
    ]) {
      expect(StreamingServer.isPlaybackDocument(Uri.parse(url)), isTrue,
          reason: url);
    }
    for (final url in [
      'https://vidsrc.buzz/advert.js',
      'https://stellarconductornexus.com/embed/player/tv/1399/1/script.js',
      'https://vidsrc.buzz.attacker.example/embed/movie/550',
      'https://advert.example/embed/movie/550',
    ]) {
      expect(StreamingServer.isPlaybackDocument(Uri.parse(url)), isFalse,
          reason: url);
    }
    expect(StreamingServer.allowsNavigation(Uri.parse('https://vidsrc.buzz/')),
        isFalse);
  });
}
