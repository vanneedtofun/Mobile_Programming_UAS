import 'package:flutter/material.dart';

import '../model/game_model.dart';
import '../theme/app_theme.dart';
import '../viewmodel/api_service.dart';
import '../viewmodel/app_state_scope.dart';
import '../widgets/game_card.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/state_views.dart';
import 'routes.dart';

enum GenreSortOption {
  popular('Populer', 'popularity'),
  newest('Terbaru', 'release-date'),
  alphabetical('A - Z', 'alphabetical');

  final String label;
  final String apiValue;
  const GenreSortOption(this.label, this.apiValue);
}

typedef GenreGamesLoader = Future<List<GameModel>> Function({
  required String genre,
  required String platform,
  required String sortBy,
});

class GenreGamesPage extends StatefulWidget {
  final String genre;
  final GenreGamesLoader? gamesLoader;

  const GenreGamesPage({
    super.key,
    required this.genre,
    this.gamesLoader,
  });

  @override
  State<GenreGamesPage> createState() => _GenreGamesPageState();
}

class _GenreGamesPageState extends State<GenreGamesPage> {
  String _platformFilter = 'all';
  GenreSortOption _sortOption = GenreSortOption.popular;
  late Future<List<GameModel>> _gamesFuture;

  @override
  void initState() {
    super.initState();
    _loadGenreGames();
  }

  void _loadGenreGames() {
    final loader = widget.gamesLoader;
    if (loader != null) {
      _gamesFuture = loader(
        genre: widget.genre,
        platform: _platformFilter,
        sortBy: _sortOption.apiValue,
      );
    } else {
      _gamesFuture = ApiService.fetchGamesByGenre(
        widget.genre,
        platform: _platformFilter,
        sortBy: _sortOption.apiValue,
      );
    }
  }

  void _updateFilter({String? platform, GenreSortOption? sort}) {
    setState(() {
      if (platform != null) _platformFilter = platform;
      if (sort != null) _sortOption = sort;
      _loadGenreGames();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Genre: ${widget.genre}'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => setState(_loadGenreGames),
          ),
          PopupMenuButton<GenreSortOption>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort_rounded),
            color: AppColors.surfaceElevated,
            onSelected: (value) => _updateFilter(sort: value),
            itemBuilder: (context) => GenreSortOption.values
                .map(
                  (opt) => PopupMenuItem(
                    value: opt,
                    child: Row(
                      children: [
                        Icon(
                          _sortOption == opt
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 18,
                          color: _sortOption == opt
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Text(opt.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                _FilterChipItem(
                  label: 'Semua',
                  selected: _platformFilter == 'all',
                  onTap: () => _updateFilter(platform: 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'PC',
                  selected: _platformFilter == 'pc',
                  onTap: () => _updateFilter(platform: 'pc'),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'Browser',
                  selected: _platformFilter == 'browser',
                  onTap: () => _updateFilter(platform: 'browser'),
                ),
                const Spacer(),
                Text(
                  _sortOption.label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<GameModel>>(
              future: _gamesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const GameLoadingSkeleton(itemCount: 4);
                }

                if (snapshot.hasError) {
                  final message = snapshot.error
                      .toString()
                      .replaceFirst('Exception: ', '');
                  return ErrorStateView(
                    message: message,
                    onRetry: () => setState(_loadGenreGames),
                  );
                }

                final games = snapshot.data ?? const [];
                if (games.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.videogame_asset_off_rounded,
                    title: 'Belum Ada Game',
                    subtitle:
                        'Tidak ada game ${widget.genre} untuk filter platform ini.',
                    actionLabel: 'Reset Filter',
                    onAction: () => _updateFilter(
                      platform: 'all',
                      sort: GenreSortOption.popular,
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  onRefresh: () async {
                    setState(_loadGenreGames);
                    await _gamesFuture;
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: games.length,
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return GameCard(
                        game: game,
                        heroTagPrefix: 'genre-${widget.genre}',
                        isFavorite: appState.isFavorite(game.id),
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.gameDetail,
                            arguments: GameDetailArgs(
                              game: game,
                              heroTagPrefix: 'genre-${widget.genre}',
                            ),
                          );
                        },
                        onFavoriteTap: () => appState.toggleFavorite(game),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.cardBorder,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      showCheckmark: false,
    );
  }
}
