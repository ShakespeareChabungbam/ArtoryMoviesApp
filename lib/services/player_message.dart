import 'dart:convert';

Object? _decode(Object? message) {
  if (message is! String) return message;
  try {
    return jsonDecode(message);
  } on FormatException {
    return null;
  }
}

bool playerActivityFromMessage({
  required String origin,
  required Uri playerUri,
  required Object? message,
}) {
  if (origin != playerUri.origin) return false;
  final data = _decode(message);
  return data is Map && data['type'] == 'PLAYER_UI' && data['visible'] == true;
}

/// Reads provider status without granting access to a cross-origin iframe.
String? playerStateFromMessage({
  required String origin,
  required Uri playerUri,
  required Object? message,
  required int titleId,
  required bool isTvShow,
  int season = 1,
  int episode = 1,
}) {
  if (origin != playerUri.origin) return null;
  message = _decode(message);
  if (message is! Map || message['type'] != 'PLAYER_EVENT') return null;
  final data = message['data'];
  if (data is! Map) return null;
  if (playerUri.host == 'vidlink.pro') {
    final expectedPath =
        isTvShow ? '/tv/$titleId/$season/$episode' : '/movie/$titleId';
    if (playerUri.path != expectedPath ||
        '${data['mtmdbId']}' != '$titleId' ||
        data['mediaType'] != (isTvShow ? 'tv' : 'movie')) {
      return null;
    }
    // JW omits episode fields. The listener verifies the active iframe's
    // identity, and its embed path supplies the missing season and episode.
    if (isTvShow &&
        ((data['season'] != null && '${data['season']}' != '$season') ||
            (data['episode'] != null && '${data['episode']}' != '$episode'))) {
      return null;
    }
    return switch (data['event']) {
      'play' || 'playing' || 'timeupdate' => 'playing',
      'pause' || 'paused' => 'paused',
      'ended' => 'ended',
      'waiting' || 'stalled' || 'buffering' => 'buffering',
      'error' => 'error',
      _ => null,
    };
  }
  final info = data['player_info'];
  if (info is! Map || '${info['tmdb']}' != '$titleId') return null;
  if (info['mediaType'] != (isTvShow ? 'tv' : 'movie')) return null;
  if (isTvShow &&
      ('${info['season']}' != '$season' ||
          '${info['episode']}' != '$episode')) {
    return null;
  }
  return switch (data['player_status']) {
    'playing' => 'playing',
    'pause' || 'paused' => 'paused',
    'ended' => 'ended',
    'waiting' || 'stalled' || 'buffering' => 'buffering',
    'error' => 'error',
    _ => null,
  };
}
