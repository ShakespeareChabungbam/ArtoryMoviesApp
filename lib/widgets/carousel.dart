import 'package:flutter/material.dart';

import '../models/tmdb_movie.dart';
import '../theme/app_theme.dart';
import 'cinematic_ui.dart';
import 'movie_card.dart';
import 'movie_skeleton.dart';

class Carousel extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String? badge;
  final List<TmdbMovie> movies;
  final bool isLarge;
  final bool isLoading;
  final bool showRank;

  const Carousel({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    required this.movies,
    this.isLarge = false,
    this.isLoading = false,
    this.showRank = false,
  });

  @override
  State<Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<Carousel> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scroll(bool forward) {
    if (!_controller.hasClients) return;
    final target = (_controller.offset +
            (forward ? 1 : -1) * _controller.position.viewportDimension * 0.8)
        .clamp(0.0, _controller.position.maxScrollExtent)
        .toDouble();
    final duration = AppTheme.motion(context, 480);
    if (duration == Duration.zero) {
      _controller.jumpTo(target);
    } else {
      _controller.animateTo(target, duration: duration, curve: AppTheme.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading && widget.movies.isEmpty) {
      return const SizedBox.shrink();
    }
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final width =
        widget.isLarge ? (wide ? 252.0 : 188.0) : (wide ? 194.0 : 148.0);
    final cardHeight = width / (widget.showRank ? 0.8 : 2 / 3);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            title: widget.title,
            subtitle: widget.subtitle,
            trailing: wide && !widget.isLoading
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Scroll left',
                        onPressed: () => _scroll(false),
                        icon: const Icon(Icons.chevron_left_rounded,
                            color: AppTheme.ink, size: 25),
                      ),
                      IconButton(
                        tooltip: 'Scroll right',
                        onPressed: () => _scroll(true),
                        icon: const Icon(Icons.chevron_right_rounded,
                            color: AppTheme.ink, size: 25),
                      ),
                    ],
                  )
                : null,
          ),
          SizedBox(
            height: cardHeight + 62 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.separated(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.gutter(context), vertical: 5),
              itemCount: widget.isLoading ? 6 : widget.movies.length,
              separatorBuilder: (_, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: width,
                child: widget.isLoading
                    ? const MovieSkeleton()
                    : MovieCard(
                        key: ValueKey(
                            '${widget.movies[index].isTvShow}-${widget.movies[index].id}'),
                        movie: widget.movies[index],
                        index: index,
                        isLarge: widget.isLarge,
                        rank: widget.showRank ? index + 1 : null,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
