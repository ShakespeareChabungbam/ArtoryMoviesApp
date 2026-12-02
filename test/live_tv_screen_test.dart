import 'package:artory_movies/models/live_tv_channel.dart';
import 'package:artory_movies/providers/live_tv_provider.dart';
import 'package:artory_movies/screens/live_tv_screen.dart';
import 'package:artory_movies/theme/app_theme.dart';
import 'package:artory_movies/widgets/cinematic_ui.dart';
import 'package:artory_movies/widgets/live_tv_channel_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _catalog = LiveTvCatalog(
  channels: const [
    LiveTvChannel(
        id: 'HBO.us',
        name: 'HBO',
        country: 'US',
        categories: ['movies'],
        website: 'https://example.org'),
    LiveTvChannel(
        id: 'Nature.in',
        name: 'Nature Channel',
        country: 'IN',
        categories: ['documentary'],
        streams: [LiveTvStream(url: 'https://example.org/live.m3u8')]),
    LiveTvChannel(
        id: 'News.us',
        name: 'World News',
        country: 'US',
        categories: ['news'],
        streams: [LiveTvStream(url: 'https://example.org/news.m3u8')]),
    LiveTvChannel(
        id: 'Pogo.in', name: 'Pogo', country: 'IN', categories: ['kids']),
  ],
  countries: const {'IN': 'India', 'US': 'United States'},
  categories: const {'documentary': 'Documentary', 'news': 'News'},
  updatedAt: DateTime(2026, 12, 1),
);

class _TestCatalog extends LiveTvCatalogNotifier {
  @override
  Future<LiveTvCatalog> build() async => _catalog;
}

Finder _liveTvScrollable() => find
    .descendant(
        of: find.byKey(const PageStorageKey('live-tv-scroll')),
        matching: find.byWidgetPredicate((widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down))
    .first;

Future<void> _revealLiveTvItem(WidgetTester tester, Finder finder) async {
  final rect = tester.getRect(finder);
  final screenHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final verticalDelta = rect.bottom > screenHeight
      ? -(rect.bottom - screenHeight + 24)
      : rect.top < 0
          ? -rect.top + 24
          : 0.0;
  if (verticalDelta == 0) return;
  await tester.drag(_liveTvScrollable(), Offset(0, verticalDelta));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1366, 900),
  ]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets(
          'channel discovery and availability work at $size scale $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(ProviderScope(
          overrides: [
            liveTvCatalogProvider.overrideWith(_TestCatalog.new),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: TextScaler.linear(scale)),
              child: const Scaffold(body: LiveTvScreen()),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await _revealLiveTvItem(tester, find.text('More filters'));
        await tester.tap(find.text('More filters'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Nature');
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.byType(LiveTvChannelCard), 180,
            scrollable: _liveTvScrollable());
        await tester.pumpAndSettle();
        expect(find.text('Nature Channel'), findsOneWidget);
        expect(find.text('World News'), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Favorite channel'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Remove favorite'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final hbo = find.widgetWithText(FilterPill, 'HBO');
        await tester.scrollUntilVisible(hbo, -180,
            scrollable: _liveTvScrollable());
        await tester.pumpAndSettle();
        await tester.tap(hbo);
        await tester.pumpAndSettle();
        final card = find.byType(LiveTvChannelCard);
        await tester.scrollUntilVisible(card, 180,
            scrollable: _liveTvScrollable());
        await tester.pumpAndSettle();
        expect(find.text('NO PUBLIC STREAM'), findsOneWidget);
        expect(tester.widget<LiveTvChannelCard>(card).playable, isFalse);
        await tester.tap(find.text('HBO').last);
        await tester.pumpAndSettle();
        expect(find.text('Official website'), findsOneWidget);
        expect(find.textContaining('No public live stream is listed'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Close'));
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Official website'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('network search clears country selection and stream-only filter',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(
      overrides: [liveTvCatalogProvider.overrideWith(_TestCatalog.new)],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: LiveTvScreen()),
      ),
    ));
    await tester.pumpAndSettle();
    final india = find.widgetWithText(FilterPill, 'India');
    await tester.ensureVisible(india);
    await tester.tap(india);
    await tester.pumpAndSettle();
    final dropdown = find.byType(DropdownButtonFormField<String>);
    expect(tester.state<FormFieldState<String>>(dropdown).value, 'IN');
    await tester.scrollUntilVisible(find.text('More filters'), 180,
        scrollable: _liveTvScrollable());
    await tester.tap(find.text('More filters'));
    await tester.pumpAndSettle();
    final network = find.widgetWithText(FilterPill, 'HBO');
    await tester.scrollUntilVisible(network, 180,
        scrollable: _liveTvScrollable());
    await tester.tap(network);
    await tester.pumpAndSettle();
    expect(find.text('All countries'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
    await tester.scrollUntilVisible(find.byType(LiveTvChannelCard), 180,
        scrollable: _liveTvScrollable());
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<LiveTvChannelCard>(find.byType(LiveTvChannelCard))
            .channel
            .id,
        'HBO.us');
    expect(tester.takeException(), isNull);
  });
}
