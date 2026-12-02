import 'dart:convert';

import 'package:artory_movies/services/player_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final uri = Uri.parse('https://vidsrc.sh/embed/movie/550');
  Map<String, Object?> message(
          {String status = 'playing',
          int title = 550,
          String mediaType = 'movie',
          Object? season,
          Object? episode}) =>
      {
        'type': 'PLAYER_EVENT',
        'data': {
          'player_info': {
            'tmdb': '$title',
            'mediaType': mediaType,
            'season': season,
            'episode': episode,
          },
          'player_status': status,
        },
      };

  String? parse(Object? data, {String origin = 'https://vidsrc.sh'}) =>
      playerStateFromMessage(
          origin: origin,
          playerUri: uri,
          message: data,
          titleId: 550,
          isTvShow: false);

  test('provider playback messages accept objects and JSON strings', () {
    expect(parse(message()), 'playing');
    expect(parse(jsonEncode(message(status: 'paused'))), 'paused');
    expect(parse(message(status: 'buffering')), 'buffering');
    expect(parse(message(status: 'error')), 'error');
  });

  test('messages must match the active origin, title, and media type', () {
    expect(
        parse(message(), origin: 'https://vidsrc.sh.attacker.example'), isNull);
    expect(parse(message(), origin: 'http://vidsrc.sh'), isNull);
    expect(parse(message(title: 551)), isNull);
    expect(parse(message(mediaType: 'tv')), isNull);
  });

  test('episode messages must match the active season and episode', () {
    String? parseEpisode(Object? data) => playerStateFromMessage(
        origin: uri.origin,
        playerUri: uri,
        message: data,
        titleId: 1399,
        isTvShow: true,
        season: 2,
        episode: 4);
    expect(
        parseEpisode(
            message(title: 1399, mediaType: 'tv', season: '2', episode: '4')),
        'playing');
    expect(
        parseEpisode(
            message(title: 1399, mediaType: 'tv', season: 2, episode: 3)),
        isNull);
    expect(
        parseEpisode(
            message(title: 1399, mediaType: 'tv', season: 1, episode: 4)),
        isNull);
  });

  test('unrelated and malformed provider messages are ignored', () {
    for (final data in [
      null,
      1,
      [],
      'invalid JSON',
      '{}',
      {'type': 'PLAYER_UI'},
      {'type': 'PLAYER_EVENT', 'data': 'invalid'},
      {
        'type': 'PLAYER_EVENT',
        'data': {'player_info': null}
      },
      message(status: 'unknown')
    ]) {
      expect(parse(data), isNull, reason: '$data');
    }
  });

  group('VidLink messages', () {
    Map<String, Object?> vidLinkMessage(String event,
            {int title = 550,
            String mediaType = 'movie',
            Object? season,
            Object? episode}) =>
        {
          'type': 'PLAYER_EVENT',
          'data': {
            'event': event,
            'mtmdbId': title,
            'mediaType': mediaType,
            'currentTime': 12.5,
            'duration': 100,
            if (season != null) 'season': season,
            if (episode != null) 'episode': episode,
          },
        };

    String? parseVidLink(Object? data,
            {String origin = 'https://vidlink.pro',
            String path = '/movie/550',
            bool tv = false}) =>
        playerStateFromMessage(
            origin: origin,
            playerUri: Uri.parse('https://vidlink.pro$path?player=jw'),
            message: data,
            titleId: tv ? 1399 : 550,
            isTvShow: tv,
            season: 2,
            episode: 4);

    test('maps play, progress, pause, end, and failure events', () {
      for (final entry in {
        'play': 'playing',
        'timeupdate': 'playing',
        'pause': 'paused',
        'ended': 'ended',
        'waiting': 'buffering',
        'error': 'error',
      }.entries) {
        expect(parseVidLink(vidLinkMessage(entry.key)), entry.value);
      }
      expect(parseVidLink(jsonEncode(vidLinkMessage('pause'))), 'paused');
      expect(parseVidLink(vidLinkMessage('seeked')), isNull);
    });

    test('rejects another origin, title, media type, or player path', () {
      expect(
          parseVidLink(vidLinkMessage('play'),
              origin: 'https://vidlink.pro.attacker.example'),
          isNull);
      expect(parseVidLink(vidLinkMessage('play', title: 551)), isNull);
      expect(parseVidLink(vidLinkMessage('play', mediaType: 'tv')), isNull);
      expect(parseVidLink(vidLinkMessage('play'), path: '/movie/551'), isNull);
      expect(parseVidLink(vidLinkMessage('play'), path: '/unrelated'), isNull);
      expect(parse(vidLinkMessage('play')), isNull);
    });

    test('validates episode fields and the active TV embed URL', () {
      final episode = vidLinkMessage('play',
          title: 1399, mediaType: 'tv', season: '2', episode: '4');
      expect(parseVidLink(episode, tv: true, path: '/tv/1399/2/4'), 'playing');
      expect(parseVidLink(episode, tv: true, path: '/tv/1399/2/3'), isNull);
      expect(
          parseVidLink(
              vidLinkMessage('play',
                  title: 1399, mediaType: 'tv', season: 2, episode: 3),
              tv: true,
              path: '/tv/1399/2/4'),
          isNull);
    });

    test('JW messages without episode fields use the active TV embed URL', () {
      final episode =
          vidLinkMessage('timeupdate', title: 1399, mediaType: 'tv');
      expect(parseVidLink(episode, tv: true, path: '/tv/1399/2/4'), 'playing');
      expect(parseVidLink(episode, tv: true, path: '/tv/1399/2/3'), isNull);
      expect(parseVidLink(episode, tv: true, path: '/movie/1399'), isNull);
    });
  });

  test('only player visibility messages from the active origin reveal controls',
      () {
    const activity = {'type': 'PLAYER_UI', 'visible': true};
    expect(
        playerActivityFromMessage(
            origin: uri.origin, playerUri: uri, message: activity),
        isTrue);
    expect(
        playerActivityFromMessage(
            origin: 'https://attacker.example',
            playerUri: uri,
            message: activity),
        isFalse);
    expect(
        playerActivityFromMessage(
            origin: uri.origin,
            playerUri: uri,
            message: {'type': 'PLAYER_UI', 'visible': false}),
        isFalse);
    expect(
        playerActivityFromMessage(
            origin: uri.origin, playerUri: uri, message: 'invalid'),
        isFalse);
  });
}
