import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/tmdb_movie.dart';
import 'persisted_list_notifier.dart';

class WatchHistoryItem {
  final TmdbMovie movie;
  final DateTime watchedAt;
  final int? seasonNumber;
  final int? episodeNumber;

  WatchHistoryItem(
      {required this.movie,
      required this.watchedAt,
      this.seasonNumber,
      this.episodeNumber});

  Map<String, dynamic> toJson() => {
        ...movie.toJson(),
        'watched_at': watchedAt.toIso8601String(),
        'season_number': seasonNumber,
        'episode_number': episodeNumber,
      };

  static WatchHistoryItem fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      movie: TmdbMovie.fromJson(json),
      watchedAt: DateTime.tryParse(json['watched_at'] ?? '') ?? DateTime.now(),
      seasonNumber: json['season_number'] as int?,
      episodeNumber: json['episode_number'] as int?,
    );
  }
}

final watchHistoryProvider =
    StateNotifierProvider<WatchHistoryNotifier, List<WatchHistoryItem>>((ref) {
  return WatchHistoryNotifier();
});

class WatchHistoryNotifier extends PersistedListNotifier<WatchHistoryItem> {
  WatchHistoryNotifier()
      : super(
          key: 'watch_history',
          decode: WatchHistoryItem.fromJson,
          encode: (item) => item.toJson(),
          identity: (item) => '${item.movie.id}-${item.movie.isTvShow}',
          maxItems: 20,
        );

  /// Adds or bumps a movie to the top of the history list.
  Future<void> addToHistory(TmdbMovie movie,
      {int? seasonNumber, int? episodeNumber}) {
    final entry = WatchHistoryItem(
        movie: movie,
        watchedAt: DateTime.now(),
        seasonNumber: seasonNumber,
        episodeNumber: episodeNumber);
    return updateItems((items) => [
          entry,
          ...items.where((item) =>
              item.movie.id != movie.id ||
              item.movie.isTvShow != movie.isTvShow),
        ]);
  }

  Future<void> removeFromHistory(int movieId, {bool? isTvShow}) =>
      updateItems((items) => items
          .where((item) =>
              item.movie.id != movieId ||
              (isTvShow != null && item.movie.isTvShow != isTvShow))
          .toList());

  bool isWatched(int movieId, {bool isTvShow = false}) => state.any(
      (item) => item.movie.id == movieId && item.movie.isTvShow == isTvShow);
}
