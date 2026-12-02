import 'dart:ui';

import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/player_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late PlayerChromeController controller;

  setUp(() => controller = PlayerChromeController());
  tearDown(() => controller.dispose());

  double opacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
          find.byKey(const ValueKey('player-controls-opacity')))
      .opacity;

  Future<void> mount(WidgetTester tester,
      {bool pinned = false,
      bool fullscreen = false,
      bool reducedMotion = false,
      Size size = const Size(844, 390),
      double textScale = 1,
      Widget? video,
      VoidCallback? onBack,
      VoidCallback? onServers}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reducedMotion),
        child: Scaffold(
          body: PlayerChrome(
            controller: controller,
            title: 'Everything Everywhere All at Once',
            subtitle: 'Season 12 · Episode 24',
            serverName: 'Screenfetch',
            onBack: onBack ?? () {},
            onServers: onServers ?? () {},
            fullscreen: fullscreen,
            pinned: pinned,
            child: video ??
                const ColoredBox(
                    key: ValueKey('test-video'), color: Colors.black),
          ),
        ),
      ),
    ));
  }

  testWidgets('toolbar hides after five seconds without resizing the video',
      (tester) async {
    await mount(tester);
    final videoRect = tester.getRect(find.byKey(const ValueKey('test-video')));
    expect(opacity(tester), 1);
    await tester.pump(const Duration(milliseconds: 4999));
    expect(opacity(tester), 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 240));
    expect(tester.getRect(find.byKey(const ValueKey('test-video'))), videoRect);
    expect(
        tester
            .widget<IgnorePointer>(
                find.byKey(const ValueKey('player-controls-hit-target')))
            .ignoring,
        isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mouse movement reveals controls and restarts the idle timer',
      (tester) async {
    await mount(tester);
    await tester.pump(const Duration(seconds: 6));
    expect(opacity(tester), 0);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 300));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(const Offset(420, 300));
    await tester.pump();
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 4));
    await mouse.moveTo(const Offset(440, 300));
    await tester.pump(const Duration(seconds: 4));
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), 0);
  });

  testWidgets('revealing controls does not consume taps on the video',
      (tester) async {
    var taps = 0;
    await mount(tester,
        video: GestureDetector(
            onTap: () => taps++,
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Colors.black)));
    await tester.pump(const Duration(seconds: 6));
    expect(opacity(tester), 0);
    await tester.tapAt(const Offset(420, 300));
    await tester.pump();
    expect(taps, 1);
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 4));
    expect(opacity(tester), 1);
    await tester.tapAt(const Offset(440, 300));
    await tester.pump();
    expect(taps, 2);
    await tester.pump(const Duration(seconds: 4));
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('native player activity reveals controls without rebuilding video',
      (tester) async {
    var builds = 0;
    await mount(tester, video: Builder(builder: (context) {
      builds++;
      return const ColoredBox(color: Colors.black);
    }));
    expect(builds, 1);
    await tester.pump(const Duration(seconds: 6));
    controller.reveal();
    await tester.pump();
    expect(opacity(tester), 1);
    expect(builds, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 0);
    expect(builds, 1);
  });

  testWidgets('server selection and recovery can keep controls visible',
      (tester) async {
    await mount(tester, pinned: true);
    await tester.pump(const Duration(seconds: 10));
    expect(opacity(tester), 1);
    await mount(tester);
    await tester.pump(const Duration(seconds: 4));
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(tester), 0);
  });

  testWidgets('native fullscreen hides controls and exit reveals them',
      (tester) async {
    await mount(tester, fullscreen: true);
    controller.reveal();
    await tester.pump(const Duration(seconds: 6));
    expect(opacity(tester), 0);
    await mount(tester);
    expect(opacity(tester), 1);
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 0);
  });

  testWidgets('controls remain visible while hovered and their buttons work',
      (tester) async {
    var back = false;
    var servers = false;
    await mount(tester,
        onBack: () => back = true, onServers: () => servers = true);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byTooltip('Back to browsing')));
    await tester.pump(const Duration(seconds: 10));
    expect(opacity(tester), 1);
    await tester.tap(find.byTooltip('Back to browsing'));
    await tester.tap(find.byTooltip('Choose server · Screenfetch'));
    expect(back, isTrue);
    expect(servers, isTrue);
    await mouse.moveTo(const Offset(420, 300));
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard focus keeps playback controls reachable', (tester) async {
    await mount(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(opacity(tester), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('controls respect reduced motion', (tester) async {
    await mount(tester, reducedMotion: true);
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(tester), 0);
    expect(
        tester
            .widget<AnimatedOpacity>(
                find.byKey(const ValueKey('player-controls-opacity')))
            .duration,
        Duration.zero);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1366, 900),
  ]) {
    testWidgets('glass toolbar fits $size with enlarged text', (tester) async {
      await mount(tester, size: size, textScale: 1.5);
      expect(find.byTooltip('Back to browsing').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Choose server · Screenfetch').hitTestable(),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
