import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../navigation.dart';
import '../providers/watch_history_provider.dart';
import '../theme/app_theme.dart';
import 'artwork_image.dart';
import 'cinematic_ui.dart';
import 'movie_card.dart';

class ContinueWatchingCarousel extends ConsumerWidget {
  const ContinueWatchingCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(watchHistoryProvider);
    if (history.isEmpty) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width > 800 ? 300.0 : 250.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
              title: 'Watch Again',
              subtitle: 'Your recently played movies and episodes.'),
          SizedBox(
            height:
                width * 9 / 16 + 65 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.gutter(context), vertical: 5),
              itemCount: history.length,
              separatorBuilder: (_, index) => const SizedBox(width: 15),
              itemBuilder: (context, index) {
                final item = history[index];
                final movie = item.movie;
                return SizedBox(
                  width: width,
                  child: CinematicPressable(
                    label: 'Play ${movie.title}',
                    onTap: () => playTitle(context, movie,
                        seasonNumber: item.seasonNumber,
                        episodeNumber: item.episodeNumber),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (movie.backdropUrl.isNotEmpty)
                                  ArtworkImage(
                                    imageUrl: movie.backdropUrl,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 640,
                                    fadeInDuration:
                                        AppTheme.motion(context, 250),
                                    errorWidget: (_, url, error) =>
                                        const ColoredBox(
                                            color: AppTheme.surface),
                                  )
                                else
                                  const ColoredBox(color: AppTheme.surface),
                                const DecoratedBox(
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                      Color(0x22000000),
                                      Color(0x88000000)
                                    ]))),
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                        shape: BoxShape.circle,
                                        border:
                                            Border.all(color: Colors.white30)),
                                    child: const Icon(Icons.play_arrow_rounded,
                                        size: 25, color: Colors.white),
                                  ),
                                ),
                                Positioned(
                                  right: 5,
                                  top: 5,
                                  child: IconButton(
                                    tooltip: 'Remove from recently watched',
                                    onPressed: () => ref
                                        .read(watchHistoryProvider.notifier)
                                        .removeFromHistory(movie.id,
                                            isTvShow: movie.isTvShow),
                                    style: IconButton.styleFrom(
                                        backgroundColor: Colors.black45,
                                        minimumSize: const Size(32, 32),
                                        padding: const EdgeInsets.all(6)),
                                    icon: const Icon(Icons.close_rounded,
                                        size: 16, color: Colors.white),
                                  ),
                                ),
                                Positioned(
                                  left: 12,
                                  bottom: 11,
                                  child: Text(
                                      movie.isTvShow &&
                                              item.seasonNumber != null
                                          ? 'S${item.seasonNumber} · E${item.episodeNumber ?? 1}'
                                          : (movie.isTvShow
                                              ? 'TV SERIES'
                                              : 'MOVIE'),
                                      style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 1,
                                          color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(movie.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(_timeAgo(item.watchedAt),
                                      style: const TextStyle(
                                          fontSize: 10, color: AppTheme.muted)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Title details',
                              onPressed: () => showMovieDetails(context, movie),
                              icon: const Icon(Icons.more_horiz_rounded,
                                  color: AppTheme.muted, size: 20),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _timeAgo(DateTime date) {
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) return '${difference.inHours} hr ago';
    return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
  }
}
