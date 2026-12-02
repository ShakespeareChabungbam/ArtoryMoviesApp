// Run explicitly: flutter test tool/check_live_tv_test.dart
// Checks the real directory and an HLS manifest, not decoded video playback.
import 'dart:io';

import 'package:artory_movies/services/live_tv_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Create the real client before the test binding installs its HTTP override.
  final client = IOClient(HttpClient());
  TestWidgetsFlutterBinding.ensureInitialized();

  test('live channel directory and an advertised stream are reachable',
      () async {
    // This opt-in test lives in tool/ so CI does not require live services.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    addTearDown(client.close);
    final catalog = await LiveTvService(client: client).load(refresh: true);
    expect(catalog.channels, isNotEmpty);
    expect(catalog.filter(), isNotEmpty);
    // ignore: avoid_print
    print('${catalog.channels.length} channels; '
        '${catalog.filter().length} with stream sources.');
    for (final name in ['HBO', 'Pogo', 'Animal Planet', 'Discovery']) {
      final matches = catalog.filter(query: name, streamsOnly: false);
      final playable = matches.where((channel) => channel.hasStreams).length;
      // ignore: avoid_print
      print(
          '$name: ${matches.length} listings, $playable with public sources.');
    }
    final candidates = catalog.channels
        .where((channel) =>
            channel.hasStreams &&
            (channel.name.toLowerCase().contains('jazeera') ||
                channel.name.toLowerCase().contains('france 24') ||
                channel.name.toLowerCase().contains('nasa') ||
                channel.name.toLowerCase().contains('bloomberg')))
        .take(6);
    // ignore: avoid_print
    print('Sampling ${candidates.length} public news/science channels.');
    var reachable = false;
    for (final channel in candidates) {
      for (final stream in channel.streams.take(2)) {
        try {
          final response = await client
              .get(Uri.parse(stream.url), headers: stream.headers)
              .timeout(const Duration(seconds: 10));
          // ignore: avoid_print
          print('${channel.name}: manifest HTTP ${response.statusCode}.');
          if (response.statusCode == 200 &&
              response.body.trimLeft().startsWith('#EXTM3U')) {
            reachable = true;
            // ignore: avoid_print
            print('${channel.name}: HLS manifest reachable.');
            break;
          }
        } catch (_) {
          // Try the next publicly listed source.
        }
      }
      if (reachable) break;
    }
    expect(reachable, isTrue, reason: 'No sampled HLS manifest was reachable');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
