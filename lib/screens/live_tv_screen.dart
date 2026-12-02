import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/live_tv_channel.dart';
import '../navigation.dart';
import '../providers/live_tv_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/live_tv_channel_card.dart';
import '../widgets/watermark.dart';
import 'live_tv_player_screen.dart';

class LiveTvScreen extends ConsumerStatefulWidget {
  const LiveTvScreen({super.key});

  @override
  ConsumerState<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends ConsumerState<LiveTvScreen> {
  final _search = TextEditingController();
  String? _country;
  String? _category;
  bool _streamsOnly = true;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(liveTvCatalogProvider.notifier).refresh();

  Future<void> _favorite(LiveTvChannel channel) async {
    try {
      await ref.read(liveTvFavoritesProvider.notifier).toggle(channel.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Your favorites could not be saved. Please try again.')));
    }
  }

  bool _playable(LiveTvChannel channel) =>
      channel.streams.any((stream) => !kIsWeb || stream.browserCompatible);

  void _open(LiveTvChannel channel) {
    if (_playable(channel)) {
      pushCinematicRoute<void>(context, LiveTvPlayerScreen(channel: channel));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LiveTvChannelLogo(channel: channel),
            const SizedBox(height: 20),
            Text(channel.name,
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(
              channel.hasStreams
                  ? 'These streams need the desktop or mobile app. Your browser cannot open them directly.'
                  : 'No public live stream is listed for this channel. Check its official service for viewing options in your country. A subscription may be required.',
              style: const TextStyle(color: AppTheme.muted, height: 1.6),
            ),
            const SizedBox(height: 24),
            Wrap(spacing: 12, runSpacing: 12, children: [
              if (channel.website != null)
                CinematicButton(
                  label: 'Official website',
                  icon: Icons.open_in_new_rounded,
                  onTap: () async {
                    try {
                      final opened = await launchUrl(
                          Uri.parse(channel.website!),
                          mode: LaunchMode.externalApplication);
                      if (!opened) throw StateError('Could not open website');
                    } catch (_) {
                      if (!sheetContext.mounted) return;
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('The website could not be opened.')));
                    }
                  },
                ),
              CinematicButton(
                  label: 'Close',
                  icon: Icons.close_rounded,
                  secondary: true,
                  onTap: () => Navigator.pop(sheetContext)),
            ]),
          ],
        ),
      ),
    );
  }

  void _findNetwork(String name) {
    setState(() {
      _search.text = name;
      _country = null;
      _category = null;
      _favoritesOnly = false;
      _streamsOnly = false;
    });
  }

  void _clearFilters() {
    setState(() {
      _search.clear();
      _country = null;
      _category = null;
      _favoritesOnly = false;
      _streamsOnly = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveTvCatalogProvider);
    final favoriteState = ref.watch(liveTvFavoritesProvider);
    final favorites = favoriteState.valueOrNull ?? <String>{};
    final catalog = state.valueOrNull;
    final results = catalog?.filter(
          query: _search.text,
          country: _country,
          category: _category,
          streamsOnly: _streamsOnly,
          browserOnly: kIsWeb,
          favorites: _favoritesOnly ? favorites : null,
        ) ??
        [];
    final gutter = AppTheme.gutter(context);
    final countryCodes = catalog?.channels.map((c) => c.country).toSet() ?? {};
    final countries = countryCodes.toList()
      ..sort((a, b) =>
          (catalog?.countries[a] ?? a).compareTo(catalog?.countries[b] ?? b));

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        key: const PageStorageKey('live-tv-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeading(
              title: 'Live TV',
              subtitle: 'Find a channel. See what’s on.',
              trailing: IconButton(
                  tooltip: 'Refresh channels',
                  onPressed: state.isLoading ? null : _refresh,
                  icon: const Icon(Icons.refresh_rounded)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(builder: (context, constraints) {
                    final search = TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search channels',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear channel search',
                                onPressed: () => setState(_search.clear),
                                icon: const Icon(Icons.close_rounded)),
                      ),
                    );
                    final country = DropdownButtonFormField<String>(
                      key: ValueKey(_country),
                      initialValue:
                          countries.contains(_country) ? _country : '',
                      isExpanded: true,
                      dropdownColor: AppTheme.elevated,
                      decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.public_rounded)),
                      items: [
                        const DropdownMenuItem(
                            value: '', child: Text('All countries')),
                        for (final code in countries)
                          DropdownMenuItem(
                              value: code,
                              child: Text(catalog?.countries[code] ?? code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (value) =>
                          setState(() => _country = value == '' ? null : value),
                    );
                    if (constraints.maxWidth < 650) {
                      return Column(children: [
                        search,
                        const SizedBox(height: 12),
                        country,
                      ]);
                    }
                    return Row(children: [
                      Expanded(child: search),
                      const SizedBox(width: 12),
                      SizedBox(width: 240, child: country),
                    ]);
                  }),
                  const SizedBox(height: 20),
                  // Quick filters first, then categories, in one row.
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      FilterPill(
                          label: '★  Favorites (${favorites.length})',
                          selected: _favoritesOnly,
                          onTap: () =>
                              setState(() => _favoritesOnly = !_favoritesOnly)),
                      const SizedBox(width: 8),
                      FilterPill(
                          label: 'India',
                          selected: _country == 'IN',
                          onTap: () => setState(
                              () => _country = _country == 'IN' ? null : 'IN')),
                      Container(
                          width: 1,
                          height: 24,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: AppTheme.line),
                      FilterPill(
                          label: 'All categories',
                          selected: _category == null,
                          onTap: () => setState(() => _category = null)),
                      for (final category in const {
                        'movies': 'Movies',
                        'kids': 'Kids',
                        'documentary': 'Documentary',
                        'news': 'News',
                        'sports': 'Sports',
                        'music': 'Music',
                        'entertainment': 'Entertainment',
                      }.entries) ...[
                        const SizedBox(width: 8),
                        FilterPill(
                            label: catalog?.categories[category.key] ??
                                category.value,
                            selected: _category == category.key,
                            onTap: () =>
                                setState(() => _category = category.key)),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 8),
                  // Less-used options stay folded away until needed.
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      iconColor: AppTheme.ink,
                      collapsedIconColor: AppTheme.muted,
                      title: const Text('More filters',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          _streamsOnly
                              ? 'Showing channels you can play'
                              : 'Showing all channels',
                          style: const TextStyle(
                              color: AppTheme.muted, fontSize: 12)),
                      children: [
                        const Text('FIND A NETWORK', style: AppTheme.eyebrow),
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final network in [
                            'HBO',
                            'Pogo',
                            'Animal Planet',
                            'Discovery'
                          ])
                            FilterPill(
                              label: network,
                              selected: false,
                              onTap: () => _findNetwork(network),
                            ),
                        ]),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Channels with streams'),
                          subtitle: const Text(
                              'Turn off to include channels without public playback.',
                              style: TextStyle(
                                  color: AppTheme.muted, fontSize: 12)),
                          value: _streamsOnly,
                          onChanged: (value) =>
                              setState(() => _streamsOnly = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (catalog?.isStale == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                          'Showing saved channels from ${catalog!.updatedAt.toLocal().toString().split(' ').first}. Refresh when you’re back online.',
                          style: const TextStyle(color: AppTheme.muted)),
                    ),
                  if (catalog != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Text(
                          '${results.length} channels · Streams may vary by region',
                          style: const TextStyle(
                              color: AppTheme.muted, fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),
          if (state.isLoading)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 24),
                child: const LinearProgressIndicator(minHeight: 2),
              ),
            ),
          if (catalog == null && state.hasError)
            SliverToBoxAdapter(
              child: CinematicEmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: 'Channels couldn’t be loaded',
                  message:
                      'Check your connection and refresh the channel list.',
                  onRetry: _refresh),
            )
          else if (catalog != null && results.isEmpty)
            SliverToBoxAdapter(
              child: Column(children: [
                CinematicEmptyState(
                  icon: _favoritesOnly
                      ? Icons.star_outline_rounded
                      : Icons.live_tv_rounded,
                  title: _favoritesOnly
                      ? 'Your favorite channels go here'
                      : 'No channels match',
                  message: _favoritesOnly
                      ? 'Star a channel to keep it close. Change your filters to see more.'
                      : 'Try another name, country, or category. Some networks don’t list public streams.',
                ),
                Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (_streamsOnly)
                        CinematicButton(
                            label: 'Include channels without streams',
                            icon: Icons.tv_rounded,
                            secondary: true,
                            onTap: () => setState(() => _streamsOnly = false)),
                      TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Reset filters')),
                    ]),
              ]),
            )
          else if (results.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 280,
                  mainAxisExtent: 224 +
                      (MediaQuery.textScalerOf(context).scale(16) - 16) * 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                ),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final channel = results[index];
                  return LiveTvChannelCard(
                    key: ValueKey(channel.id),
                    channel: channel,
                    countryName:
                        catalog!.countries[channel.country] ?? channel.country,
                    favorite: favorites.contains(channel.id),
                    playable: _playable(channel),
                    onFavorite: favoriteState.hasValue
                        ? () => _favorite(channel)
                        : null,
                    onTap: () => _open(channel),
                  );
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text('Channel directory and public streams by iptv-org.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.muted, fontSize: 11)),
            ),
          ),
          const SliverToBoxAdapter(child: WatermarkFooter()),
          SliverToBoxAdapter(
              child: SizedBox(height: AppTheme.bottomInset(context))),
        ],
      ),
    );
  }
}
