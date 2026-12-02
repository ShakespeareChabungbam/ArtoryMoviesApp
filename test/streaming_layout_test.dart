import 'dart:convert';

import 'package:artory_movies/main.dart';
import 'package:artory_movies/screens/category_details_screen.dart';
import 'package:artory_movies/models/live_tv_channel.dart';
import 'package:artory_movies/providers/live_tv_provider.dart';
import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/carousel.dart';
import 'package:artory_movies/widgets/cinematic_ui.dart';
import 'package:artory_movies/widgets/editorial_feature.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('BarlowCondensed')
      ..addFont(rootBundle.load('assets/fonts/BarlowCondensed-ExtraBold.ttf'));
    await font.load();
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1366, 900)
  ]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets(
          'home filters and navigation work at $size with text scale $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});

        await http.runWithClient(() async {
          await tester.pumpWidget(ProviderScope(
              overrides: [
                liveTvCatalogProvider.overrideWith(_TestLiveTvCatalog.new),
              ],
              child: MaterialApp(
                theme: AppTheme.dark,
                home: MediaQuery(
                  data: MediaQueryData(
                      size: size,
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true),
                  child: const MainNavigation(),
                ),
              )));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final feature = find.byType(EditorialFeature);
          expect(
              tester.widget<EditorialFeature>(feature).movie.isTvShow, isFalse);
          await tester.ensureVisible(find.text('TV Shows'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('TV Shows'));
          await tester.pumpAndSettle();
          expect(
              tester.widget<EditorialFeature>(feature).movie.isTvShow, isTrue);
          expect(find.text('View episodes'), findsOneWidget);

          await tester.ensureVisible(find.text('Movies'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Movies'));
          await tester.pumpAndSettle();
          expect(
              tester.widget<EditorialFeature>(feature).movie.isTvShow, isFalse);
          await tester.scrollUntilVisible(find.text('Top Rated Right Now'), 250,
              scrollable: find
                  .descendant(
                      of: find.byKey(const PageStorageKey('home-scroll')),
                      matching: find.byType(Scrollable))
                  .first);
          await tester.pumpAndSettle();
          final rankedShelf = tester
              .widgetList<Carousel>(find.byType(Carousel))
              .firstWhere((shelf) => shelf.showRank);
          expect(rankedShelf.movies.length, 10);
          expect(rankedShelf.movies.first.voteAverage, 8.9);
          expect(tester.takeException(), isNull);

          Finder navigation(String label) => find
              .byWidgetPredicate((widget) =>
                  widget is CinematicPressable && widget.label == label)
              .last;

          await tester.tap(navigation('Browse'));
          await tester.pumpAndSettle();
          expect(find.text('Explore'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(navigation('Search'));
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(navigation('My List'));
          await tester.pumpAndSettle();
          expect(find.text('Good stories are worth saving'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(navigation('Live TV'));
          await tester.pumpAndSettle();
          expect(find.text('Find a channel. See what’s on.'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(navigation('Home'));
          await tester.pumpAndSettle();
          expect(find.text('Top Rated Right Now'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
            () => MockClient((request) async => http.Response(
                jsonEncode({
                  'results': List.generate(
                      20,
                      (index) => {
                            'id': index + 1,
                            'title': 'A movie or series $index',
                            'media_type':
                                request.url.path.contains('/tv/') || index.isOdd
                                    ? 'tv'
                                    : 'movie',
                            'vote_average': 8.9 - index * 0.1,
                            'overview': 'A story that takes you somewhere new.',
                          }),
                }),
                200)));
      });
    }
  }

  testWidgets('home recovery stays reachable in landscape with large text',
      (tester) async {
    const size = Size(844, 390);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    var emptyLibrary = true;

    await http.runWithClient(() async {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        theme: AppTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(1.5),
              disableAnimations: true),
          child: MainNavigation(),
        ),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('A brief intermission.'), findsOneWidget);

      emptyLibrary = false;
      await tester.ensureVisible(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(EditorialFeature), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
        () => MockClient((request) async => http.Response(
            jsonEncode({
              'results': emptyLibrary
                  ? []
                  : [
                      {
                        'id': 550,
                        'title': 'A story worth finding',
                        'media_type': 'movie',
                        'vote_average': 8.1,
                        'overview': 'A story that takes you somewhere new.',
                      }
                    ],
            }),
            200)));
  });

  testWidgets('category retry stays reachable in landscape with large text',
      (tester) async {
    const size = Size(844, 390);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var emptyLibrary = true;

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(1.5)),
          child: CategoryDetailsScreen(
              genreId: '28', genreName: 'Action & Adventure', isTv: false),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('More stories are on the way'), findsOneWidget);

      emptyLibrary = false;
      await tester.ensureVisible(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('A story worth finding'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
        () => MockClient((request) async => http.Response(
            jsonEncode({
              'results': emptyLibrary
                  ? []
                  : [
                      {
                        'id': 550,
                        'title': 'A story worth finding',
                        'media_type': 'movie',
                        'vote_average': 8.1,
                        'overview': 'A story that takes you somewhere new.',
                      }
                    ],
            }),
            200)));
  });
}

class _TestLiveTvCatalog extends LiveTvCatalogNotifier {
  @override
  Future<LiveTvCatalog> build() async => LiveTvCatalog(
        channels: const [],
        countries: const {},
        categories: const {},
        updatedAt: DateTime(2026, 12, 1),
      );
}
