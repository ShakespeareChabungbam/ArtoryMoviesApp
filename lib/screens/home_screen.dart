import 'package:flutter/material.dart';

import '../models/tmdb_movie.dart';
import '../navigation.dart';
import '../services/tmdb_service.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork_palette.dart';
import '../widgets/artory_story_panel.dart';
import '../widgets/carousel.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/continue_watching_carousel.dart';
import '../widgets/editorial_feature.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_skeleton.dart';
import '../widgets/watermark.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onSearch;

  const HomeScreen({super.key, this.onSearch});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const _slideDuration = Duration(seconds: 8);
  late final AnimationController _autoplay;
  final ValueNotifier<double> _glowStrength = ValueNotifier(1);
  List<TmdbMovie> _trending = [];
  List<TmdbMovie> _series = [];
  int _featuredIndex = 0;
  int _loadGeneration = 0;
  String _filter = 'For you';
  bool _loading = true;
  bool _loadingSeries = true;
  bool _hasError = false;

  List<TmdbMovie> get _filtered => _trending
      .where((movie) =>
          _filter == 'For you' || (_filter == 'TV Shows') == movie.isTvShow)
      .toList();

  @override
  void initState() {
    super.initState();
    _autoplay = AnimationController(vsync: this, duration: _slideDuration)
      ..addStatusListener(_onAutoplayStatus);
    _loadData();
  }

  @override
  void dispose() {
    _autoplay.dispose();
    _glowStrength.dispose();
    super.dispose();
  }

  /// Advances the hero banner. Ticks pause automatically on other tabs and
  /// under full-screen routes; a sheet on top only delays the change.
  void _onAutoplayStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      setState(() => _featuredIndex++);
    }
    _restartAutoplay();
  }

  void _restartAutoplay() {
    if (!mounted) return;
    if (_trending.isEmpty || MediaQuery.disableAnimationsOf(context)) {
      _autoplay.stop();
      _autoplay.value = 0;
      return;
    }
    _autoplay.forward(from: 0);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _glowStrength.value =
          1 - (notification.metrics.pixels / 900).clamp(0.0, 0.6);
    }
    return false;
  }

  Future<void> _loadData() async {
    final generation = ++_loadGeneration;
    setState(() {
      _hasError = false;
      _loading = _trending.isEmpty;
      _loadingSeries = _series.isEmpty;
    });
    try {
      final trending = await TmdbService.getTrending();
      if (!mounted || generation != _loadGeneration) return;
      if (trending.isEmpty) throw StateError('No titles returned.');
      setState(() {
        _trending = trending;
        _featuredIndex = 0;
        _loading = false;
      });
      _restartAutoplay();
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _loadingSeries = false;
        _hasError = _trending.isEmpty;
      });
      return;
    }
    try {
      final series = await TmdbService.getPopularSeries();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _series = series;
        _loadingSeries = false;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loadingSeries = false);
    }
  }

  void _setFilter(String value) {
    if (_filter == value) return;
    setState(() {
      _filter = value;
      _featuredIndex = 0;
    });
    _restartAutoplay();
  }

  void _showFeature(int index) {
    setState(() => _featuredIndex = index);
    _restartAutoplay();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: EdgeInsets.only(bottom: AppTheme.bottomInset(context)),
              child: CinematicEmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'A brief intermission.',
                message:
                    'We couldn’t load the library. Check your connection and try again.',
                onRetry: _loadData,
              ),
            ),
          ),
        ),
      );
    }
    final titles = _filtered;
    final features = titles.take(5).toList();
    final movie =
        features.isEmpty ? null : features[_featuredIndex % features.length];
    final films = titles.where((item) => !item.isTvShow).toList();
    final rankedFilms = [...films]
      ..sort((a, b) => b.voteAverage.compareTo(a.voteAverage));
    final glowUrl = movie == null
        ? ''
        : (movie.posterUrl.isNotEmpty ? movie.posterUrl : movie.backdropUrl);
    return Stack(children: [
      // Ambient light that takes its color from the featured title.
      Positioned.fill(
        child: IgnorePointer(
          child: ArtworkColorBuilder(
            imageUrl: glowUrl,
            fallback: AppTheme.highlight,
            builder: (context, color) => ValueListenableBuilder<double>(
              valueListenable: _glowStrength,
              builder: (context, strength, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.15),
                    radius: 1.35,
                    stops: const [0, 0.45, 1],
                    colors: [
                      color.withValues(alpha: 0.32 * strength),
                      color.withValues(alpha: 0.1 * strength),
                      color.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: _buildFeed(context, titles, features, movie, rankedFilms),
      ),
    ]);
  }

  Widget _buildFeed(BuildContext context, List<TmdbMovie> titles,
      List<TmdbMovie> features, TmdbMovie? movie, List<TmdbMovie> rankedFilms) {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.accent,
      backgroundColor: AppTheme.surface,
      child: CustomScrollView(
        key: const PageStorageKey('home-scroll'),
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  AppTheme.gutter(context), 12, AppTheme.gutter(context), 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  ...['For you', 'Movies', 'TV Shows'].map((value) => Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: FilterPill(
                            label: value,
                            selected: _filter == value,
                            onTap: () => _setFilter(value)),
                      )),
                ]),
              ),
            ),
          ),
          if (_loading)
            const SliverToBoxAdapter(child: HomeHeroSkeleton())
          else if (movie != null)
            SliverToBoxAdapter(
                child: EditorialFeature(
              movie: movie,
              index: _featuredIndex % features.length,
              count: features.length,
              progress: features.length > 1 &&
                      !MediaQuery.disableAnimationsOf(context)
                  ? _autoplay
                  : null,
              onPrevious: () =>
                  _showFeature((_featuredIndex - 1) % features.length),
              onNext: () =>
                  _showFeature((_featuredIndex + 1) % features.length),
              onPlay: () => movie.isTvShow
                  ? showMovieDetails(context, movie)
                  : playTitle(context, movie),
              onDetails: () => showMovieDetails(context, movie),
            ))
          else
            SliverToBoxAdapter(
                child: CinematicEmptyState(
              icon: Icons.movie_outlined,
              title: 'More titles are on the way',
              message: 'Explore another collection while we refresh this one.',
              onRetry: () => _setFilter('For you'),
            )),
          const SliverToBoxAdapter(child: ContinueWatchingCarousel()),
          SliverToBoxAdapter(
              child: Carousel(
            title: 'Trending Now',
            movies: titles,
            isLoading: _loading,
          )),
          if (_filter != 'TV Shows')
            SliverToBoxAdapter(
                child: Carousel(
              title: 'Top Rated Right Now',
              subtitle: 'Highly rated movies from today’s trending titles.',
              movies: rankedFilms.take(10).toList(),
              isLoading: _loading,
              isLarge: true,
              showRank: true,
            )),
          if (_filter != 'Movies')
            SliverToBoxAdapter(
                child: Carousel(
              title: 'Popular TV Shows',
              movies: _series,
              isLoading: _loadingSeries,
            )),
          if (widget.onSearch != null)
            SliverToBoxAdapter(
                child: ArtoryStoryPanel(onDiscover: widget.onSearch!)),
          const SliverToBoxAdapter(child: WatermarkFooter()),
          SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.bottomInset(context))),
        ],
      ),
    );
  }
}
