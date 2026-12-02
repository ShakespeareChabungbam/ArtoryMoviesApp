import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/tmdb_movie.dart';
import '../models/tmdb_series.dart';
import '../navigation.dart';
import '../providers/my_list_provider.dart';
import '../services/tmdb_service.dart';
import '../theme/app_theme.dart';
import 'artwork_image.dart';
import 'artwork_palette.dart';
import 'brand_graphics.dart';
import 'cinematic_ui.dart';
import 'editorial_motion.dart';
import 'movie_skeleton.dart';

Future<void> showMovieDetails(BuildContext context, TmdbMovie movie) async {
  HapticFeedback.selectionClick();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.7),
    constraints: const BoxConstraints(maxWidth: 800),
    sheetAnimationStyle: MediaQuery.of(context).disableAnimations
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 380),
            reverseDuration: Duration(milliseconds: 280)),
    builder: (sheetContext) => MovieDetailsSheet(
      movie: movie,
      onPlay: () => playTitle(sheetContext, movie),
    ),
  );
}

class MovieCard extends StatelessWidget {
  final TmdbMovie movie;
  final int index;
  final bool isLarge;
  final int? rank;

  const MovieCard({
    super.key,
    required this.movie,
    required this.index,
    this.isLarge = false,
    this.rank,
  });

  @override
  Widget build(BuildContext context) => EditorialReveal(
      delay: (index % 5) * 65,
      child: CinematicPressable(
        label:
            '${movie.title}, ${movie.isTvShow ? 'TV series' : 'movie'}. View details',
        onTap: () => showMovieDetails(context, movie),
        hoverScale: 1.035,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: rank == null ? 2 / 3 : 0.8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    left: rank == null ? 0 : 42,
                    child: PosterTilt(
                        child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: AppTheme.elevated,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ArtworkMotion(
                          child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (movie.posterUrl.isNotEmpty)
                            ArtworkImage(
                              imageUrl: movie.posterUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: isLarge ? 500 : 360,
                              fadeInDuration: AppTheme.motion(context, 250),
                              placeholder: (_, url) =>
                                  const ColoredBox(color: AppTheme.surface),
                              errorWidget: (_, url, error) =>
                                  const _PosterFallback(),
                            )
                          else
                            const _PosterFallback(),
                          const DecoratedBox(
                              decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, 0.6, 1],
                              colors: [
                                Color(0x33000000),
                                Colors.transparent,
                                Color(0x99000000)
                              ],
                            ),
                          )),
                          const Positioned(
                            top: 8,
                            left: 9,
                            child: ArtoryMark(size: 22),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.48),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                movie.isTvShow ? 'SERIES' : 'FILM',
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          if (movie.voteAverage > 0)
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.58),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.16)),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: AppTheme.sport, size: 12),
                                    const SizedBox(width: 3),
                                    Text(movie.voteAverage.toStringAsFixed(1),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        )),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      )),
                    )),
                  ),
                  if (rank != null)
                    Positioned(
                      left: 0,
                      bottom: -7,
                      child: ExcludeSemantics(
                          child: Stack(children: [
                        Text('$rank',
                            style:
                                AppTheme.display(isLarge ? 122 : 100).copyWith(
                                    letterSpacing: -6,
                                    foreground: Paint()
                                      ..style = PaintingStyle.stroke
                                      ..strokeWidth = 2
                                      ..color = const Color(0xFFB3B3B3))),
                        Text('$rank',
                            style: AppTheme.display(isLarge ? 122 : 100,
                                    color: AppTheme.background)
                                .copyWith(letterSpacing: -6)),
                      ])),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(movie.isTvShow ? 'TV Series' : 'Movie',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
          ],
        ),
      ));
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: AppTheme.surface,
        child: Center(
            child: Icon(Icons.local_movies_outlined,
                color: AppTheme.muted, size: 30)),
      );
}

/// Shared sizing keeps poster cards consistent in every responsive grid.
class MovieGridSliver extends StatelessWidget {
  final List<TmdbMovie> movies;
  final bool isLoading;

  const MovieGridSliver(
      {super.key, this.movies = const [], this.isLoading = false});

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: EdgeInsets.symmetric(
            horizontal: AppTheme.gutter(context), vertical: 10),
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) {
            final columns = AppTheme.gridColumns(constraints.crossAxisExtent);
            final width =
                (constraints.crossAxisExtent - (columns - 1) * 12) / columns;
            return SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 22,
                mainAxisExtent: width * 1.5 +
                    62 * MediaQuery.textScalerOf(context).scale(1),
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => isLoading
                    ? const MovieSkeleton()
                    : MovieCard(
                        key: ValueKey(
                            '${movies[index].isTvShow}-${movies[index].id}'),
                        movie: movies[index],
                        index: index,
                      ),
                childCount: isLoading ? columns * 3 : movies.length,
              ),
            );
          },
        ),
      );
}

