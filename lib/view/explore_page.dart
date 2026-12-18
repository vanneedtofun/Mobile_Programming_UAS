import 'package:flutter/material.dart';

import '../model/game_model.dart';
import '../theme/app_theme.dart';
import '../viewmodel/app_state_scope.dart';
import '../widgets/game_card.dart';
import '../widgets/state_views.dart';
import 'routes.dart';

enum ExploreSort {
  popular('Populer'),
  newest('Terbaru'),
  alphabetical('A - Z');

  final String label;
  const ExploreSort(this.label);
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _platformFilter = 'all';
  ExploreSort _sort = ExploreSort.popular;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GameModel> _filteredResults(List<GameModel> allGames) {
    final q = _query.trim().toLowerCase();
    final filtered = allGames.where((game) {
      final matchesPlatform = switch (_platformFilter) {
        'pc' => game.isPc,
        'browser' => game.isBrowser,
        _ => true,
      };
      if (!matchesPlatform) return false;
      if (q.isEmpty) return true;
      return game.title.toLowerCase().contains(q) ||
          game.genre.toLowerCase().contains(q) ||
          game.developer.toLowerCase().contains(q) ||
          game.shortDescription.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case ExploreSort.popular:
        break;
      case ExploreSort.newest:
        filtered.sort((a, b) => b.releaseDate.compareTo(a.releaseDate));
      case ExploreSort.alphabetical:
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return filtered;
  }

  bool get _hasActiveSearchOrFilter =>
      _query.trim().isNotEmpty ||
      _platformFilter != 'all' ||
      _sort != ExploreSort.popular;

  IconData _genreIcon(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('shooter')) return Icons.gps_fixed_rounded;
    if (g.contains('mmorpg') || g.contains('rpg')) return Icons.shield_rounded;
    if (g.contains('strategy')) return Icons.grid_view_rounded;
    if (g.contains('moba')) return Icons.groups_rounded;
    if (g.contains('racing')) return Icons.directions_car_rounded;
    if (g.contains('sports')) return Icons.sports_soccer_rounded;
    if (g.contains('fighting')) return Icons.sports_mma_rounded;
    if (g.contains('card')) return Icons.style_rounded;
    if (g.contains('battle')) return Icons.military_tech_rounded;
    return Icons.videogame_asset_rounded;
  }

  Color _genreAccent(int index) {
    const palette = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.accentCoral,
      AppColors.success,
      Color(0xFFFFB74D),
      Color(0xFF4FC3F7),
    ];
    return palette[index % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final genreEntries = appState.genreCounts.entries.toList();
    final results = _filteredResults(appState.games);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Jelajah & Kategori'),
        actions: [
          PopupMenuButton<ExploreSort>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort_rounded),
            color: AppColors.surfaceElevated,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => ExploreSort.values
                .map(
                  (opt) => PopupMenuItem(
                    value: opt,
                    child: Row(
                      children: [
                        Icon(
                          _sort == opt
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 18,
                          color: _sort == opt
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Cari judul, genre, atau developer...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _PlatformChip(
                      label: 'Semua',
                      selected: _platformFilter == 'all',
                      onTap: () => setState(() => _platformFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _PlatformChip(
                      label: 'PC',
                      selected: _platformFilter == 'pc',
                      onTap: () => setState(() => _platformFilter = 'pc'),
                    ),
                    const SizedBox(width: 8),
                    _PlatformChip(
                      label: 'Browser',
                      selected: _platformFilter == 'browser',
                      onTap: () => setState(() => _platformFilter = 'browser'),
                    ),
                    const Spacer(),
                    if (_hasActiveSearchOrFilter)
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _platformFilter = 'all';
                            _sort = ExploreSort.popular;
                          });
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: !_hasActiveSearchOrFilter
                ? _buildCategoryGrid(genreEntries)
                : results.isEmpty
                    ? EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'Game Tidak Ditemukan',
                        subtitle:
                            'Coba kata kunci lain atau ubah filter platform.',
                        actionLabel: 'Reset Pencarian',
                        onAction: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _platformFilter = 'all';
                            _sort = ExploreSort.popular;
                          });
                        },
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final game = results[index];
                          return GameCard(
                            game: game,
                            heroTagPrefix: 'explore',
                            isFavorite: appState.isFavorite(game.id),
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                AppRoutes.gameDetail,
                                arguments: GameDetailArgs(
                                  game: game,
                                  heroTagPrefix: 'explore',
                                ),
                              );
                            },
                            onFavoriteTap: () => appState.toggleFavorite(game),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid(List<MapEntry<String, int>> genreEntries) {
    if (genreEntries.isEmpty) {
      return const EmptyStateView(
        icon: Icons.category_rounded,
        title: 'Kategori Belum Tersedia',
        subtitle: 'Muat daftar game di halaman Discover terlebih dahulu.',
      );
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              'Pilih Genre Favoritmu',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final entry = genreEntries[index];
                final accent = _genreAccent(index);
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        AppRoutes.genreGames,
                        arguments: GenreGamesArgs(genre: entry.key),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.cardBorder),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent.withValues(alpha: 0.14),
                            AppColors.surface,
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _genreIcon(entry.key),
                              color: accent,
                              size: 22,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${entry.value} Game',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              childCount: genreEntries.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlatformChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PlatformChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.cardBorder,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
