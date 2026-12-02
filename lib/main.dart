import 'dart:ui' show ImageFilter;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/category_screen.dart';
import 'screens/home_screen.dart';
import 'screens/live_tv_screen.dart';
import 'screens/my_list_screen.dart';
import 'screens/search_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_graphics.dart';
import 'widgets/cinematic_ui.dart';
import 'widgets/watermark.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppTheme.background,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const ProviderScope(child: ArtoryMoviesApp()));
}

class ArtoryMoviesApp extends StatelessWidget {
  const ArtoryMoviesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Artory Movies',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: const SplashScreen(),
      );
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final Set<int> _openedTabs = {0};
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(onSearch: () => _onTap(1)),
      const SearchScreen(),
      const CategoryScreen(),
      const MyListScreen(),
      const LiveTvScreen(),
    ];
    _initAudioSession();
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (error) {
      debugPrint('Failed to configure AudioSession: $error');
    }
  }

  void _onTap(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      _openedTabs.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 800 &&
        MediaQuery.sizeOf(context).width /
                MediaQuery.textScalerOf(context).scale(1) >=
            700;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(
            child: ArtoryVectorField(intensity: 0.24, animated: false)),
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    constraints: BoxConstraints(minHeight: desktop ? 72 : 64),
                    padding: EdgeInsets.symmetric(
                        horizontal: AppTheme.gutter(context)),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xE6101014), Color(0xC9101014)],
                      ),
                      border: Border(
                          bottom: BorderSide(
                              color: Colors.white.withValues(alpha: 0.09))),
                    ),
                    child: Row(
                      children: [
                        Flexible(
                          flex: desktop ? 0 : 1,
                          fit: desktop ? FlexFit.loose : FlexFit.tight,
                          child: CinematicPressable(
                              label: 'Artory home',
                              onTap: () => _onTap(0),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: ArtoryWordmark(),
                              )),
                        ),
                        if (desktop) ...[
                          const SizedBox(width: 32),
                          Expanded(
                              child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 460),
                                    child: _ArtoryNavigation(
                                        currentIndex: _currentIndex,
                                        onTap: _onTap,
                                        desktop: true),
                                  ))),
                        ],
                        IconButton(
                            tooltip: 'Find a title',
                            onPressed: () => _onTap(1),
                            icon: const Icon(Icons.search_rounded, size: 25)),
                        const SizedBox(width: 8),
                        const DeveloperCreditButton(),
                        const SizedBox(width: 8),
                        CinematicPressable(
                          label: 'Open My List',
                          onTap: () => _onTap(3),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                                color: AppTheme.highlight,
                                borderRadius: BorderRadius.circular(5)),
                            child: const Icon(Icons.bookmark_outline_rounded,
                                color: AppTheme.ink, size: 21),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: List.generate(
                    _screens.length,
                    (index) => TickerMode(
                      enabled: index == _currentIndex,
                      child: AnimatedSlide(
                        offset: index == _currentIndex
                            ? Offset.zero
                            : const Offset(0, 0.018),
                        duration: AppTheme.motion(context, 440),
                        curve: AppTheme.curve,
                        child: AnimatedOpacity(
                          opacity: index == _currentIndex ? 1 : 0,
                          duration: AppTheme.motion(context, 300),
                          child: !_openedTabs.contains(index)
                              ? const SizedBox.shrink()
                              : _screens[index],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ]),
      extendBody: !desktop,
      bottomNavigationBar: desktop
          ? null
          : ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF101010).withValues(alpha: 0.62),
                        const Color(0xFF101010).withValues(alpha: 0.86),
                      ],
                    ),
                    border: Border(
                        top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08))),
                  ),
                  child: SafeArea(
                    top: false,
                    child: _ArtoryNavigation(
                        currentIndex: _currentIndex, onTap: _onTap),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ArtoryNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool desktop;

  const _ArtoryNavigation(
      {required this.currentIndex, required this.onTap, this.desktop = false});

  static const _items = [
    (icon: Icons.home_outlined, active: Icons.home_rounded, label: 'Home'),
    (icon: Icons.search_rounded, active: Icons.search_rounded, label: 'Search'),
    (
      icon: Icons.grid_view_outlined,
      active: Icons.grid_view_rounded,
      label: 'Browse'
    ),
    (
      icon: Icons.bookmark_border_rounded,
      active: Icons.bookmark_rounded,
      label: 'My List'
    ),
    (
      icon: Icons.live_tv_outlined,
      active: Icons.live_tv_rounded,
      label: 'Live TV'
    ),
  ];

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth / _items.length;
        return Stack(
          children: [
            Positioned.fill(
                child: Align(
              alignment: Alignment.bottomLeft,
              child: Stack(children: [
                if (!desktop)
                  AnimatedPositioned(
                    duration: AppTheme.motion(context, 440),
                    curve: Curves.easeOutCubic,
                    left: currentIndex * width + (width - 56) / 2,
                    top: 6,
                    width: 56,
                    height: 32,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: RadialGradient(colors: [
                          AppTheme.accent.withValues(alpha: 0.28),
                          AppTheme.accent.withValues(alpha: 0),
                        ]),
                      ),
                    ),
                  ),
                AnimatedPositioned(
                  duration: AppTheme.motion(context, 440),
                  curve: Curves.easeOutCubic,
                  left: currentIndex * width + (width - 20) / 2,
                  bottom: desktop ? 8 : 3,
                  width: 20,
                  height: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.accent,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                            color: AppTheme.accent.withValues(alpha: 0.9),
                            blurRadius: 10,
                            spreadRadius: 1),
                      ],
                    ),
                  ),
                ),
              ]),
            )),
            Row(
              children: List.generate(_items.length, (index) {
                final selected = index == currentIndex;
                final item = _items[index];
                return Expanded(
                  child: Semantics(
                    selected: selected,
                    child: CinematicPressable(
                      onTap: () => onTap(index),
                      label: item.label,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: desktop ? 26 : 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!desktop) ...[
                              AnimatedSwitcher(
                                duration: AppTheme.motion(context, 260),
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                        scale:
                                            Tween<double>(begin: 0.75, end: 1)
                                                .animate(animation),
                                        child: FadeTransition(
                                            opacity: animation, child: child)),
                                child: Icon(selected ? item.active : item.icon,
                                    key: ValueKey(selected),
                                    color: selected
                                        ? AppTheme.ink
                                        : AppTheme.muted,
                                    size: 22),
                              ),
                              const SizedBox(height: 5),
                            ],
                            Text(item.label,
                                maxLines: 1,
                                style: TextStyle(
                                  color:
                                      selected ? AppTheme.ink : AppTheme.muted,
                                  fontSize: desktop ? 13 : 10,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      });
}
