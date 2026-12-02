import 'dart:convert';

import 'package:artory_movies/models/tmdb_movie.dart';
import 'package:artory_movies/providers/my_list_provider.dart';
import 'package:artory_movies/providers/watch_history_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

TmdbMovie movie(int id, {bool tv = false}) => TmdbMovie(
      id: id,
      title: 'Title $id',
      voteAverage: 8,
      overview: 'A saved title.',
      isTvShow: tv,
    );

Map<String, dynamic> record(int id, {bool tv = false}) => {
      'id': id,
      'title': 'Title $id',
      'media_type': tv ? 'tv' : 'movie',
      'watched_at': '2026-12-01T12:00:00.000',
    };

Future<void> flushStorage() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('saving before hydration preserves the existing library', () async {
    SharedPreferences.setMockInitialValues({
      'my_list': jsonEncode([record(1)]),
    });
    final notifier = MyListNotifier();
    addTearDown(notifier.dispose);
    notifier.toggleMovie(movie(2));
    await flushStorage();

    expect(notifier.state.map((item) => item.id), [1, 2]);
    final prefs = await SharedPreferences.getInstance();
    expect((jsonDecode(prefs.getString('my_list')!) as List).length, 2);
  });

  test('removing a saved title before hydration does not add it again',
      () async {
    SharedPreferences.setMockInitialValues({
      'my_list': jsonEncode([record(1)]),
    });
    final notifier = MyListNotifier();
    addTearDown(notifier.dispose);
    notifier.toggleMovie(movie(1));
    await flushStorage();
    expect(notifier.state, isEmpty);
  });

  test('one damaged saved record does not erase valid records', () async {
    SharedPreferences.setMockInitialValues({
      'my_list': jsonEncode([record(1), 'damaged', record(2, tv: true)]),
    });
    final notifier = MyListNotifier();
    addTearDown(notifier.dispose);
    await flushStorage();
    expect(notifier.state.map((item) => item.id), [1, 2]);
  });

  test('rapid toggles persist the final movie and series selection', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = MyListNotifier();
    addTearDown(notifier.dispose);
    await flushStorage();
    notifier.toggleMovie(movie(1));
    notifier.toggleMovie(movie(1, tv: true));
    notifier.toggleMovie(movie(1));
    notifier.toggleMovie(movie(2));
    await flushStorage();
    final prefs = await SharedPreferences.getInstance();
    final saved = (jsonDecode(prefs.getString('my_list')!) as List)
        .map((item) => TmdbMovie.fromJson(item));
    expect(saved.map((item) => '${item.id}-${item.isTvShow}'),
        ['1-true', '2-false']);
  });

  test('history merges a newly watched episode with stored history', () async {
    SharedPreferences.setMockInitialValues({
      'watch_history': jsonEncode([record(1)]),
    });
    final notifier = WatchHistoryNotifier();
    addTearDown(notifier.dispose);
    await notifier.addToHistory(movie(2, tv: true),
        seasonNumber: 3, episodeNumber: 4);
    await flushStorage();
    expect(notifier.state.map((item) => item.movie.id), [2, 1]);
    expect(notifier.state.first.seasonNumber, 3);
    expect(notifier.state.first.episodeNumber, 4);
  });

  test('history skips damaged records and enforces its stored size limit',
      () async {
    SharedPreferences.setMockInitialValues({
      'watch_history': jsonEncode([
        'damaged',
        ...List.generate(25, (index) => record(index + 1)),
      ]),
    });
    final notifier = WatchHistoryNotifier();
    addTearDown(notifier.dispose);
    await flushStorage();
    expect(notifier.state, hasLength(20));
    expect(notifier.state.first.movie.id, 1);
  });

  test('disposing providers during hydration does not publish to closed state',
      () async {
    SharedPreferences.setMockInitialValues({
      'my_list': jsonEncode([record(1)]),
      'watch_history': jsonEncode([record(1)]),
    });
    MyListNotifier().dispose();
    WatchHistoryNotifier().dispose();
    await flushStorage();
  });
}
