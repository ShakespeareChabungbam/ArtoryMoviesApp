import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Decode web artwork from bytes so repeated posters can share the image cache
/// safely across shelves and inactive tabs. Native platforms retain disk caching.
class ArtworkImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final Alignment alignment;
  final int? memCacheWidth;
  final Duration fadeInDuration;
  final Widget Function(BuildContext, String)? placeholder;
  final Widget Function(BuildContext, String, dynamic)? errorWidget;

  const ArtworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.memCacheWidth,
    this.fadeInDuration = const Duration(milliseconds: 250),
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: fit,
        alignment: alignment,
        memCacheWidth: memCacheWidth,
        fadeInDuration: fadeInDuration,
        placeholder: placeholder,
        errorWidget: errorWidget,
      );
    }
    return Image.network(
      imageUrl,
      fit: fit,
      alignment: alignment,
      cacheWidth: memCacheWidth,
      frameBuilder: (context, child, frame, synchronous) {
        if (synchronous) return child;
        return Stack(fit: StackFit.expand, children: [
          if (frame == null)
            placeholder?.call(context, imageUrl) ??
                const ColoredBox(color: AppTheme.surface),
          AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: fadeInDuration,
            child: child,
          ),
        ]);
      },
      errorBuilder: (context, error, stackTrace) =>
          errorWidget?.call(context, imageUrl, error) ??
          const ColoredBox(
              color: AppTheme.surface,
              child: Center(
                  child:
                      Icon(Icons.landscape_outlined, color: AppTheme.muted))),
    );
  }
}
