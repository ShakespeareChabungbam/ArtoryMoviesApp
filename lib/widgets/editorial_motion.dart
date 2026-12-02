import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

bool _isInViewport(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return false;
  final bounds = box.localToGlobal(Offset.zero) & box.size;
  final viewport = Offset.zero & MediaQuery.sizeOf(context);
  return bounds.overlaps(viewport);
}

/// A shared lifecycle for decorative vector loops. Hidden tabs, covered routes,
/// offscreen artwork and background apps do not keep requesting frames.
class VectorMotion extends StatefulWidget {
  final Widget Function(BuildContext, double, Widget?) builder;
  final Widget? child;
  final bool enabled;

  const VectorMotion(
      {super.key, required this.builder, this.child, this.enabled = true});

  @override
  State<VectorMotion> createState() => _VectorMotionState();
}

class _VectorMotionState extends State<VectorMotion>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 24));
  final List<ScrollPosition> _positions = [];
  bool _active = false;
  bool _reduce = false;
  bool _foreground = true;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final position in _positions) {
      position.removeListener(_schedule);
    }
    _positions.clear();
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        _positions.add((element.state as ScrollableState).position);
      }
      return true;
    });
    for (final position in _positions) {
      position.addListener(_schedule);
    }
    _active = TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    _reduce = MediaQuery.disableAnimationsOf(context);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant VectorMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _schedule();
  }

  void _schedule() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _update();
    });
  }

  void _update() {
    if (!mounted) return;
    final animate = widget.enabled &&
        !_reduce &&
        _active &&
        _foreground &&
        _isInViewport(context);
    if (animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!animate) {
      _controller.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _update();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final position in _positions) {
      position.removeListener(_schedule);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) =>
            widget.builder(context, _controller.value, child),
      );
}

/// Starts once content enters the viewport, including items on inactive tabs.
class EditorialReveal extends StatefulWidget {
  final Widget child;
  final int delay;

  const EditorialReveal({super.key, required this.child, this.delay = 0});

  @override
  State<EditorialReveal> createState() => _EditorialRevealState();
}

class _EditorialRevealState extends State<EditorialReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  final List<ScrollPosition> _positions = [];
  bool _active = true;
  bool _revealed = false;
  bool _checkScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: Duration(milliseconds: 700 + widget.delay));
    _animation = CurvedAnimation(
        parent: _controller,
        curve: Interval(widget.delay / (700 + widget.delay), 1,
            curve: Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final position in _positions) {
      position.removeListener(_scheduleReveal);
    }
    _positions.clear();
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        _positions.add((element.state as ScrollableState).position);
      }
      return true;
    });
    for (final position in _positions) {
      position.addListener(_scheduleReveal);
    }
    _active = TickerMode.valuesOf(context).enabled;
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealed = true;
      _controller.value = 1;
    } else {
      _scheduleReveal();
    }
  }

  void _scheduleReveal() {
    if (!mounted || _revealed || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _reveal();
    });
  }

  void _reveal() {
    if (!mounted || _revealed || !_active || !_isInViewport(context)) return;
    _revealed = true;
    _controller.forward();
  }

  @override
  void dispose() {
    for (final position in _positions) {
      position.removeListener(_scheduleReveal);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _animation,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _animation.value,
          child: Transform.translate(
            offset: Offset(0, 28 * (1 - _animation.value)),
            child: child,
          ),
        ),
      );
}

class ArtworkMotion extends StatefulWidget {
  final Widget child;

  const ArtworkMotion({super.key, required this.child});

  @override
  State<ArtworkMotion> createState() => _ArtworkMotionState();
}

class _ArtworkMotionState extends State<ArtworkMotion> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedScale(
          scale:
              _hovered && !MediaQuery.disableAnimationsOf(context) ? 1.055 : 1,
          duration: AppTheme.motion(context, 800),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      );
}

/// Tilts a poster in 3D toward the pointer and moves a soft light across it.
/// Works on hover (mouse) and press (touch). A touch that turns into a scroll
/// releases the tilt so lists keep feeling steady.
class PosterTilt extends StatefulWidget {
  final Widget child;
  final BorderRadius borderRadius;

  const PosterTilt({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(4)),
  });

  @override
  State<PosterTilt> createState() => _PosterTiltState();
}

class _PosterTiltState extends State<PosterTilt> {
  static const _maxAngle = 0.14;
  Offset? _point;
  Offset? _touchStart;

