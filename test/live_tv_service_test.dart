import 'dart:convert';

import 'package:artory_movies/models/live_tv_channel.dart';
import 'package:artory_movies/providers/live_tv_provider.dart';
import 'package:artory_movies/services/live_tv_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> directory() => {
      'channels': [
        {
          'id': 'Pogo.in',
          'name': 'Pogo',
          'alt_names': ['Kids Pogo'],
          'country': 'IN',
          'categories': ['kids'],
          'is_nsfw': false,
          'website': 'https://example.org/pogo',
        },
        {
          'id': 'Nature.us',
          'name': 'Nature TV',
          'country': 'US',
          'categories': ['documentary'],
        },
        {
          'id': 'Adult.us',
          'name': 'Adult TV',
          'country': 'US',
          'is_nsfw': true,
        },
        {
          'id': 'Closed.us',
          'name': 'Closed TV',
          'country': 'US',
          'closed': '2020-01-01',
        },
        {'id': 'Broken.us'},
      ],
      'streams': [
        {
          'channel': 'Nature.us',
          'url': 'http://example.org/live',
          'quality': '1080p'
        },
        {
          'channel': 'Nature.us',
          'url': 'https://example.org/live.m3u8',
          'quality': '720p'
        },
        {
          'channel': 'Nature.us',
          'url': 'https://example.org/live.m3u8',
          'quality': '720p'
        },
        {
          'channel': 'Nature.us',
          'url': 'https://example.org/restricted.m3u8',
          'referrer': 'https://example.org/',
          'user_agent': 'Example player',
          'quality': '1080p',
          'labels': ['Geo-blocked'],
        },
        {'channel': 'Pogo.in', 'url': 'file:///etc/passwd'},
        {'channel': 'Pogo.in', 'url': 'javascript:alert(1)'},
        {'channel': null, 'url': 'https://example.org/unknown.m3u8'},
      ],
      'logos': [
        {
          'channel': 'Nature.us',
          'format': 'SVG',
          'url': 'https://example.org/logo.svg'
        },
        {
          'channel': 'Nature.us',
          'format': 'PNG',
          'url': 'https://example.org/logo.png'
        },
      ],
      'countries': [
        {'code': 'IN', 'name': 'India'},
        {'code': 'US', 'name': 'United States'},
      ],
      'categories': [
        {'id': 'kids', 'name': 'Kids'},
        {'id': 'documentary', 'name': 'Documentary'},
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('joins directory data, excludes invalid channels, and ranks sources',
      () async {
    final data = directory();
    final client = MockClient((request) async => http.Response(
        jsonEncode(data[request.url.pathSegments.last.split('.').first]), 200));
    addTearDown(client.close);
    final catalog = await LiveTvService(client: client).load();
    expect(catalog.channels.map((c) => c.id), ['Nature.us', 'Pogo.in']);
    final nature = catalog.channels.first;
    expect(nature.streams, hasLength(3));
    expect(nature.streams.first.url, 'https://example.org/live.m3u8');
    expect(nature.logoUrl, 'https://example.org/logo.png');
    expect(nature.streams.last.headers, {
      'Referer': 'https://example.org/',
      'User-Agent': 'Example player',
    });
    expect(catalog.countries['IN'], 'India');
    expect(catalog.filter().map((c) => c.id), ['Nature.us']);
    expect(catalog.filter(query: 'kids pogo', streamsOnly: false).single.id,
        'Pogo.in');
    expect(catalog.filter(country: 'IN'), isEmpty);
    expect(catalog.filter(category: 'documentary'), hasLength(1));
    expect(catalog.filter(favorites: {'Pogo.in'}), isEmpty);
    expect(catalog.filter(favorites: {'Pogo.in'}, streamsOnly: false),
        hasLength(1));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LiveTvService.cacheKey), isNotNull);
  });

  test('uses persistent cache and falls back to stale data when refresh fails',
      () async {
    var requests = 0;
    var offline = false;
    final data = directory();
    final client = MockClient((request) async {
      requests++;
      if (offline) return http.Response('Offline', 503);
      return http.Response(
          jsonEncode(data[request.url.pathSegments.last.split('.').first]),
          200);
    });
    addTearDown(client.close);
    await LiveTvService(client: client).load();
    expect(requests, 5);
    final service = LiveTvService(client: client);
    expect((await service.load()).isStale, isFalse);
    expect(requests, 5);
    offline = true;
    final stale = await service.load(refresh: true);
    expect(stale.channels, hasLength(2));
    expect(stale.isStale, isTrue);
    expect(requests, 10);
  });

  test('optional metadata failure does not hide otherwise playable channels',
      () async {
    final data = directory();
    final client = MockClient((request) async {
      final key = request.url.pathSegments.last.split('.').first;
      if (key == 'logos') return http.Response('bad data', 200);
      if (key == 'countries') return http.Response('unavailable', 503);
      return http.Response(jsonEncode(data[key]), 200);
    });
    addTearDown(client.close);
    final catalog = await LiveTvService(client: client).load();
    expect(catalog.filter(), hasLength(1));
    expect(catalog.channels.first.logoUrl, isNull);
    expect(catalog.countries, isEmpty);
  });

  test('malformed required directory reports failure without caching emptiness',
      () async {
    final client = MockClient((request) async => http.Response('{}', 200));
    addTearDown(client.close);
    await expectLater(LiveTvService(client: client).load(), throwsA(anything));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LiveTvService.cacheKey), isNull);
  });

  test('browser filtering excludes HTTP and required request headers', () {
    final catalog = LiveTvCatalog(
      channels: const [
        LiveTvChannel(id: 'HTTP', name: 'HTTP', country: 'IN', streams: [
          LiveTvStream(url: 'http://example.org/live.m3u8'),
        ]),
        LiveTvChannel(id: 'Headers', name: 'Headers', country: 'IN', streams: [
          LiveTvStream(
              url: 'https://example.org/live.m3u8',
              headers: {'Referer': 'https://example.org'}),
        ]),
        LiveTvChannel(id: 'HTTPS', name: 'HTTPS', country: 'IN', streams: [
          LiveTvStream(url: 'https://example.org/live.m3u8'),
        ]),
      ],
      countries: const {},
      categories: const {},
      updatedAt: DateTime.now(),
    );
    expect(catalog.filter(browserOnly: true).map((c) => c.id), ['HTTPS']);
    expect(catalog.filter(), hasLength(3));
  });

  test('favorite changes persist across provider containers and rapid taps',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(liveTvFavoritesProvider.future);
    final notifier = container.read(liveTvFavoritesProvider.notifier);
    await Future.wait([
      notifier.toggle('Pogo.in'),
      notifier.toggle('Nature.us'),
      notifier.toggle('Pogo.in'),
    ]);
    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    expect(await reloaded.read(liveTvFavoritesProvider.future), {'Nature.us'});
  });
}
