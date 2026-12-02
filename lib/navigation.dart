import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/tmdb_movie.dart';
import 'screens/video_player_screen.dart';
import 'theme/app_theme.dart';

Future<T?> pushCinematicRoute<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(PageRouteBuilder<T>(
      transitionDuration: AppTheme.motion(context, 420),
      reverseTransitionDuration: AppTheme.motion(context, 300),
      pageBuilder: (_, animation, secondaryAnimation) => screen,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: AppTheme.curve);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0, 0.025), end: Offset.zero)
                    .animate(curved),
            child: child,
          ),
        );
      },
    ));

void playTitle(BuildContext context, TmdbMovie movie,
    {int? seasonNumber, int? episodeNumber}) {
  HapticFeedback.lightImpact();
  pushCinematicRoute<void>(
    context,
    VideoPlayerScreen(
      movieId: movie.id,
      movieTitle: movie.title,
      isTvShow: movie.isTvShow,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      posterPath: movie.posterPath,
      backdropPath: movie.backdropPath,
      voteAverage: movie.voteAverage,
      overview: movie.overview,
    ),
  );
}