  void _aim(Offset local, Size size) {
    if (size.isEmpty) return;
    setState(() => _point = Offset(
          ((local.dx / size.width) * 2 - 1).clamp(-1.0, 1.0),
          ((local.dy / size.height) * 2 - 1).clamp(-1.0, 1.0),
        ));
  }

  void _release() {
    _touchStart = null;
    if (_point != null) setState(() => _point = null);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      return MouseRegion(
        onHover: (event) => _aim(event.localPosition, size),
        onExit: (_) => _release(),
        child: Listener(
          onPointerDown: (event) {
            if (event.kind == PointerDeviceKind.mouse) return;
            _touchStart = event.localPosition;
            _aim(event.localPosition, size);
          },
          onPointerMove: (event) {
            final start = _touchStart;
            if (start == null) return;
            if ((event.localPosition - start).distance > 10) _release();
          },
          onPointerUp: (event) {
            if (event.kind != PointerDeviceKind.mouse) _release();
          },
          onPointerCancel: (_) => _release(),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _point == null ? 0.0 : 1.0),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            builder: (context, strength, child) =>
                TweenAnimationBuilder<Offset>(
              tween: Tween(end: _point ?? Offset.zero),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: child,
              builder: (context, aim, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateX(aim.dy * _maxAngle * strength)
                  ..rotateY(-aim.dx * _maxAngle * strength),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: widget.borderRadius,
                    boxShadow: strength == 0
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: 0.6 * strength),
                              blurRadius: 26 * strength,
                              offset: Offset(-aim.dx * 8, 14 * strength),
                            ),
                          ],
                  ),
                  child: ClipRRect(
                    borderRadius: widget.borderRadius,
                    child: Stack(fit: StackFit.expand, children: [
                      child!,
                      if (strength > 0)
                        IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(aim.dx, aim.dy),
                                radius: 1.1,
                                colors: [
                                  Colors.white
                                      .withValues(alpha: 0.28 * strength),
                                  Colors.white
                                      .withValues(alpha: 0.06 * strength),
                                  Colors.transparent,
                                ],
                                stops: const [0, 0.35, 1],
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
            child: widget.child,
          ),
        ),
      );
    });
  }
}

/// Repeating text band; pauses offscreen, in background, and on other tabs.
class KineticMarquee extends StatefulWidget {
  const KineticMarquee({super.key});

  @override
  State<KineticMarquee> createState() => _KineticMarqueeState();
}

class _KineticMarqueeState extends State<KineticMarquee>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  ScrollPosition? _position;
  bool _reduceMotion = false;
  bool _active = true;
  bool _foreground = true;
  bool _checkScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 24));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_schedulePlayback);
      _position = position;
      _position?.addListener(_schedulePlayback);
    }
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _active = TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    _schedulePlayback();
  }

  void _schedulePlayback() {
    if (!mounted || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _updatePlayback();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _updatePlayback();
  }

  void _updatePlayback() {
    if (!mounted) return;
    final animate =
        !_reduceMotion && _active && _foreground && _isInViewport(context);
    if (animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!animate) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position?.removeListener(_schedulePlayback);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.display(40);
    if (_reduceMotion) {
      return Container(
          height: 82,
          color: AppTheme.highlight,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('GOOD STORIES. GREAT NIGHTS.', style: style)));
    }
    const text = 'GOOD STORIES.   /   GREAT NIGHTS.   /   PRESS PLAY.   /   ';
    final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context))
      ..layout();
    final textWidth = painter.width;
    painter.dispose();
    return Semantics(
      label: 'Good stories. Great nights. Press play.',
      child: ExcludeSemantics(
          child: Container(
        height: 82,
        color: AppTheme.highlight,
        alignment: Alignment.centerLeft,
        child: ClipRect(
            child: LayoutBuilder(
                builder: (context, constraints) => AnimatedBuilder(
                      animation: _controller,
                      child: OverflowBox(
                        alignment: Alignment.centerLeft,
                        maxWidth: double.infinity,
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              (constraints.maxWidth / textWidth).ceil() + 2,
                              (_) => SizedBox(
                                  width: textWidth,
                                  child: Text(text,
                                      style: style,
                                      textDirection: TextDirection.ltr,
                                      maxLines: 1,
                                      softWrap: false)),
                            )),
                      ),
                      builder: (context, child) => Transform.translate(
                          offset: Offset(-textWidth * _controller.value, 0),
                          child: child),
                    ))),
      )),
    );
  }
}
