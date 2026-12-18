import 'package:flutter/material.dart';

import '../model/game_model.dart';
import '../theme/app_theme.dart';
import '../viewmodel/app_state.dart';
import '../viewmodel/app_state_scope.dart';
import '../widgets/game_card.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/state_views.dart';
import 'routes.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onOpenExplore;
  const HomePage({super.key, this.onOpenExplore});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedPlatform = 'all';
  String _selectedGenre = 'Semua';
  PlatformPreference? _lastSyncedPreference;

  static const List<String> _quickGenres = [
    'Semua',
    'Shooter',
    'MMORPG',
    'MOBA',
    'Strategy',
    'Battle Royale',
    'Action RPG',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    if (_lastSyncedPreference != appState.preferredPlatform) {
      _lastSyncedPreference = appState.preferredPlatform;
      _selectedPlatform = appState.preferredPlatform.apiValue;
    }
  }

  List<GameModel> _filteredGames(List<GameModel> games) {
    return games.where((game) {
      final matchesPlatform = switch (_selectedPlatform) {
        'pc' => game.isPc,
        'browser' => game.isBrowser,
        _ => true,
      };
      if (!matchesPlatform) return false;
      if (_selectedGenre == 'Semua') return true;
      return game.genre.toLowerCase() == _selectedGenre.toLowerCase();
    }).toList();
  }

  void _openDetail(GameModel game, {String prefix = 'home'}) {
    Navigator.of(context).pushNamed(
      AppRoutes.gameDetail,
      arguments: GameDetailArgs(game: game, heroTagPrefix: prefix),
    );
  }

  Future<void> _toggleFav(AppState appState, GameModel game) async {
    final added = await appState.toggleFavorite(game);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added
                ? '${game.title} disimpan ke Favorit'
                : '${game.title} dihapus dari Favorit',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final allGames = appState.games;
    final featuredGames = allGames.take(6).toList();
    final filtered = _filteredGames(allGames);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceElevated,
          onRefresh: () => appState.loadGames(forceRefresh: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.sports_esports_rounded,
                          color: Colors.black,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GameVault',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              'Free PC & Browser Games',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onOpenExplore != null)
                        IconButton(
                          tooltip: 'Cari Game',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.cardBorder),
                          ),
                          icon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textPrimary,
                          ),
                          onPressed: widget.onOpenExplore,
                        ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Muat Ulang',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.cardBorder),
                        ),
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: () => appState.loadGames(forceRefresh: true),
                      ),
                    ],
                  ),
                ),
              ),
              if (appState.isLoading && allGames.isEmpty)
                const SliverToBoxAdapter(
                  child: GameLoadingSkeleton(itemCount: 4),
                )
              else if (appState.errorMessage != null && allGames.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorStateView(
                    message: appState.errorMessage!,
                    onRetry: () => appState.loadGames(forceRefresh: true),
                  ),
                )
              else if (allGames.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    icon: Icons.videogame_asset_off_rounded,
                    title: 'Belum Ada Game',
                    subtitle: 'Daftar game gratis masih kosong saat ini.',
                    actionLabel: 'Muat Ulang',
                    onAction: () => appState.loadGames(forceRefresh: true),
                  ),
                )
              else ...[
                if (featuredGames.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Populer Minggu Ini',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (widget.onOpenExplore != null)
                            GestureDetector(
                              onTap: widget.onOpenExplore,
                              child: const Text(
                                'Jelajahi Semua',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 210,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: featuredGames.length,
                        itemBuilder: (context, index) {
                          final game = featuredGames[index];
                          return FeaturedGameCard(
                            game: game,
                            isFavorite: appState.isFavorite(game.id),
                            onTap: () => _openDetail(game, prefix: 'featured'),
                            onFavoriteTap: () => _toggleFav(appState, game),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Katalog Game',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Text(
                                '${filtered.length} Game',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _PlatformChoice(
                              label: 'Semua',
                              icon: Icons.apps_rounded,
                              selected: _selectedPlatform == 'all',
                              onTap: () =>
                                  setState(() => _selectedPlatform = 'all'),
                            ),
                            const SizedBox(width: 8),
                            _PlatformChoice(
                              label: 'PC',
                              icon: Icons.desktop_windows_rounded,
                              selected: _selectedPlatform == 'pc',
                              onTap: () =>
                                  setState(() => _selectedPlatform = 'pc'),
                            ),
                            const SizedBox(width: 8),
                            _PlatformChoice(
                              label: 'Browser',
                              icon: Icons.public_rounded,
                              selected: _selectedPlatform == 'browser',
                              onTap: () =>
                                  setState(() => _selectedPlatform = 'browser'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: _quickGenres.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final genre = _quickGenres[index];
                              final selected = _selectedGenre == genre;
                              return FilterChip(
                                label: Text(genre),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _selectedGenre = genre),
                                selectedColor: AppColors.secondary.withValues(
                                  alpha: 0.25,
                                ),
                                backgroundColor: AppColors.surface,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.secondary
                                      : AppColors.cardBorder,
                                ),
                                labelStyle: TextStyle(
                                  color: selected
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      icon: Icons.filter_alt_off_rounded,
                      title: 'Tidak Ada Hasil',
                      subtitle:
                          'Tidak ada game yang cocok dengan kombinasi filter ini.',
                      actionLabel: 'Reset Filter',
                      onAction: () {
                        setState(() {
                          _selectedPlatform = 'all';
                          _selectedGenre = 'Semua';
                        });
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final game = filtered[index];
                          return GameCard(
                            game: game,
                            heroTagPrefix: 'home',
                            isFavorite: appState.isFavorite(game.id),
                            onTap: () => _openDetail(game, prefix: 'home'),
                            onFavoriteTap: () => _toggleFav(appState, game),
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlatformChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PlatformChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.16)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
