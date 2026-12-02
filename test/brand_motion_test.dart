import 'dart:typed_data';

import 'package:artory_movies/screens/splash_screen.dart';
import 'package:artory_movies/services/splash_chime.dart';
import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/artory_story_panel.dart';
import 'package:artory_movies/widgets/brand_graphics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('BarlowCondensed')
      ..addFont(rootBundle.load('assets/fonts/BarlowCondensed-ExtraBold.ttf'));
    await font.load();
  });

  test('launch chime is short PCM audio with a quiet, click-free envelope', () {
    final audio = createSplashChime();
    final data = ByteData.sublistView(audio);
    expect(String.fromCharCodes(audio.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(audio.sublist(8, 16)), 'WAVEfmt ');
    expect(data.getUint32(4, Endian.little), audio.length - 8);
    expect(data.getUint16(22, Endian.little), 1);
    expect(data.getUint32(24, Endian.little), 22050);
    expect(data.getUint16(34, Endian.little), 16);
    expect(data.getUint32(40, Endian.little), audio.length - 44);
    final samples = (audio.length - 44) ~/ 2;
    expect(samples / 22050, closeTo(0.95, 0.001));
    var peak = 0;
    for (var i = 0; i < samples; i++) {
      final sample = data.getInt16(44 + i * 2, Endian.little).abs();
      if (sample > peak) peak = sample;
    }
    expect(peak, greaterThan(100));
    expect(peak, lessThan(10000));
    expect(data.getInt16(44, Endian.little), 0);
    expect(data.getInt16(audio.length - 2, Endian.little).abs(), lessThan(2));
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1366, 900),
  ]) {
    testWidgets('vector splash fits $size at large text and remembers mute',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'artory_launch_sound': false});
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: MediaQueryData(
              size: size, textScaler: const TextScaler.linear(2)),
          child: const SplashScreen(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 1800));
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Enable launch sound'), findsOneWidget);
      await tester.tap(find.byTooltip('Enable launch sound'));
      await tester.pump();
      expect(
          (await SharedPreferences.getInstance())
              .getBool('artory_launch_sound'),
          isTrue);
      await tester.tap(find.byTooltip('Mute launch sound'));
      await tester.pump();
      expect(
          (await SharedPreferences.getInstance())
              .getBool('artory_launch_sound'),
          isFalse);
      expect(find.text('Skip intro'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('vector story panel fits $size at large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var discovered = false;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(2),
              disableAnimations: true),
          child: Scaffold(
              body: SingleChildScrollView(
            child: ArtoryStoryPanel(onDiscover: () => discovered = true),
          )),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Find your next story'));
      await tester.tap(find.text('Find your next story'));
      expect(discovered, isTrue);
    });
  }

  testWidgets(
      'vector loops pause offscreen, in background, and for reduced motion',
      (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Future<void> build({bool reduce = false, bool active = true}) =>
        tester.pumpWidget(MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(
              size: const Size(800, 600), disableAnimations: reduce),
          child: Scaffold(
              body: TickerMode(
            enabled: active,
            child: SingleChildScrollView(
                controller: scroll,
                child: const Column(
                  children: [
                    SizedBox(
                        height: 240,
                        child: ArtoryVectorField(artwork: ArtoryArtwork.orbit)),
                    SizedBox(height: 1800),
                  ],
                )),
          )),
        )));
    await build();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    scroll.jumpTo(700);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    scroll.jumpTo(0);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await build(active: false);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await build(reduce: true);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
