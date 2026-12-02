import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'editorial_motion.dart';

/// The same folded A appears in the launcher, splash, navigation and footer.
/// Its paths are painted at the display's native resolution.
class ArtoryMark extends StatelessWidget {
  final double size;
  final double reveal;
  final bool tile;

  const ArtoryMark({
    super.key,
    this.size = 32,
    this.reveal = 1,
    this.tile = false,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _MarkPainter(reveal: reveal, tile: tile)),
        ),
      );
}

class _MarkPainter extends CustomPainter {
  final double reveal;
  final bool tile;

  const _MarkPainter({required this.reveal, required this.tile});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (tile) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(23)),
        Paint()..color = const Color(0xFF1C1C20),
      );
      canvas.translate(11, 11);
      canvas.scale(0.78);
    }
    final left = Path()
      ..moveTo(10, 85)
      ..lineTo(38, 15)
      ..lineTo(50, 15)
      ..lineTo(28, 85)
      ..close();
    final bridge = Path()
      ..moveTo(28, 59)
      ..lineTo(62, 59)
      ..lineTo(69, 74)
      ..lineTo(22, 74)
      ..close();
    final right = Path()
      ..moveTo(38, 15)
      ..lineTo(50, 15)
      ..lineTo(82, 85)
      ..lineTo(65, 85)
      ..close();
    final paths = [left, bridge, right];
    for (var i = 0; i < paths.length; i++) {
      final p = ((reveal - i * 0.12) / 0.76).clamp(0.0, 1.0);
      final path = paths[i];
      final colors = switch (i) {
        0 => const [Color(0xFFFF5964), Color(0xFFBE1026)],
        1 => const [Color(0xFFFF4554), Color(0xFF9D091B)],
        _ => const [Color(0xFFF52D40), Color(0xFF720611)],
      };
      canvas.drawPath(
        path.shift(const Offset(1.1, 1.5)),
        Paint()..color = const Color(0xFF470510).withValues(alpha: p * 0.75),
      );
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = colors.first.withValues(alpha: 0.65 * (1 - p)),
      );
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 100 * (1 - p), 100, 100 * p));
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ).createShader(const Rect.fromLTWH(0, 15, 100, 70)),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.reveal != reveal || oldDelegate.tile != tile;
}

enum ArtoryArtwork { atmosphere, orbit, ribbon, prism }

/// Lightweight procedural artwork: no downloaded animation or video assets.
class ArtoryVectorField extends StatelessWidget {
  final ArtoryArtwork artwork;
  final Color color;
  final double intensity;
  final bool animated;
  final double seed;

