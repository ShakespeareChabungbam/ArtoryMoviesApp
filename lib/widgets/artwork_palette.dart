import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

/// Extracts one accent color per artwork URL from a small, downscaled copy.
/// Results are cached so the work runs once per image.
class ArtworkPalette {
  ArtworkPalette._();

  static const _maxEntries = 48;
  static final _cache = <String, Future<Color?>>{};

  static Future<Color?> of(String url) {
    if (url.isEmpty) return Future.value(null);
    final cached = _cache.remove(url);
    if (cached != null) return _cache[url] = cached;
    if (_cache.length >= _maxEntries) _cache.remove(_cache.keys.first);
    return _cache[url] = _extract(url);
  }

  static Future<Color?> _extract(String url) async {
    try {
      final ImageProvider source =
          kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);
      final palette = await PaletteGenerator.fromImageProvider(
        ResizeImage(source, width: 72),
        maximumColorCount: 12,
        timeout: const Duration(seconds: 8),
      );
      final color = palette.vibrantColor?.color ??
          palette.darkVibrantColor?.color ??
          palette.dominantColor?.color;
      if (color == null) return null;
      // Keep glows rich but not neon, so text on top stays readable.
      final hsl = HSLColor.fromColor(color);
      return hsl
          .withSaturation(hsl.saturation.clamp(0.35, 0.85))
          .withLightness(hsl.lightness.clamp(0.32, 0.52))
          .toColor();
    } catch (_) {
      return null;
    }
  }
}

/// Rebuilds with the artwork's accent color, fading smoothly between colors.
class ArtworkColorBuilder extends StatefulWidget {
  final String imageUrl;
  final Color fallback;
  final Widget Function(BuildContext context, Color color) builder;

  const ArtworkColorBuilder({
    super.key,
    required this.imageUrl,
    required this.builder,
    this.fallback = const Color(0xFF3A1D20),
  });

  @override
  State<ArtworkColorBuilder> createState() => _ArtworkColorBuilderState();
}

class _ArtworkColorBuilderState extends State<ArtworkColorBuilder> {
  Color? _color;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ArtworkColorBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.imageUrl;
    final color = await ArtworkPalette.of(url);
    if (!mounted || url != widget.imageUrl) return;
    setState(() => _color = color);
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: _color ?? widget.fallback),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, color, _) =>
            widget.builder(context, color ?? widget.fallback),
      );
}
