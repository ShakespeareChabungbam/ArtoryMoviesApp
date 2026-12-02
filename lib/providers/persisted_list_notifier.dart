import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Replays early user actions after storage loads and saves changes in order.
abstract class PersistedListNotifier<T> extends StateNotifier<List<T>> {
  PersistedListNotifier({
    required String key,
    required T Function(Map<String, dynamic>) decode,
    required Map<String, dynamic> Function(T) encode,
    required String Function(T) identity,
    int? maxItems,
  })  : _key = key,
        _decode = decode,
        _encode = encode,
        _identity = identity,
        _maxItems = maxItems,
        super([]) {
    ready = _load();
  }

  final String _key;
  final T Function(Map<String, dynamic>) _decode;
  final Map<String, dynamic> Function(T) _encode;
  final String Function(T) _identity;
  final int? _maxItems;
  final _pending = <List<T> Function(List<T>)>[];
  List<T> _items = [];
  bool _loaded = false;
  Future<void> _saving = Future.value();
  late final Future<void> ready;

  List<T> _normalize(Iterable<T> items) {
    final seen = <String>{};
    final unique = items.where((item) => seen.add(_identity(item)));
    return List<T>.unmodifiable(
        _maxItems == null ? unique : unique.take(_maxItems));
  }

  void _publish(List<T> items) {
    _items = _normalize(items);
    if (mounted) state = _items;
  }

  Future<void> _load() async {
    final restored = <T>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_key);
      if (data != null) {
        final decoded = jsonDecode(data);
        if (decoded is List) {
          for (final record in decoded) {
            try {
              if (record is Map) {
                restored.add(_decode(Map<String, dynamic>.from(record)));
              }
            } catch (_) {
              // Retain the other records if a single entry is damaged.
            }
          }
        }
      }
    } catch (error) {
      debugPrint('Could not restore $_key: $error');
    }
    var items = _normalize(restored);
    for (final update in _pending) {
      items = _normalize(update(items));
    }
    _pending.clear();
    _loaded = true;
    _publish(items);
  }

  @protected
  Future<void> updateItems(List<T> Function(List<T>) update) {
    if (!_loaded) _pending.add(update);
    _publish(update(_items));
    return _saving = _saving.then((_) async {
      await ready;
      try {
        final prefs = await SharedPreferences.getInstance();
        final data = jsonEncode(_items.map(_encode).toList());
        if (!await prefs.setString(_key, data)) {
          throw StateError('Storage rejected the update');
        }
      } catch (error) {
        debugPrint('Could not save $_key: $error');
      }
    });
  }
}
