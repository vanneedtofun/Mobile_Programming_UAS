import 'package:flutter/material.dart';

import '../model/game_model.dart';
import '../theme/app_theme.dart';
import '../viewmodel/app_state.dart';
import '../viewmodel/app_state_scope.dart';
import '../widgets/game_card.dart';
import '../widgets/state_views.dart';
import 'routes.dart';

class FavoritesPage extends StatefulWidget {
  final VoidCallback? onBrowseGames;
  const FavoritesPage({super.key, this.onBrowseGames});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  String _platformFilter = 'all';

  Future<void> _confirmClearAll(AppState appState) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Hapus Semua Favorit?'),
        content: const Text(
          'Semua game yang tersimpan di daftar favorit akan dihapus dari perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentCoral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await appState.clearFavorites();
    }
  }

  Future<void> _removeWithUndo(
    AppState appState,
    GameModel game,
    int originalIndex,
  ) async {
    await appState.removeFavorite(game.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${game.title} dihapus dari Favorit'),
          action: SnackBarAction(
            label: 'URUNGKAN',
            textColor: AppColors.primary,
            onPressed: () {
              appState.restoreFavorite(game, index: originalIndex);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final allFavorites = appState.favorites;
    final filtered = allFavorites.where((game) {
      if (_platformFilter == 'pc') return game.isPc;
      if (_platformFilter == 'browser') return game.isBrowser;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Game Favorit'),
        actions: [
          if (allFavorites.isNotEmpty)
            IconButton(
              tooltip: 'Hapus Semua',
              icon: const Icon(
                Icons.delete_sweep_rounded,
                color: AppColors.accentCoral,
              ),
              onPressed: () => _confirmClearAll(appState),
            ),
        ],
      ),
      body: allFavorites.isEmpty
          ? EmptyStateView(
              icon: Icons.favorite_border_rounded,
              title: 'Belum Ada Game Favorit',
              subtitle:
                  'Ketuk ikon hati pada game yang kamu suka untuk menyimpannya di sini secara permanen.',
              actionLabel: widget.onBrowseGames != null ? 'Cari Game' : null,
              onAction: widget.onBrowseGames,
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Row(
                    children: [
                      _FavFilterChip(
                        label: 'Semua (${allFavorites.length})',
                        selected: _platformFilter == 'all',
                        onTap: () => setState(() => _platformFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FavFilterChip(
                        label: 'PC',
                        selected: _platformFilter == 'pc',
                        onTap: () => setState(() => _platformFilter = 'pc'),
                      ),
                      const SizedBox(width: 8),
                      _FavFilterChip(
                        label: 'Browser',
                        selected: _platformFilter == 'browser',
                        onTap: () =>
                            setState(() => _platformFilter = 'browser'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyStateView(
                          icon: Icons.filter_alt_off_rounded,
                          title: 'Kosong di Filter Ini',
                          subtitle:
                              'Tidak ada game favorit untuk platform yang dipilih.',
                          actionLabel: 'Tampilkan Semua',
                          onAction: () =>
                              setState(() => _platformFilter = 'all'),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final game = filtered[index];
                            final originalIndex = allFavorites.indexWhere(
                              (g) => g.id == game.id,
                            );
                            return GameCard(
                              game: game,
                              heroTagPrefix: 'fav',
                              isFavorite: true,
                              onTap: () {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.gameDetail,
                                  arguments: GameDetailArgs(
                                    game: game,
                                    heroTagPrefix: 'fav',
                                  ),
                                );
                              },
                              onFavoriteTap: () => _removeWithUndo(
                                appState,
                                game,
                                originalIndex < 0 ? 0 : originalIndex,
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

class _FavFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FavFilterChip({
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
