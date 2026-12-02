import 'package:flutter/material.dart';

import '../models/live_tv_channel.dart';
import '../theme/app_theme.dart';
import 'artwork_image.dart';
import 'cinematic_ui.dart';

class LiveTvChannelLogo extends StatelessWidget {
  final LiveTvChannel channel;
  final double size;

  const LiveTvChannelLogo({super.key, required this.channel, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final initials = channel.name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    final fallback = Center(
        child: Text(initials,
            style: AppTheme.display(size * 0.42, color: AppTheme.muted)));
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
          color: AppTheme.elevated, borderRadius: BorderRadius.circular(8)),
      child: channel.logoUrl == null
          ? fallback
          : ArtworkImage(
              imageUrl: channel.logoUrl!,
              fit: BoxFit.contain,
              placeholder: (_, __) => fallback,
              errorWidget: (_, __, ___) => fallback,
            ),
    );
  }
}

class LiveTvChannelCard extends StatelessWidget {
  final LiveTvChannel channel;
  final String countryName;
  final bool favorite;
  final bool playable;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;

  const LiveTvChannelCard({
    super.key,
    required this.channel,
    required this.countryName,
    required this.favorite,
    required this.playable,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CinematicPressable(
                label: '${playable ? 'Watch' : 'View'} ${channel.name}',
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        LiveTvChannelLogo(channel: channel, size: 56),
                        const Spacer(),
                        Icon(
                            playable
                                ? Icons.play_circle_fill_rounded
                                : Icons.info_outline_rounded,
                            color: playable ? AppTheme.ink : AppTheme.muted,
                            size: 30),
                      ]),
                      const SizedBox(height: 14),
                      Text(channel.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(countryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.muted)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
              child: Row(children: [
                Expanded(
                  child: Text(
                    playable
                        ? '●  LIVE STREAM'
                        : channel.hasStreams
                            ? 'APP PLAYBACK'
                            : 'NO PUBLIC STREAM',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: playable ? AppTheme.rating : AppTheme.muted),
                  ),
                ),
                IconButton(
                  tooltip: favorite ? 'Remove favorite' : 'Favorite channel',
                  onPressed: onFavorite,
                  icon: Icon(
                      favorite
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: favorite ? AppTheme.rating : AppTheme.muted,
                      size: 23),
                ),
              ]),
            ),
          ],
        ),
      );
}
