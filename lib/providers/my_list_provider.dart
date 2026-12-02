import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/tmdb_movie.dart';
import 'persisted_list_notifier.dart';

final myListProvider =
    StateNotifierProvider<MyListNotifier, List<TmdbMovie>>((ref) {
  return MyListNotifier();
});

class MyListNotifier extends PersistedListNotifier<TmdbMovie> {
  MyListNotifier()
      : super(
          key: 'my_list',
          decode: TmdbMovie.fromJson,
          encode: (movie) => movie.toJson(),
          identity: (movie) => '${movie.id}-${movie.isTvShow}',
        );

  Future<void> toggleMovie(TmdbMovie movie) => updateItems((items) {
        if (items.any(
            (item) => item.id == movie.id && item.isTvShow == movie.isTvShow)) {
          return items
              .where((item) =>
                  item.id != movie.id || item.isTvShow != movie.isTvShow)
              .toList();
        }
        return [...items, movie];
      });

  bool isInList(int id, {bool isTvShow = false}) =>
      state.any((movie) => movie.id == id && movie.isTvShow == isTvShow);
}