class MovieDetailsSheet extends ConsumerStatefulWidget {
  final TmdbMovie movie;
  final VoidCallback onPlay;

  const MovieDetailsSheet(
      {super.key, required this.movie, required this.onPlay});

  @override
  ConsumerState<MovieDetailsSheet> createState() => _MovieDetailsSheetState();
}

class _MovieDetailsSheetState extends ConsumerState<MovieDetailsSheet> {
  List<TmdbSeason> _seasons = [];
  List<TmdbEpisode> _episodes = [];
  int? _selectedSeason;
  int _episodeRequest = 0;
  bool _loadingSeasons = false;
  bool _loadingEpisodes = false;
  bool _expandedOverview = false;

  @override
  void initState() {
    super.initState();
    if (widget.movie.isTvShow) _fetchSeasons();
  }

  Future<void> _fetchSeasons() async {
    setState(() => _loadingSeasons = true);
    final seasons = await TmdbService.getTvSeasons(widget.movie.id);
    if (!mounted) return;
    final unique = {for (final season in seasons) season.seasonNumber: season};
    setState(() {
      _seasons = unique.values.toList()
        ..sort((a, b) => a.seasonNumber.compareTo(b.seasonNumber));
      _selectedSeason = _seasons.isEmpty ? null : _seasons.first.seasonNumber;
      _loadingSeasons = false;
    });
    if (_selectedSeason != null) _fetchEpisodes(_selectedSeason!);
  }

  Future<void> _fetchEpisodes(int season) async {
    final request = ++_episodeRequest;
    setState(() {
      _selectedSeason = season;
      _loadingEpisodes = true;
      _episodes = [];
    });
    final episodes = await TmdbService.getTvEpisodes(widget.movie.id, season);
    if (!mounted || request != _episodeRequest) return;
    setState(() {
      _episodes = episodes;
      _loadingEpisodes = false;
    });
  }

