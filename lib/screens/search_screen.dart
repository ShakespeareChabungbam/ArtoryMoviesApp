import 'dart:async';

import 'package:flutter/material.dart';

import '../models/tmdb_movie.dart';
import '../services/tmdb_service.dart';
import '../theme/app_theme.dart';
import '../widgets/cinematic_ui.dart';
import '../widgets/movie_card.dart';
import '../widgets/watermark.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<TmdbMovie> _results = [];
  String _filter = 'All';
  bool _loading = false;
  bool _hasError = false;
  int _request = 0;

  void _onChanged(String value) {
    _debounce?.cancel();
    final request = ++_request;
    final query = value.trim();
    setState(() {
      _hasError = false;
      _loading = query.length >= 2;
      if (query.length < 2) _results = [];
    });
    if (query.length >= 2) {
      _debounce = Timer(
          const Duration(milliseconds: 350), () => _search(query, request));
    }
  }

  Future<void> _search(String query, int request) async {
    try {
      final results = await TmdbService.search(query);
      if (!mounted || request != _request) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _hasError = true;
        _loading = false;
        _results = [];
      });
    }
  }

  void _searchNow(String query) {
    FocusScope.of(context).unfocus();
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);
    _onChanged(query);
    _debounce?.cancel();
    if (query.trim().length >= 2) _search(query.trim(), _request);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results
        .where((movie) =>
            _filter == 'All' || (_filter == 'Series') == movie.isTvShow)
        .toList();
    final emptyQuery = _controller.text.trim().length < 2;
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('search-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const SliverToBoxAdapter(
            child: ScreenHeading(
                title: 'Search', subtitle: 'A title in mind? Start here.'),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: AppTheme.gutter(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _controller,
                    onChanged: _onChanged,
                    onSubmitted: _searchNow,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Titles, movies, TV shows',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () => _searchNow(''),
                              icon: const Icon(Icons.close_rounded, size: 19),
                            ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 19),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Movies', 'Series']
                        .map((filter) => FilterPill(
                              label: filter,
                              selected: _filter == filter,
                              onTap: () => setState(() => _filter = filter),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 26),
                ],
              ),
            ),
          ),
          if (_loading)
            const MovieGridSliver(isLoading: true)
          else if (results.isNotEmpty) ...[
            SliverToBoxAdapter(
                child: SectionHeading(
                    title: 'Search results',
                    subtitle: '${results.length} titles to explore')),
            MovieGridSliver(movies: results),
          ] else
            SliverToBoxAdapter(
              child: Column(
                children: [
                  CinematicEmptyState(
                    icon: _hasError
                        ? Icons.wifi_off_rounded
                        : Icons.search_rounded,
                    title: _hasError
                        ? 'A small interruption'
                        : (emptyQuery
                            ? 'What are you in the mood for?'
                            : 'No titles found'),
                    message: _hasError
                        ? 'Check your connection and try your search again.'
                        : emptyQuery
                            ? 'Search for a favorite, or discover something completely new.'
                            : 'Try another title or change the filter.',
                    onRetry:
                        _hasError ? () => _searchNow(_controller.text) : null,
                  ),
                  if (emptyQuery)
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppTheme.gutter(context)),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: ['Severance', 'Interstellar', 'Dune']
                            .map((title) => FilterPill(
                                  label: title,
                                  selected: false,
                                  onTap: () => _searchNow(title),
                                ))
                            .toList(),
                      ),
                    ),
                  const SizedBox(height: 48),
                ],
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
