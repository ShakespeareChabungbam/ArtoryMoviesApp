import 'package:artory_movies/models/streaming_server.dart';
import 'package:artory_movies/models/tmdb_movie.dart';
import 'package:artory_movies/screens/category_screen.dart';
import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/carousel.dart';
import 'package:artory_movies/widgets/cinematic_ui.dart';
import 'package:artory_movies/widgets/editorial_feature.dart';
import 'package:artory_movies/widgets/editorial_motion.dart';
import 'package:artory_movies/widgets/movie_card.dart';
import 'package:artory_movies/widgets/server_picker.dart';
import 'package:artory_movies/widgets/watermark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('BarlowCondensed')
      ..addFont(rootBundle.load('assets/fonts/BarlowCondensed-ExtraBold.ttf'));
    await font.load();
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1366, 900)
  ]) {
    for (final textScale in [1.0, 1.5]) {
      testWidgets(
          'cinematic feature fits and remains usable at $size with text scale $textScale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var played = false;
        var next = false;
        var details = false;
        final movie = TmdbMovie(
            id: 550,
            title: 'Everything Everywhere All at Once',
            voteAverage: 8.1,
            overview:
                'An ordinary life opens into an extraordinary adventure across different worlds.');
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(textScale),
                disableAnimations: true),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: Column(children: [
              EditorialFeature(
                  movie: movie,
                  index: 0,
                  count: 5,
                  onPrevious: () {},
                  onNext: () => next = true,
                  onPlay: () => played = true,
                  onDetails: () => details = true),
            ]))),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play'));
        expect(played, isTrue);
        await tester.ensureVisible(find.text('More info'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('More info'));
        expect(details, isTrue);
        await tester.ensureVisible(find.byTooltip('Next featured title'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Next featured title'));
        expect(next, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('server picker scrolls to and selects the last server at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int? selected;
      final lastIndex = StreamingServer.all.length - 1;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body: Builder(
                builder: (context) => Center(
                        child: TextButton(
                      child: const Text('Open servers'),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        builder: (context) => ServerPicker(
                            selectedIndex: 0,
                            onSelected: (index) => selected = index),
                      ),
                    )))),
      ));
      await tester.tap(find.text('Open servers'));
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
              of: find.byKey(const ValueKey('server-picker-scroll')),
              matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
          find.byKey(ValueKey('server-option-$lastIndex')), 180,
          scrollable: scrollable);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('server-option-$lastIndex')));
      await tester.pumpAndSettle();
      expect(selected, lastIndex);
      expect(tester.takeException(), isNull);
    });

    testWidgets('poster grid and developer credit fit at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final movies = List.generate(
          8,
          (index) => TmdbMovie(
              id: index,
              title: 'A longer title for a movie $index',
              voteAverage: 8.1,
              overview: 'A story.',
              isTvShow: index.isEven));
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body: CustomScrollView(slivers: [
          MovieGridSliver(movies: movies),
          const SliverToBoxAdapter(child: WatermarkFooter()),
        ])),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Shakespeare Chabungbam'), 300);
      expect(find.text('DEVELOPER'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('developer credit opens the illustrated creator profile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: const Scaffold(
          body: Align(
              alignment: Alignment.topRight,
              child: Padding(
                  padding: EdgeInsets.all(12),
                  child: DeveloperCreditButton()))),
    ));
    await tester.tap(
        find.byWidgetPredicate((widget) => widget is DeveloperCreditButton));
    await tester.pumpAndSettle();
    expect(find.text('BEHIND THE SCREENS'), findsOneWidget);
    expect(find.text('Shakespeare Chabungbam'), findsOneWidget);
    expect(find.text('Made for the love of movies.'), findsOneWidget);
    await tester.tap(find.text('Back to the movies'));
    await tester.pumpAndSettle();
    expect(find.text('BEHIND THE SCREENS'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explore cards fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark, home: const Scaffold(body: CategoryScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Explore'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('interaction animations respect reduced motion', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Center(
          child: CinematicPressable(onTap: () {}, child: const Text('Play'))),
    )));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
        Duration.zero);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('carousel arrows work with reduced motion enabled',
      (tester) async {
    const size = Size(1366, 900);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: MediaQuery(
        data: const MediaQueryData(size: size, disableAnimations: true),
        child: Scaffold(
          body: Carousel(
            title: 'Trending Now',
            movies: List.generate(
                12,
                (index) => TmdbMovie(
                    id: index,
                    title: 'A story $index',
                    voteAverage: 8.1,
                    overview: 'A story.')),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    await tester.tap(find.byTooltip('Scroll right'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scrollable.position.pixels, greaterThan(0));
    await tester.tap(find.byTooltip('Scroll left'));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'content in a horizontal list reveals after its parent scrolls into view',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
              controller: controller,
              child: Column(children: [
                const SizedBox(height: 800),
                SizedBox(
                    height: 160,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: const [
                        SizedBox(
                            width: 280,
                            child: EditorialReveal(
                                child: Text('A story worth finding')))
                      ],
                    )),
                const SizedBox(height: 600),
              ])),
        )));
    await tester.pumpAndSettle();
    final opacity = find.descendant(
        of: find.byType(EditorialReveal), matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity).opacity, 0);
    controller.jumpTo(700);
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('moving type pauses when scrolled offscreen', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
              controller: controller,
              child: const Column(children: [
                KineticMarquee(),
                SizedBox(height: 1600),
              ])),
        )));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    controller.jumpTo(500);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('motion strip is static with reduced motion enabled',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: KineticMarquee()),
        )));
    await tester.pumpAndSettle();
    expect(find.text('GOOD STORIES. GREAT NIGHTS.'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
