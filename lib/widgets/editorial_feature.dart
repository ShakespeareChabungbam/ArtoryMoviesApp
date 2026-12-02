import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/tmdb_movie.dart';
import '../theme/app_theme.dart';
import 'artwork_image.dart';
import 'brand_graphics.dart';
import 'cinematic_ui.dart';
import 'editorial_motion.dart';

class EditorialFeature extends StatelessWidget {
  final TmdbMovie movie;
  final int index;
  final int count;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPlay;
  final VoidCallback onDetails;

  /// Time until the next slide, from 0 to 1. Fills the active dot.
  final Animation<double>? progress;

  const EditorialFeature({
    super.key,
    required this.movie,
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required this.onPlay,
    required this.onDetails,
    this.progress,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          final compact = !wide && MediaQuery.sizeOf(context).height < 650;
          final gutter = AppTheme.gutter(context);
          final artworkUrl = !wide && movie.posterUrl.isNotEmpty
              ? movie.posterUrl
              : movie.backdropUrl;
          final height = wide
              ? (MediaQuery.sizeOf(context).height * 0.73).clamp(520.0, 740.0)
              : (compact ? 430.0 : 540.0);

          return Stack(
            children: [
              // Artwork fades out at the bottom so the page's color glow
              // shows through instead of a hard edge.
              Positioned.fill(
                child: ClipRect(
                    child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, wide ? 0.6 : 0.55, 1],
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Colors.transparent
                    ],
                  ).createShader(bounds),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _ParallaxArtwork(
                        child: PointerDepth(
                            child: AnimatedSwitcher(
                          duration: AppTheme.motion(context, 700),
                          child: SizedBox.expand(
                            key: ValueKey(
                                'feature-art-${movie.isTvShow}-${movie.id}'),
                            child: _KenBurns(
                              child: artworkUrl.isEmpty
                                  ? const _FeatureFallback()
                                  : ArtworkImage(
                                      imageUrl: artworkUrl,
                                      fit: BoxFit.cover,
                                      alignment: wide
                                          ? Alignment.centerRight
                                          : Alignment.topCenter,
                                      memCacheWidth: (constraints.maxWidth *
                                              MediaQuery.devicePixelRatioOf(
                                                  context))
                                          .round()
                                          .clamp(600, 1920),
                                      fadeInDuration:
                                          AppTheme.motion(context, 450),
                                      placeholder: (_, url) =>
                                          const _FeatureFallback(),
                                      errorWidget: (_, url, error) =>
                                          const _FeatureFallback(),
                                    ),
                            ),
                          ),
                        )),
                      ),
                      if (wide)
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xED141414),
                                Color(0x99141414),
                                Color(0x00141414)
                              ],
                              stops: [0, 0.4, 1],
                            ),
                          ),
                        ),
                    ],
                  ),
                )),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.3, 0.66, 0.88, 1],
                      colors: [
                        const Color(0x22141414),
                        wide
                            ? const Color(0x00141414)
                            : const Color(0x33141414),
                        wide
                            ? const Color(0x66141414)
                            : const Color(0xE0141414),
                        wide
                            ? const Color(0x44141414)
                            : const Color(0xAA141414),
                        const Color(0x00141414),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: -60,
                width: wide ? 520 : 300,
                height: wide ? 440 : 330,
                child: ArtoryVectorField(
                  artwork: ArtoryArtwork.orbit,
                  intensity: wide ? 0.28 : 0.16,
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      gutter, wide ? 115 : (compact ? 80 : 215), gutter, 84),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 580 : 500),
                      child: EditorialReveal(
                        key: ValueKey(
                            'feature-copy-${movie.isTvShow}-${movie.id}'),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const ArtoryMark(size: 28),
                              const SizedBox(width: 9),
                              Flexible(
                                  child: Text(
                                      movie.isTvShow ? 'SERIES' : 'FILM',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          letterSpacing: 2.5,
                                          fontWeight: FontWeight.w600))),
                            ]),
                            const SizedBox(height: 12),
                            AnimatedSwitcher(
                              duration: AppTheme.motion(context, 300),
                              layoutBuilder: (current, previous) => Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  ...previous,
                                  if (current != null) current
                                ],
                              ),
                              child: Text(
                                movie.title.toUpperCase(),
                                key: ValueKey(
                                    'feature-title-${movie.isTvShow}-${movie.id}'),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.headline(wide ? 72 : 48,
                                        color: Colors.white)
                                    .copyWith(shadows: const [
                                  Shadow(color: Colors.black45, blurRadius: 28)
                                ]),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (movie.voteAverage > 0)
                                  Text(
                                      '${movie.voteAverage.toStringAsFixed(1)} TMDB',
                                      style: const TextStyle(
                                          color: AppTheme.rating,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                                Text(movie.isTvShow ? 'TV Series' : 'Movie',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: AppTheme.sport
                                          .withValues(alpha: 0.12),
                                      border: Border.all(
                                          color: AppTheme.sport
                                              .withValues(alpha: 0.42)),
                                      borderRadius: BorderRadius.circular(3)),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.bolt_rounded,
                                          color: AppTheme.sport, size: 11),
                                      SizedBox(width: 3),
                                      Text('TRENDING',
                                          style: TextStyle(
                                              color: AppTheme.sport,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (!compact) ...[
                              const SizedBox(height: 16),
                              Text(
                                movie.overview.isEmpty
                                    ? 'Discover your next favorite.'
                                    : movie.overview,
                                maxLines: wide ? 3 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: const Color(0xFFE0E0E0),
                                    fontSize: wide ? 16 : 13,
                                    height: 1.55),
                              ),
                            ],
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                CinematicButton(
                                    label: movie.isTvShow
                                        ? 'View episodes'
                                        : 'Play',
                                    icon: Icons.play_arrow_rounded,
                                    onTap: onPlay),
                                CinematicButton(
                                    label: 'More info',
                                    icon: Icons.info_outline_rounded,
                                    secondary: true,
                                    onTap: onDetails),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 22,
                left: gutter,
                right: gutter,
                child: Row(
                  children: [
                    ...List.generate(
                        count,
                        (dot) => AnimatedContainer(
                              duration: AppTheme.motion(context),
                              margin: const EdgeInsets.only(right: 5),
                              height: 3,
                              width: dot == index ? 28 : 12,
                              decoration: BoxDecoration(
                                  color: dot == index && progress == null
                                      ? AppTheme.accent
                                      : Colors.white30,
                                  borderRadius: BorderRadius.circular(2)),
                              child: dot == index && progress != null
                                  ? AnimatedBuilder(
                                      animation: progress!,
                                      builder: (context, _) =>
                                          FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor:
                                            progress!.value.clamp(0.0, 1.0),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: AppTheme.accent,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                            boxShadow: [
                                              BoxShadow(
                                                  color: AppTheme.accent
                                                      .withValues(alpha: 0.8),
                                                  blurRadius: 6),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  : null,
                            )),
                    const Spacer(),
                    _FeatureArrow(
                        tooltip: 'Previous featured title',
                        icon: Icons.chevron_left_rounded,
                        onTap: count > 1 ? onPrevious : null),
                    const SizedBox(width: 8),
                    _FeatureArrow(
                        tooltip: 'Next featured title',
                        icon: Icons.chevron_right_rounded,
                        onTap: count > 1 ? onNext : null),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

class _FeatureArrow extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  const _FeatureArrow({required this.tooltip, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) => IconButton.outlined(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          foregroundColor: AppTheme.ink,
          backgroundColor: Colors.black26,
          side: const BorderSide(color: Colors.white30),
          minimumSize: const Size(44, 44),
        ),
        icon: Icon(icon, size: 22),
      );
}

class _FeatureFallback extends StatelessWidget {
  const _FeatureFallback();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF493034), Color(0xFF242329), AppTheme.background],
          ),
        ),
      );
}

/// Moves the artwork slower than the page while scrolling and dims it as it
/// leaves. Also pauses the artwork's animation once it is scrolled away.
class _ParallaxArtwork extends StatefulWidget {
  final Widget child;

  const _ParallaxArtwork({required this.child});

  @override
  State<_ParallaxArtwork> createState() => _ParallaxArtworkState();
}

class _ParallaxArtworkState extends State<_ParallaxArtwork> {
  ScrollPosition? _position;
  bool _visible = true;
  double _height = 600;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == _position) return;
    _position?.removeListener(_updateVisibility);
    _position = position;
    _position?.addListener(_updateVisibility);
  }

  void _updateVisibility() {
    final position = _position;
    if (!mounted || position == null || !position.hasPixels) return;
    final visible = position.pixels < _height + 120;
    if (visible == _visible) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateVisibility());
      return;
    }
    setState(() => _visible = visible);
  }

  @override
  void dispose() {
    _position?.removeListener(_updateVisibility);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = TickerMode(enabled: _visible, child: widget.child);
    final position = _position;
    if (position == null || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return LayoutBuilder(builder: (context, constraints) {
      final height = constraints.maxHeight;
      _height = height;
      final travel = height * 0.14;
      return AnimatedBuilder(
        animation: position,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: height + travel,
          maxHeight: height + travel,
          child: child,
        ),
        builder: (context, layer) {
          final pixels =
              position.hasPixels ? position.pixels.clamp(0.0, height) : 0.0;
          final shift = (pixels * 0.4).clamp(0.0, travel);
          final dim = height == 0 ? 0.0 : (pixels / height) * 0.55;
          return Stack(fit: StackFit.expand, children: [
            Transform.translate(
                offset: Offset(0, shift - travel), child: layer),
            if (dim > 0)
              IgnorePointer(
                  child:
                      ColoredBox(color: Colors.black.withValues(alpha: dim))),
          ]);
        },
      );
    });
  }
}

/// Slow zoom and drift on the featured artwork.
class _KenBurns extends StatefulWidget {
  final Widget child;

  const _KenBurns({required this.child});

  @override
  State<_KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<_KenBurns>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 16));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.scale(
          scale: 1.02 + 0.1 * t,
          alignment: Alignment(-0.3 + 0.6 * t, -0.2),
          child: child,
        );
      },
    );
  }
}
