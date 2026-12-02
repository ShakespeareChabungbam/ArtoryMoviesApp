import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/live_tv_channel.dart';
import '../services/live_tv_service.dart';

final liveTvServiceProvider = Provider<LiveTvService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return LiveTvService(client: client);
});

final liveTvCatalogProvider =
    AsyncNotifierProvider<LiveTvCatalogNotifier, LiveTvCatalog>(
        LiveTvCatalogNotifier.new);

class LiveTvCatalogNotifier extends AsyncNotifier<LiveTvCatalog> {
  @override
  Future<LiveTvCatalog> build() => ref.watch(liveTvServiceProvider).load();

  Future<void> refresh() async {
    if (state.isLoading) return;
    state = const AsyncLoading<LiveTvCatalog>().copyWithPrevious(state);
    state = await AsyncValue.guard(
        () => ref.read(liveTvServiceProvider).load(refresh: true));
  }
}

final liveTvFavoritesProvider =
    AsyncNotifierProvider<LiveTvFavoritesNotifier, Set<String>>(
        LiveTvFavoritesNotifier.new);

class LiveTvFavoritesNotifier extends AsyncNotifier<Set<String>> {
  static const preferencesKey = 'live_tv_favorites';
  Future<void> _saving = Future.value();

  @override
  Future<Set<String>> build() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getStringList(preferencesKey) ?? []).toSet();
  }

  Future<void> toggle(String channelId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = {...current};
    if (!next.remove(channelId)) next.add(channelId);
    state = AsyncData(next);
    // Serialize writes so rapid taps cannot save an older selection last.
    final saving = _saving.catchError((Object _) {}).then((_) async {
      final preferences = await SharedPreferences.getInstance();
      if (!await preferences.setStringList(preferencesKey, next.toList())) {
        throw StateError('Favorites could not be saved');
      }
    });
    _saving = saving;
    try {
      await saving;
    } catch (_) {
      if (identical(state.valueOrNull, next)) state = AsyncData(current);
      rethrow;
    }
  }
}
