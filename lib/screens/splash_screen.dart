import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../services/splash_chime.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_graphics.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  final _chime = SplashChime();
  Timer? _timer;
  bool _started = false;
  bool _leaving = false;
  bool _soundEnabled = true;
  SharedPreferences? _preferences;

  static const _soundKey = 'artory_launch_sound';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
    if (!reduce) unawaited(_playIntroduction());
    _timer = Timer(Duration(milliseconds: reduce ? 200 : 2600), _continue);
  }

  Future<void> _playIntroduction() async {
    try {
      _preferences = await SharedPreferences.getInstance();
      if (!mounted || _leaving) return;
      setState(() => _soundEnabled = _preferences!.getBool(_soundKey) ?? true);
    } catch (_) {
      // Preference storage is optional; startup must stay available.
    }
    if (!mounted || _leaving || !_soundEnabled) return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted || _leaving || !_soundEnabled) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    await _chime.play();
  }

  void _toggleSound() {
    setState(() => _soundEnabled = !_soundEnabled);
    if (!_soundEnabled) unawaited(_chime.dispose());
    unawaited(() async {
      try {
        final preferences =
            _preferences ?? await SharedPreferences.getInstance();
        await preferences.setBool(_soundKey, _soundEnabled);
      } catch (_) {
        // A storage failure must not interrupt the introduction.
      }
    }());
  }

  void _continue() {
    if (!mounted || _leaving) return;
    _leaving = true;
    _timer?.cancel();
    unawaited(_chime.dispose());
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: AppTheme.motion(context, 650),
      pageBuilder: (_, animation, secondaryAnimation) => const MainNavigation(),
      transitionsBuilder: (_, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_chime.dispose());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_chime.dispose());
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0B0C10),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const ArtoryVectorField(intensity: 1.5),
            Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740, maxHeight: 740),
              child: const ArtoryVectorField(
                  artwork: ArtoryArtwork.orbit, intensity: 0.65),
            )),
            SafeArea(
                child: Stack(children: [
              Positioned.fill(
                  child: LayoutBuilder(builder: (context, constraints) {
                final compact = constraints.maxHeight < 420;
                return Center(
                    child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 64, 32, 90),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final value = _controller.value;
                      final mark = Curves.easeOutCubic
                          .transform((value / 0.7).clamp(0.0, 1.0));
                      final text = Curves.easeOutCubic
                          .transform(((value - 0.28) / 0.5).clamp(0.0, 1.0));
                      return Column(mainAxisSize: MainAxisSize.min, children: [
                        Transform.scale(
                            scale: 0.84 + mark * 0.16,
                            child: ArtoryMark(
                                size: compact ? 88 : 142, reveal: mark)),
                        SizedBox(height: compact ? 14 : 28),
                        Opacity(
                            opacity: text,
                            child: Transform.translate(
                              offset: Offset(0, 18 * (1 - text)),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text('ARTORY',
                                            style: AppTheme.display(
                                                    compact ? 64 : 88,
                                                    color: AppTheme.accent)
                                                .copyWith(
                                                    letterSpacing: 8,
                                                    height: 1))),
                                    const SizedBox(height: 16),
                                    const Text('A WORLD OF STORIES.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: AppTheme.muted,
                                            fontSize: 10,
                                            letterSpacing: 3.5,
                                            height: 1.6)),
                                  ]),
                            )),
                      ]);
                    },
                  ),
                ));
              })),
              Positioned(
                  top: 14,
                  right: 18,
                  child: IconButton(
                    tooltip: _soundEnabled
                        ? 'Mute launch sound'
                        : 'Enable launch sound',
                    isSelected: _soundEnabled,
                    onPressed: _toggleSound,
                    icon: Icon(
                        _soundEnabled
                            ? Icons.volume_up_outlined
                            : Icons.volume_off_outlined,
                        color: AppTheme.muted,
                        size: 20),
                  )),
              Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        const Text('FILMS  /  SERIES  /  LIVE',
                            style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 9,
                                letterSpacing: 1.5)),
                        TextButton.icon(
                            onPressed: _continue,
                            style: TextButton.styleFrom(
                                foregroundColor: AppTheme.ink),
                            iconAlignment: IconAlignment.end,
                            label: const Text('Skip intro',
                                style: TextStyle(fontSize: 12)),
                            icon: const Icon(Icons.arrow_forward_rounded,
                                size: 16)),
                      ])),
            ])),
          ],
        ),
      );
}