  void _play() {
    if (widget.movie.isTvShow && _selectedSeason != null) {
      playTitle(context, widget.movie,
          seasonNumber: _selectedSeason,
          episodeNumber: _episodes.isEmpty ? 1 : _episodes.first.episodeNumber);
    } else {
      widget.onPlay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final saved = ref
        .watch(myListProvider)
        .any((item) => item.id == movie.id && item.isTvShow == movie.isTvShow);
    return DraggableScrollableSheet(
      initialChildSize: 0.91,
      minChildSize: 0.55,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, controller) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        child: ArtworkColorBuilder(
          imageUrl:
              movie.posterUrl.isNotEmpty ? movie.posterUrl : movie.backdropUrl,
          fallback: AppTheme.surface,
          builder: (context, tint) => _buildSheet(context, controller, saved,
              Color.lerp(AppTheme.surface, tint, 0.18)!),
        ),
      ),
    );
  }

  Widget _buildSheet(BuildContext context, ScrollController controller,
      bool saved, Color sheetColor) {
    final movie = widget.movie;
    return ColoredBox(
      color: sheetColor,
      child: CustomScrollView(
        controller: controller,
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).width > 600 ? 330 : 250,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (movie.backdropUrl.isNotEmpty)
                    ArtworkImage(
                      imageUrl: movie.backdropUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 1200,
                      fadeInDuration: AppTheme.motion(context, 300),
                      errorWidget: (_, url, error) => const _PosterFallback(),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.45, 1],
                        colors: [
                          const Color(0x22000000),
                          Colors.transparent,
                          sheetColor
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 11,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 18,
                    child: IconButton.filledTonal(
                      tooltip: 'Close details',
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surface),
                      icon: const Icon(Icons.close_rounded,
                          size: 20, color: AppTheme.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(26, 0, 26, 22),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.isTvShow ? 'TV SERIES' : 'FEATURE FILM',
                      style: const TextStyle(
                          color: AppTheme.accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.5)),
                  const SizedBox(height: 10),
                  Text(movie.title, style: AppTheme.display(52)),
                  if (movie.voteAverage > 0) ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      const Icon(Icons.star_rounded,
                          color: AppTheme.ink, size: 17),
                      const SizedBox(width: 5),
                      Flexible(
                          child: Text(
                              '${movie.voteAverage.toStringAsFixed(1)}  ·  TMDB rating',
                              style: const TextStyle(
                                  color: AppTheme.muted, fontSize: 12))),
                    ]),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: CinematicButton(
                          label: movie.isTvShow && _selectedSeason != null
                              ? 'Play season $_selectedSeason'
                              : 'Watch now',
                          icon: Icons.play_arrow_rounded,
                          onTap: _play,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Tooltip(
                        excludeFromSemantics: true,
                        message:
                            saved ? 'Remove from My List' : 'Add to My List',
                        child: CinematicPressable(
                          label:
                              saved ? 'Remove from My List' : 'Add to My List',
                          onTap: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(myListProvider.notifier)
                                .toggleMovie(movie);
                          },
                          child: AnimatedContainer(
                            duration: AppTheme.motion(context),
                            width: 54,
                            height: 52,
                            decoration: BoxDecoration(
                              color: saved
                                  ? AppTheme.highlight
                                  : AppTheme.elevated,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color:
                                      saved ? AppTheme.accent : AppTheme.line),
                            ),
                            child: AnimatedSwitcher(
                              duration: AppTheme.motion(context, 200),
                              child: Icon(
                                  saved
                                      ? Icons.check_rounded
                                      : Icons.add_rounded,
                                  key: ValueKey(saved),
                                  color: AppTheme.ink),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  AnimatedSize(
                    duration: AppTheme.motion(context, 280),
                    alignment: Alignment.topCenter,
                    curve: AppTheme.curve,
                    child: Text(
                        movie.overview.isEmpty
                            ? 'No description available yet.'
                            : movie.overview,
                        maxLines: _expandedOverview ? null : 3,
                        overflow: _expandedOverview
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.muted, fontSize: 14, height: 1.75)),
                  ),
                  if (movie.overview.length > 160)
                    TextButton(
                      onPressed: () => setState(
                          () => _expandedOverview = !_expandedOverview),
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      child: Text(_expandedOverview ? 'Show less' : 'Read more',
                          style: const TextStyle(fontSize: 12)),
                    ),
                  if (movie.isTvShow) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 20,
                      runSpacing: 12,
                      children: [
                        const Text('Episodes',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6)),
                        if (_seasons.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                                color: AppTheme.elevated,
                                borderRadius: BorderRadius.circular(10)),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: _selectedSeason,
                                dropdownColor: AppTheme.elevated,
                                borderRadius: BorderRadius.circular(12),
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600),
                                items: _seasons
                                    .map((season) => DropdownMenuItem(
                                        value: season.seasonNumber,
                                        child: Text(
                                            'Season ${season.seasonNumber}')))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null &&
                                      value != _selectedSeason) {
                                    _fetchEpisodes(value);
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (movie.isTvShow)
            if (_loadingSeasons || _loadingEpisodes)
              const SliverToBoxAdapter(
                child: Padding(
                    padding: EdgeInsets.all(35),
                    child: Center(
                        child: SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2)))),
              )
            else if (_seasons.isEmpty || _episodes.isEmpty)
              SliverToBoxAdapter(
                child: CinematicEmptyState(
                  icon: Icons.tv_rounded,
                  title: 'Episodes unavailable',
                  message:
                      'We couldn’t load the episode list. You can try again.',
                  onRetry: _seasons.isEmpty
                      ? _fetchSeasons
                      : () => _fetchEpisodes(_selectedSeason!),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                sliver: SliverList.builder(
                  itemCount: _episodes.length,
                  itemBuilder: (context, index) {
                    final episode = _episodes[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: CinematicPressable(
                        label:
                            'Play episode ${episode.episodeNumber}: ${episode.name}',
                        onTap: () => playTitle(context, movie,
                            seasonNumber: _selectedSeason,
                            episodeNumber: episode.episodeNumber),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: AppTheme.elevated.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: SizedBox(
                                  width: 106,
                                  height: 64,
                                  child: episode.stillUrl.isEmpty
                                      ? const _PosterFallback()
                                      : ArtworkImage(
                                          imageUrl: episode.stillUrl,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 300,
                                          fadeInDuration:
                                              AppTheme.motion(context, 200),
                                          errorWidget: (_, url, error) =>
                                              const _PosterFallback(),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        '${episode.episodeNumber}. ${episode.name}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 5),
                                    Text(episode.overview,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.muted,
                                            height: 1.5)),
                                    if (episode.runtime != null) ...[
                                      const SizedBox(height: 4),
                                      Text('${episode.runtime} min',
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color: AppTheme.muted)),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.play_circle_outline_rounded,
                                  size: 23, color: AppTheme.ink),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          SliverToBoxAdapter(
              child: SizedBox(
                  height: MediaQuery.viewPaddingOf(context).bottom + 30)),
        ],
      ),
    );
  }
}
