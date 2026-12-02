// Connectivity probe only: an HTTP page is not proof of video playback.
// Run: dart run tool/check_streaming_servers.dart
import 'dart:convert';
import 'dart:io';

import 'package:artory_movies/models/streaming_server.dart';

Future<Map<String, Object?>> probe(StreamingServer server, bool tv) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  final uri = server.embedUri(titleId: tv ? 1399 : 550, isTvShow: tv);
  try {
    return await (() async {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36');
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      var finalUri = uri;
      for (final redirect in response.redirects) {
        finalUri = finalUri.resolveUri(redirect.location);
      }
      final title =
          RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false)
              .firstMatch(text)
              ?.group(1)
              ?.trim();
      final reachable = response.statusCode >= 200 && response.statusCode < 300;
      return <String, Object?>{
        'server': server.name,
        'type': tv ? 'tv' : 'movie',
        'status': response.statusCode,
        'pageTitle': title,
        'finalUrl': finalUri.toString(),
        'navigationAllowed': StreamingServer.allowsNavigation(finalUri),
        'result': !reachable
            ? 'http_error'
            : title?.toLowerCase().contains('redirect') == true
                ? 'javascript_redirect_requires_device_check'
                : 'page_reachable_playback_not_verified',
      };
    })()
        .timeout(const Duration(seconds: 22));
  } catch (error) {
    return {
      'server': server.name,
      'type': tv ? 'tv' : 'movie',
      'result': 'connection_failed',
      'error': '$error'
    };
  } finally {
    client.close(force: true);
  }
}

Future<void> main() async {
  final results = await Future.wait([
    for (final server in StreamingServer.all)
      for (final tv in [false, true]) probe(server, tv),
  ]);
  for (final result in results) {
    stdout.writeln(jsonEncode(result));
  }
  if (results.any((result) =>
      result['result'] == 'connection_failed' ||
      result['result'] == 'http_error' ||
      result['navigationAllowed'] == false)) {
    exitCode = 1;
  }
}
