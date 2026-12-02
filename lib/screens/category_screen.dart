import 'package:flutter/material.dart';

import '../navigation.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_graphics.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/editorial_motion.dart';
import '../widgets/watermark.dart';
import 'category_details_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  static const _genres = [
    (
      id: '28',
      name: 'Action',
      caption: 'Turn up the adrenaline',
      tv: false,
      icon: Icons.bolt_rounded,
      color: Color(0xFF72232C)
    ),
    (
      id: '18',
      name: 'Drama',
      caption: 'Stories that stay with you',
      tv: false,
      icon: Icons.theater_comedy_outlined,
      color: Color(0xFF45334F)
    ),
    (
      id: '878',
      name: 'Sci-Fi',
      caption: 'Beyond the ordinary',
      tv: false,
      icon: Icons.public_rounded,
      color: Color(0xFF243F5D)
    ),
    (
      id: '35',
      name: 'Comedy',
      caption: 'Your next good laugh',
      tv: false,
      icon: Icons.sentiment_very_satisfied_rounded,
      color: Color(0xFF71532C)
    ),
    (
      id: '27',
      name: 'Horror',
      caption: 'Keep the lights on',
      tv: false,
      icon: Icons.visibility_outlined,
      color: Color(0xFF3B383D)
    ),
    (
      id: '10749',
      name: 'Romance',
      caption: 'Fall for a good story',
      tv: false,
      icon: Icons.favorite_outline_rounded,
      color: Color(0xFF6B3448)
    ),
    (
      id: '16',
      name: 'Animation',
      caption: 'A little imagination',
      tv: false,
      icon: Icons.auto_awesome_outlined,
      color: Color(0xFF275153)
    ),
    (
      id: '80',
      name: 'Crime',
      caption: 'One more twist',
      tv: true,
      icon: Icons.fingerprint_rounded,
      color: Color(0xFF3F3A54)
    ),
    (
      id: '10759',
      name: 'Adventure',
      caption: 'The journey starts here',
      tv: true,
      icon: Icons.explore_outlined,
      color: Color(0xFF354C37)
    ),
    (
      id: '10765',
      name: 'Other worlds',
      caption: 'Sci-Fi & fantasy series',
      tv: true,
      icon: Icons.nights_stay_outlined,
      color: Color(0xFF323762)
    ),
  ];

  @override
  Widget build(BuildContext context) => CustomScrollView(
        key: const PageStorageKey('explore-scroll'),
        physics: const BouncingScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
              child: ScreenHeading(
                  title: 'Explore',
                  subtitle: 'Movies and TV shows for every mood.')),
          SliverPadding(
            padding: EdgeInsets.symmetric(
                horizontal: AppTheme.gutter(context), vertical: 8),
            sliver: SliverLayoutBuilder(
                builder: (context, constraints) => SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: constraints.crossAxisExtent >= 1100
                            ? 4
                            : (constraints.crossAxisExtent >= 760
                                ? 3
                                : (constraints.crossAxisExtent >= 480 ? 2 : 1)),
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent:
                            190 * MediaQuery.textScalerOf(context).scale(1),
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final genre = _genres[index];
                        return EditorialReveal(
                            delay: (index % 3) * 90,
                            child: CinematicPressable(
                              label:
                                  'Explore ${genre.name}${genre.tv ? ' series' : ''}',
                              onTap: () => pushCinematicRoute<void>(
                                  context,
                                  CategoryDetailsScreen(
                                      genreId: genre.id,
                                      genreName: genre.name,
                                      isTv: genre.tv)),
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: PointerDepth(
                                      distance: 8,
                                      child: Container(
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                genre.color,
                                                Color.lerp(genre.color,
                                                    AppTheme.background, 0.65)!
                                              ]),
                                          border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.06)),
                                        ),
                                        child: Stack(
                                          children: [
                                            Positioned(
                                              top: -30,
                                              right: -42,
                                              width: 260,
                                              height: 250,
                                              child: ArtoryVectorField(
                                                artwork: [
                                                  ArtoryArtwork.orbit,
                                                  ArtoryArtwork.ribbon,
                                                  ArtoryArtwork.prism
                                                ][index % 3],
                                                color: const Color(0xFFFFE3D8),
                                                intensity: 0.45,
                                                seed: index.toDouble(),
                                                animated: false,
                                              ),
                                            ),
                                            Positioned(
                                                right: -18,
                                                bottom: -14,
                                                child: Transform.rotate(
                                                    angle: -0.2,
                                                    child: Icon(genre.icon,
                                                        size: 140,
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.07)))),
                                            Padding(
                                              padding: const EdgeInsets.all(22),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(children: [
                                                    Expanded(
                                                        child: Text(
                                                            genre.tv
                                                                ? 'TV SHOWS'
                                                                : 'MOVIES',
                                                            style: AppTheme
                                                                .eyebrow
                                                                .copyWith(
                                                                    color: Colors
                                                                        .white60,
                                                                    fontSize:
                                                                        9))),
                                                    const Icon(
                                                        Icons
                                                            .chevron_right_rounded,
                                                        size: 20,
                                                        color: Colors.white70),
                                                  ]),
                                                  const Spacer(),
                                                  Text(genre.name,
                                                      maxLines: 2,
                                                      style: const TextStyle(
                                                          fontSize: 27,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: -0.7)),
                                                  const SizedBox(height: 8),
                                                  Text(genre.caption,
                                                      style: const TextStyle(
                                                          fontSize: 11,
                                                          color:
                                                              Colors.white70)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ))),
                            ));
                      }, childCount: _genres.length),
                    )),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 64)),
          const SliverToBoxAdapter(child: WatermarkFooter()),
          SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.bottomInset(context))),
        ],
      );
}
