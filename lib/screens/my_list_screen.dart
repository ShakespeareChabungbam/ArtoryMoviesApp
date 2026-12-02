import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/my_list_provider.dart';
import '../providers/watch_history_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/continue_watching_carousel.dart';
import '../widgets/movie_card.dart';
import '../widgets/watermark.dart';

class MyListScreen extends ConsumerWidget {
  const MyListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movies = ref.watch(myListProvider);
    final history = ref.watch(watchHistoryProvider);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('my-list-scroll'),
        physics: const BouncingScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
              child: ScreenHeading(
                  title: 'My List',
                  subtitle: 'Keep a few good stories close.')),
          if (history.isNotEmpty)
            const SliverToBoxAdapter(child: ContinueWatchingCarousel()),
          if (movies.isNotEmpty) ...[
            SliverToBoxAdapter(
                child: SectionHeading(
                    title: 'Saved for later',
                    subtitle:
                        '${movies.length} ${movies.length == 1 ? 'title' : 'titles'} in your collection')),
            MovieGridSliver(movies: movies),
          ] else
            const SliverToBoxAdapter(
              child: CinematicEmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'Good stories are worth saving',
                message:
                    'Tap + on any movie or series to keep it here for your next night in.',
              ),
            ),
          const SliverToBoxAdapter(child: WatermarkFooter()),
          SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.bottomInset(context))),
        ],
      ),
    );
  }
}
