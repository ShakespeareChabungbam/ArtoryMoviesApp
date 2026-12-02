import 'dart:convert';

import 'package:artory_movies/models/tmdb_movie.dart';
import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/movie_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('series details fit a small phone with text scale $scale',
        (tester) async {
      const size = Size(320, 568);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});

      await http.runWithClient(() async {
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: Scaffold(
                body: MovieDetailsSheet(
                  movie: TmdbMovie(
                    id: 1399,
                    title: 'A series with a long title',
                    voteAverage: 8.4,
                    overview: 'An adventure across many seasons.',
                    isTvShow: true,
                  ),
                  onPlay: () {},
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Episodes'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester
            .ensureVisible(find.text('1. An episode with a long title'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async => http.Response(
                jsonEncode(request.url.path.endsWith('/season/12')
                    ? {
                        'episodes': [
                          {
                            'id': 1,
                            'episode_number': 1,
                            'name': 'An episode with a long title',
                            'overview': 'An episode description.',
                            'runtime': 45,
                          }
                        ]
                      }
                    : {
                        'seasons': [
                          {
                            'id': 1,
                            'season_number': 12,
                            'name': 'Season 12',
                            'episode_count': 1,
                          }
                        ]
                      }),
                200,
              )));
    });
  }
}
