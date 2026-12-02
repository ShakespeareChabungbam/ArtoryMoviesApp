import 'package:flutter/material.dart';

import '../models/tmdb_movie.dart';
import '../services/tmdb_service.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/movie_card.dart';
import '../widgets/watermark.dart';

class CategoryDetailsScreen extends StatefulWidget {
  final String genreId;
  final String genreName;
  final bool isTv;

  const CategoryDetailsScreen(
      {super.key,
      required this.genreId,
      required this.genreName,
      required this.isTv});

  @override
  State<CategoryDetailsScreen> createState() => _CategoryDetailsScreenState();
}

class _CategoryDetailsScreenState extends State<CategoryDetailsScreen> {
  List<TmdbMovie> _movies = [];
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchMovies();
  }

  Future<void> _fetchMovies() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final movies =
          await TmdbService.getByGenre(widget.genreId, isTv: widget.isTv);
      if (!mounted) return;
      setState(() {
        _movies = movies;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: RefreshIndicator(
          onRefresh: _fetchMovies,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverAppBar(
                pinned: true,
                leading: IconButton(
                    tooltip: 'Back',
                    icon:
                        const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    onPressed: () => Navigator.pop(context)),
                title: Text(widget.genreName,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              SliverToBoxAdapter(
                  child: ScreenHeading(
                title: widget.genreName,
                subtitle: widget.isTv
                    ? 'Discover your next favorite series.'
                    : 'Find your next movie night.',
              )),
              if (_loading)
                const MovieGridSliver(isLoading: true)
              else if (_hasError || _movies.isEmpty)
                SliverToBoxAdapter(
                  child: CinematicEmptyState(
                    icon: _hasError
                        ? Icons.wifi_off_rounded
                        : Icons.local_movies_outlined,
                    title: _hasError
                        ? 'A small interruption'
                        : 'More stories are on the way',
                    message: _hasError
                        ? 'We couldn’t load this collection. Try again in a moment.'
                        : 'There are no titles in this collection right now.',
                    onRetry: _fetchMovies,
                  ),
                )
              else
                MovieGridSliver(movies: _movies),
              const SliverToBoxAdapter(child: WatermarkFooter()),
              SliverToBoxAdapter(
                  child: SizedBox(
                      height: MediaQuery.viewPaddingOf(context).bottom + 24)),
            ],
          ),
        ),
      );
}
