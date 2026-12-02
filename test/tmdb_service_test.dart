import 'dart:convert';

import 'package:artory_movies/models/tmdb_movie.dart';
import 'package:artory_movies/services/tmdb_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('search ignores malformed records and people but retains valid titles',
      () async {
    final titles = await http.runWithClient(
      () => TmdbService.search('  Story  '),
      () => MockClient((request) async {
        expect(request.url.queryParameters['query'], 'Story');
        expect(request.headers.containsKey('User-Agent'), isFalse);
        return http.Response(
            jsonEncode({
              'results': [
                null,
                'damaged',
                {'id': 1, 'media_type': 'person', 'name': 'A person'},
                {'title': 'Missing identifier'},
                {'id': 2, 'title': 'A movie'},
                {'id': 3, 'name': 'A series', 'media_type': 'tv'},
              ],
            }),
            200);
      }),
    );
    expect(titles.map((title) => title.id), [2, 3]);
    expect(titles.last.isTvShow, isTrue);
  });

  test('authentication errors fail immediately instead of retrying', () async {
    var requests = 0;
    await http.runWithClient(
      () => expectLater(TmdbService.getTrending(), throwsException),
      () => MockClient((_) async {
        requests++;
        return http.Response('{}', 401);
      }),
    );
    expect(requests, 1);
  });

  test('empty search does not make a network request', () async {
    await http.runWithClient(() async {
      expect(await TmdbService.search('   '), isEmpty);
    }, () => MockClient((_) async => throw StateError('Unexpected request')));
  });

  test('missing artwork uses the fallback instead of a broken image URL', () {
    final title = TmdbMovie.fromJson({
      'id': 550,
      'title': 'A movie',
      'poster_path': '',
      'backdrop_path': '',
    });
    expect(title.posterUrl, isEmpty);
    expect(title.backdropUrl, isEmpty);
    expect(TmdbMovie.fromJson(title.toJson()).id, title.id);
  });
}
