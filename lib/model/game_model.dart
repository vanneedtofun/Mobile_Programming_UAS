class GameModel {
  final int id;
  final String title;
  final String thumbnail;
  final String shortDescription;
  final String genre;
  final String platform;
  final String publisher;
  final String developer;
  final String releaseDate;
  final String gameUrl;
  final String freetogameProfileUrl;

  const GameModel({
    required this.id,
    required this.title,
    required this.thumbnail,
    required this.shortDescription,
    required this.genre,
    required this.platform,
    this.publisher = '',
    this.developer = '',
    this.releaseDate = '',
    this.gameUrl = '',
    this.freetogameProfileUrl = '',
  });

  bool get isPc =>
      platform.toLowerCase().contains('pc') ||
      platform.toLowerCase().contains('windows');

  bool get isBrowser => platform.toLowerCase().contains('browser');

  factory GameModel.fromJson(Map<String, dynamic> json) {
    return GameModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? 'Tanpa Judul',
      thumbnail: (json['thumbnail'] as String?) ?? '',
      shortDescription: (json['short_description'] as String?) ?? '',
      genre: (json['genre'] as String?) ?? 'Lainnya',
      platform: (json['platform'] as String?) ?? 'PC (Windows)',
      publisher: (json['publisher'] as String?) ?? '-',
      developer: (json['developer'] as String?) ?? '-',
      releaseDate: (json['release_date'] as String?) ?? '-',
      gameUrl: (json['game_url'] as String?) ?? '',
      freetogameProfileUrl: (json['freetogame_profile_url'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'thumbnail': thumbnail,
      'short_description': shortDescription,
      'genre': genre,
      'platform': platform,
      'publisher': publisher,
      'developer': developer,
      'release_date': releaseDate,
      'game_url': gameUrl,
      'freetogame_profile_url': freetogameProfileUrl,
    };
  }
}

class SystemRequirements {
  final String os;
  final String processor;
  final String memory;
  final String graphics;
  final String storage;

  const SystemRequirements({
    required this.os,
    required this.processor,
    required this.memory,
    required this.graphics,
    required this.storage,
  });

  bool get hasAnyRequirement => [
        os,
        processor,
        memory,
        graphics,
        storage,
      ].any((v) => v.trim().isNotEmpty && v.trim() != '?' && v.trim() != '-');

  factory SystemRequirements.fromJson(Map<String, dynamic> json) {
    String clean(dynamic val) => (val as String?)?.trim() ?? '';
    return SystemRequirements(
      os: clean(json['os']),
      processor: clean(json['processor']),
      memory: clean(json['memory']),
      graphics: clean(json['graphics']),
      storage: clean(json['storage']),
    );
  }
}

class GameScreenshot {
  final int id;
  final String image;

  const GameScreenshot({
    required this.id,
    required this.image,
  });

  factory GameScreenshot.fromJson(Map<String, dynamic> json) {
    return GameScreenshot(
      id: (json['id'] as num?)?.toInt() ?? 0,
      image: (json['image'] as String?) ?? '',
    );
  }
}

class GameDetailModel {
  final GameModel game;
  final String status;
  final String description;
  final SystemRequirements? minimumSystemRequirements;
  final List<GameScreenshot> screenshots;

  const GameDetailModel({
    required this.game,
    required this.status,
    required this.description,
    required this.minimumSystemRequirements,
    required this.screenshots,
  });

  factory GameDetailModel.fromJson(Map<String, dynamic> json) {
    final reqRaw = json['minimum_system_requirements'];
    final shotsRaw = json['screenshots'];
    return GameDetailModel(
      game: GameModel.fromJson(json),
      status: (json['status'] as String?) ?? 'Live',
      description: ((json['description'] as String?) ??
              (json['short_description'] as String?) ??
              '')
          .replaceAll('\r\n', '\n')
          .trim(),
      minimumSystemRequirements: reqRaw is Map<String, dynamic>
          ? SystemRequirements.fromJson(reqRaw)
          : null,
      screenshots: shotsRaw is List
          ? shotsRaw
              .whereType<Map<String, dynamic>>()
              .map(GameScreenshot.fromJson)
              .where((s) => s.image.isNotEmpty)
              .toList()
          : const [],
    );
  }
}
