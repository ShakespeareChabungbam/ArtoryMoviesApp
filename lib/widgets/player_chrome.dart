import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../theme/app_theme.dart';
import 'cinematic_ui.dart';

/// Relays activity from the native WebView without rebuilding the player.
class PlayerChromeController extends ChangeNotifier {
  void reveal() => notifyListeners();
}

class PlayerChrome extends StatefulWidget {
  final Widget child;
  final PlayerChromeController controller;
  final String title;
  final String subtitle;
  final String serverName;
  final VoidCallback onBack;
  final VoidCallback onServers;
  final bool fullscreen;
  final bool pinned;

  const PlayerChrome({
    super.key,
    required this.child,
    required this.controller,
    required this.title,
    required this.subtitle,
    required this.serverName,
    required this.onBack,
    required this.onServers,
    this.fullscreen = false,
    this.pinned = false,
  });

  @override
  State<PlayerChrome> createState() => _PlayerChromeState();
}

class _PlayerChromeState extends State<PlayerChrome> {
  Timer? _hideTimer;
  bool _visible = true;
  bool _hoveringControls = false;
  bool _focusingControls = false;

  @override
  void initState() {
    super.initState();
    _visible = !widget.fullscreen;
    widget.controller.addListener(_reveal);
    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant PlayerChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_reveal);
      widget.controller.addListener(_reveal);
    }
    if (oldWidget.fullscreen != widget.fullscreen ||
        oldWidget.pinned != widget.pinned) {
      _visible = !widget.fullscreen;
      _scheduleHide();
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (widget.fullscreen ||
        widget.pinned ||
        _hoveringControls ||
        _focusingControls) {
      return;
    }
    _hideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  void _reveal() {
    if (!mounted || widget.fullscreen) return;
    if (!_visible) setState(() => _visible = true);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_reveal);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible && !widget.fullscreen;
    final inset = MediaQuery.sizeOf(context).width < 600 ? 12.0 : 24.0;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent) _reveal();
        return KeyEventResult.ignored;
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _reveal(),
        onPointerMove: (_) => _reveal(),
        onPointerSignal: (_) => _reveal(),
        child: MouseRegion(
          opaque: false,
          onHover: (_) => _reveal(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              Positioned(
                top: 12,
                left: inset,
                right: inset,
                child: SafeArea(
                  bottom: false,
                  child: IgnorePointer(
                    key: const ValueKey('player-controls-hit-target'),
                    ignoring: !visible,
                    child: ExcludeSemantics(
                      excluding: !visible,
                      child: ExcludeFocus(
                        excluding: !visible,
                        child: AnimatedSlide(
                          offset:
                              visible ? Offset.zero : const Offset(0, -0.15),
                          duration: AppTheme.motion(context, 240),
                          curve: AppTheme.curve,
                          child: AnimatedOpacity(
                            key: const ValueKey('player-controls-opacity'),
                            opacity: visible ? 1 : 0,
                            duration: AppTheme.motion(context, 240),
                            child: Focus(
                              canRequestFocus: false,
                              onFocusChange: (value) {
                                _focusingControls = value;
                                _reveal();
                              },
                              child: MouseRegion(
                                onEnter: (_) {
                                  _hoveringControls = true;
                                  _reveal();
                                },
                                onExit: (_) {
                                  _hoveringControls = false;
                                  _reveal();
                                },
                                child: PointerInterceptor(
                                  intercepting: visible,
                                  child: _GlassToolbar(
                                    title: widget.title,
                                    subtitle: widget.subtitle,
                                    serverName: widget.serverName,
                                    onBack: widget.onBack,
                                    onServers: widget.onServers,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (kIsWeb && !visible && !widget.fullscreen)
                Positioned(
                  top: 12,
                  right: inset,
                  child: SafeArea(
                    bottom: false,
                    child: PointerInterceptor(
                      child: IconButton.filledTonal(
                        tooltip: 'Show player controls',
                        onPressed: _reveal,
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xAA14141A),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.more_horiz_rounded),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassToolbar extends StatelessWidget {
  final String title;
  final String subtitle;
  final String serverName;
  final VoidCallback onBack;
  final VoidCallback onServers;

  const _GlassToolbar({
    required this.title,
    required this.subtitle,
    required this.serverName,
    required this.onBack,
    required this.onServers,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 28, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: _GlassBackground(
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0x2EFFFFFF)),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xC42B2D35), Color(0xB312141A)],
                ),
              ),
              child: LayoutBuilder(builder: (context, constraints) {
                final compact = constraints.maxWidth /
                        MediaQuery.textScalerOf(context).scale(1) <
                    460;
                return Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Back to browsing',
                      onPressed: onBack,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0x14FFFFFF),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 10)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: 'Choose server · $serverName',
                      child: CinematicPressable(
                        label: 'Choose server, $serverName',
                        onTap: onServers,
                        child: Container(
                          constraints:
                              const BoxConstraints(minWidth: 44, minHeight: 44),
                          padding: EdgeInsets.symmetric(
                              horizontal: compact ? 12 : 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0x14FFFFFF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x1FFFFFFF)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.dns_outlined,
                                  size: 18, color: Colors.white),
                              if (!compact) ...[
                                const SizedBox(width: 8),
                                Text(serverName,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500)),
                                const SizedBox(width: 8),
                                const Icon(Icons.keyboard_arrow_down_rounded,
                                    size: 18, color: Colors.white60),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      );
}

class _GlassBackground extends StatelessWidget {
  final Widget child;

  const _GlassBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    // AppKit material can blur the native video surface beneath the toolbar.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
      return Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: AppKitView(viewType: 'artory/player-glass'),
            ),
          ),
          child,
        ],
      );
    }
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: child,
    );
  }
}
