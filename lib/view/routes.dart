import '../model/game_model.dart';

class AppRoutes {
  static const String home = '/';
  static const String gameDetail = '/game-detail';
  static const String genreGames = '/genre-games';
}

class GameDetailArgs {
  final GameModel game;
  final String heroTagPrefix;

  const GameDetailArgs({
    required this.game,
    this.heroTagPrefix = 'game',
  });
}

class GenreGamesArgs {
  final String genre;

  const GenreGamesArgs({required this.genre});
}