  const ArtoryVectorField({
    super.key,
    this.artwork = ArtoryArtwork.atmosphere,
    this.color = AppTheme.accent,
    this.intensity = 1,
    this.animated = true,
    this.seed = 0,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: VectorMotion(
              enabled: animated,
              builder: (context, phase, _) => CustomPaint(
                painter: _VectorPainter(
                  artwork: artwork,
                  phase: phase,
                  color: color,
                  intensity: intensity,
                  seed: seed,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
}

class _VectorPainter extends CustomPainter {
  final ArtoryArtwork artwork;
  final double phase;
  final Color color;
  final double intensity;
  final double seed;

  const _VectorPainter({
    required this.artwork,
    required this.phase,
    required this.color,
    required this.intensity,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final t = phase * math.pi * 2;
    switch (artwork) {
      case ArtoryArtwork.atmosphere:
        _atmosphere(canvas, size, t);
      case ArtoryArtwork.orbit:
        _orbits(canvas, size, t);
      case ArtoryArtwork.ribbon:
        _ribbons(canvas, size, t);
      case ArtoryArtwork.prism:
        _prism(canvas, size, t);
    }
    canvas.restore();
  }

  Paint _line(double alpha, {double width = 0.8, Color? tint}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = (tint ?? color).withValues(alpha: alpha * intensity);

  void _atmosphere(Canvas canvas, Size size, double t) {
    final radius = size.shortestSide * 0.9;
    for (var i = 0; i < 2; i++) {
      final center = Offset(
        size.width * (i == 0 ? 0.08 : 0.95) + math.sin(t + i * 2) * 35,
        size.height * (i == 0 ? 0.06 : 0.55) + math.cos(t + i * 2) * 25,
      );
      final tint = i == 0 ? color : const Color(0xFF4B5778);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [
            tint.withValues(alpha: 0.15 * intensity),
            tint.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
    // Fine diagonal threads catch the ambient light without a visible grid.
    for (var i = 0; i < 8; i++) {
      final path = Path()
        ..moveTo(size.width * 0.4 + i * 35, -80)
        ..cubicTo(size.width * 0.2, size.height * 0.3, size.width * 1.1,
            size.height * 0.6, size.width * 0.5 + i * 50, size.height + 80);
      canvas.drawPath(path, _line(0.024, tint: AppTheme.ink));
    }
  }

  void _orbits(Canvas canvas, Size size, double t) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.shortestSide * 0.36;
    for (var i = 0; i < 4; i++) {
      final rect = Rect.fromCenter(
        center: center,
        width: r * (2.0 + i * 0.35),
        height: r * (1.16 + i * 0.32),
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-0.45 + math.sin(t + seed) * 0.06);
      canvas.translate(-center.dx, -center.dy);
      canvas.drawOval(rect, _line(0.12, tint: AppTheme.ink));
      canvas.drawArc(rect, t + i * 1.5, 0.8, false, _line(0.85, width: 1.3));
      final node = Offset(center.dx + math.cos(t + i * 1.5) * rect.width / 2,
          center.dy + math.sin(t + i * 1.5) * rect.height / 2);
      canvas.drawCircle(node, i == 0 ? 2.8 : 1.6,
          Paint()..color = AppTheme.ink.withValues(alpha: 0.8 * intensity));
      canvas.restore();
    }
    canvas.drawCircle(center, r * 0.17, _line(0.3));
    canvas.drawLine(center - Offset(r * 0.25, 0), center + Offset(r * 0.25, 0),
        _line(0.22, tint: AppTheme.ink));
    canvas.drawLine(center - Offset(0, r * 0.25), center + Offset(0, r * 0.25),
        _line(0.22, tint: AppTheme.ink));
  }

  void _ribbons(Canvas canvas, Size size, double t) {
    for (var i = 0; i < 18; i++) {
      final u = i / 17;
      final drift = math.sin(t + u * math.pi + seed) * size.height * 0.08;
      final path = Path()
        ..moveTo(-size.width * 0.1, size.height * (0.2 + u * 0.5))
        ..cubicTo(
          size.width * 0.3,
          -size.height * 0.25 + drift + u * 14,
          size.width * 0.55,
          size.height * 1.2 + drift - u * 10,
          size.width * 1.12,
          size.height * (0.25 + u * 0.48),
        );
      canvas.drawPath(
          path, _line(i % 5 == 0 ? 0.56 : 0.16, width: i % 5 == 0 ? 1 : 0.65));
    }
  }

  void _prism(Canvas canvas, Size size, double t) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.39;
    for (var i = 0; i < 9; i++) {
      final turn = i * 0.065 + math.sin(t + seed) * 0.045;
      final scale = 1 - i * 0.065;
      final path = Path();
      for (var vertex = 0; vertex < 3; vertex++) {
        final angle = -math.pi / 2 + vertex * math.pi * 2 / 3 + turn;
        final point =
            center + Offset(math.cos(angle), math.sin(angle)) * radius * scale;
        if (vertex == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, _line(i == 0 ? 0.7 : 0.13 + i * 0.025));
    }
  }

  @override
  bool shouldRepaint(covariant _VectorPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.artwork != artwork ||
      oldDelegate.color != color ||
      oldDelegate.intensity != intensity ||
      oldDelegate.seed != seed;
}

/// Three-dimensional pointer depth; touch gestures stay available for scrolling.
class PointerDepth extends StatefulWidget {
  final Widget child;
  final double distance;

  const PointerDepth({super.key, required this.child, this.distance = 18});

  @override
  State<PointerDepth> createState() => _PointerDepthState();
}

class _PointerDepthState extends State<PointerDepth> {
  Offset _aim = Offset.zero;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return LayoutBuilder(
        builder: (context, constraints) => MouseRegion(
              onHover: (event) {
                final size = constraints.biggest;
                if (!size.isFinite || size.isEmpty) return;
                final aim = Offset(
                  (event.localPosition.dx / size.width - 0.5).clamp(-0.5, 0.5),
                  (event.localPosition.dy / size.height - 0.5).clamp(-0.5, 0.5),
                );
                if ((aim - _aim).distance > 0.012) setState(() => _aim = aim);
              },
              onExit: (_) => setState(() => _aim = Offset.zero),
              child: TweenAnimationBuilder<Offset>(
                tween: Tween(end: _aim),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                child: widget.child,
                builder: (context, aim, child) => Transform.translate(
                  offset: aim * -widget.distance,
                  child: Transform.scale(scale: 1.04, child: child),
                ),
              ),
            ));
  }
}
