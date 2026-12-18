import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/game_model.dart';
import 'api_service.dart';

enum PlatformPreference {
  all('all', 'Semua Platform'),
  pc('pc', 'PC (Windows)'),
  browser('browser', 'Web Browser');

  final String apiValue;
  final String label;
  const PlatformPreference(this.apiValue, this.label);

  static PlatformPreference fromApiValue(String? value) {
    return PlatformPreference.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => PlatformPreference.all,
    );
  }
}

class AppState extends ChangeNotifier {
  static const String _favoritesKey = 'saved_favorite_games_v1';
  static const String _platformPrefKey = 'preferred_platform_v1';

  final Future<List<GameModel>> Function()? _gamesLoader;
  SharedPreferences? _prefs;

  List<GameModel> _games = [];
  List<GameModel> _favorites = [];
  PlatformPreference _preferredPlatform = PlatformPreference.all;
  bool _isLoading = false;
  String? _errorMessage;
  bool _initialized = false;

  AppState({
    this._gamesLoader,
    this._prefs,
  });

  List<GameModel> get games => List.unmodifiable(_games);
  List<GameModel> get favorites => List.unmodifiable(_favorites);
  PlatformPreference get preferredPlatform => _preferredPlatform;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get initialized => _initialized;
  int get favoriteCount => _favorites.length;

  Map<String, int> get genreCounts {
    final counts = <String, int>{};
    for (final game in _games) {
      final genre = game.genre.trim();
      if (genre.isNotEmpty) {
        counts[genre] = (counts[genre] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  String get topFavoriteGenre {
    if (_favorites.isEmpty) return '-';
    final counts = <String, int>{};
    for (final game in _favorites) {
      counts[game.genre] = (counts[game.genre] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  Future<void> init() async {
    if (_initialized) return;
    await _loadPreferences();
    _initialized = true;
    notifyListeners();
    await loadGames();
  }

  Future<void> _loadPreferences() async {
    _prefs ??= await SharedPreferences.getInstance();
    final savedPlatform = _prefs?.getString(_platformPrefKey);
    _preferredPlatform = PlatformPreference.fromApiValue(savedPlatform);

    final rawFavorites = _prefs?.getStringList(_favoritesKey) ?? [];
    final loaded = <GameModel>[];
    for (final item in rawFavorites) {
      try {
        final map = json.decode(item);
        if (map is Map<String, dynamic>) {
          loaded.add(GameModel.fromJson(map));
        }
      } catch (_) {
        // Lewati item favorit yang korup agar aplikasi tetap stabil.
      }
    }
    _favorites = loaded;
  }

  Future<void> loadGames({bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (_games.isNotEmpty && !forceRefresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loader = _gamesLoader ?? () => ApiService.fetchGames(sortBy: 'popularity');
      _games = await loader();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isFavorite(int gameId) {
    return _favorites.any((g) => g.id == gameId);
  }

  Future<bool> toggleFavorite(GameModel game) async {
    final index = _favorites.indexWhere((g) => g.id == game.id);
    late final bool added;
    if (index >= 0) {
      _favorites.removeAt(index);
      added = false;
    } else {
      _favorites.insert(0, game);
      added = true;
    }
    notifyListeners();
    await _persistFavorites();
    return added;
  }

  Future<void> removeFavorite(int gameId) async {
    _favorites.removeWhere((g) => g.id == gameId);
    notifyListeners();
    await _persistFavorites();
  }

  Future<void> restoreFavorite(GameModel game, {int index = 0}) async {
    if (isFavorite(game.id)) return;
    final clampedIndex = index.clamp(0, _favorites.length);
    _favorites.insert(clampedIndex, game);
    notifyListeners();
    await _persistFavorites();
  }

  Future<void> clearFavorites() async {
    _favorites.clear();
    notifyListeners();
    await _persistFavorites();
  }

  Future<void> setPreferredPlatform(PlatformPreference pref) async {
    if (_preferredPlatform == pref) return;
    _preferredPlatform = pref;
    notifyListeners();
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.setString(_platformPrefKey, pref.apiValue);
  }

  List<GameModel> relatedGames(GameModel target, {int limit = 8}) {
    return _games
        .where(
          (g) =>
              g.id != target.id &&
              g.genre.toLowerCase() == target.genre.toLowerCase(),
        )
        .take(limit)
        .toList();
  }

  Future<void> _persistFavorites() async {
    _prefs ??= await SharedPreferences.getInstance();
    final encoded = _favorites.map((g) => json.encode(g.toJson())).toList();
    await _prefs?.setStringList(_favoritesKey, encoded);
  }
}
