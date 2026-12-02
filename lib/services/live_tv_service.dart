import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/live_tv_channel.dart';

class LiveTvService {
  static const cacheKey = 'live_tv_catalog_v1';
  static const _cacheLifetime = Duration(hours: 6);
  static const _endpoints = [
    'channels',
    'streams',
    'logos',
    'countries',
    'categories',
  ];

  final http.Client client;
  LiveTvCatalog? _catalog;
  Future<LiveTvCatalog>? _pending;

  LiveTvService({required this.client});

  Future<LiveTvCatalog> load({bool refresh = false}) {
    if (_pending != null) return _pending!;
    final pending = _load(refresh: refresh);
    _pending = pending;
    return pending.whenComplete(() => _pending = null);
  }

  Future<LiveTvCatalog> _load({required bool refresh}) async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      if (_catalog == null) {
        final cached = preferences.getString(cacheKey);
        if (cached != null) _catalog = await compute(_decodeCache, cached);
      }
    } catch (_) {
      // A full cache or an older snapshot must not prevent network loading.
    }

    final cached = _catalog;
    if (!refresh &&
        cached != null &&
        !cached.isStale &&
        DateTime.now().difference(cached.updatedAt) < _cacheLifetime) {
      return cached;
    }

    try {
      final responses = await Future.wait(_endpoints.map((endpoint) async {
        try {
          final response = await client
              .get(Uri.https('iptv-org.github.io', '/api/$endpoint.json'))
              .timeout(const Duration(seconds: 20));
          if (response.statusCode != 200) {
            throw http.ClientException('Channel directory unavailable');
          }
          return MapEntry(endpoint, response.body);
        } catch (_) {
          if (endpoint == 'channels' || endpoint == 'streams') rethrow;
          return MapEntry(endpoint, '[]');
        }
      }));
      final catalog =
          await compute(_decodeDirectory, Map.fromEntries(responses));
      if (catalog.channels.isEmpty) {
        throw const FormatException('The channel directory is empty');
      }
      _catalog = catalog;
      try {
        final encoded = await compute(_encodeCache, catalog);
        await preferences?.setString(cacheKey, encoded);
      } catch (_) {
        // Browsing still works when persistent storage is unavailable.
      }
      return catalog;
    } catch (_) {
      if (cached != null) {
        return _catalog = cached.asStale();
      }
      rethrow;
    }
  }
}

LiveTvCatalog _decodeCache(String value) =>
    LiveTvCatalog.fromJson((jsonDecode(value) as Map).cast<String, dynamic>());

String _encodeCache(LiveTvCatalog catalog) => jsonEncode(catalog.toJson());

LiveTvCatalog _decodeDirectory(Map<String, String> responses) {
  List<Map<String, dynamic>> entries(String key) {
    try {
      return (jsonDecode(responses[key] ?? '[]') as List)
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList();
    } catch (_) {
      if (key == 'channels' || key == 'streams') rethrow;
      return [];
    }
  }

  bool webUrl(dynamic value) {
    if (value is! String) return false;
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.userInfo.isEmpty;
  }

  final streams = <String, Map<String, LiveTvStream>>{};
  for (final row in entries('streams')) {
    final channel = row['channel'];
    if (channel is! String || !webUrl(row['url'])) continue;
    try {
      final stream = LiveTvStream.fromJson(row);
      (streams[channel] ??= {})[stream.url] = stream;
    } on Object {
      // Skip individual malformed entries in the community directory.
    }
  }

  final logos = <String, String>{};
  for (final row in entries('logos')) {
    if (row['channel'] is! String || !webUrl(row['url'])) continue;
    final format = (row['format'] as String? ?? '').toUpperCase();
    if (!['PNG', 'JPEG', 'WEBP', 'GIF', 'APNG'].contains(format)) continue;
    final channel = row['channel'] as String;
    if (row['in_use'] == true || !logos.containsKey(channel)) {
      logos[channel] = row['url'] as String;
    }
  }

  final channels = <String, LiveTvChannel>{};
  for (final row in entries('channels')) {
    if (row['is_nsfw'] == true ||
        (row['closed'] is String && (row['closed'] as String).isNotEmpty)) {
      continue;
    }
    if (row['id'] is! String ||
        row['name'] is! String ||
        row['country'] is! String) {
      continue;
    }
    try {
      final id = row['id'] as String;
      final sources = streams[id]?.values.toList() ?? <LiveTvStream>[];
      sources.sort((a, b) {
        // Prefer unrestricted HTTPS sources, then the best advertised quality.
        int score(LiveTvStream stream) =>
            (stream.browserCompatible ? 100000 : 0) -
            stream.labels.length * 10000 +
            (int.tryParse(
                    stream.quality?.replaceAll(RegExp(r'\D'), '') ?? '') ??
                0);
        return score(b).compareTo(score(a));
      });
      channels[id] = LiveTvChannel.fromJson({
        ...row,
        'logo': logos[id] ?? (webUrl(row['logo']) ? row['logo'] : null),
        'website': webUrl(row['website']) ? row['website'] : null,
        'streams': sources.map((stream) => stream.toJson()).toList(),
      });
    } on Object {
      // One bad metadata record must not hide the rest of the directory.
    }
  }
  final sorted = channels.values.toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return LiveTvCatalog(
    channels: sorted,
    countries: {
      for (final row in entries('countries'))
        if (row['code'] is String && row['name'] is String)
          row['code'] as String: row['name'] as String,
    },
    categories: {
      for (final row in entries('categories'))
        if (row['id'] is String && row['name'] is String)
          row['id'] as String: row['name'] as String,
    },
    updatedAt: DateTime.now(),
  );
}
