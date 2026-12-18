import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:game_uts/main.dart';
import 'package:game_uts/model/game_model.dart';
import 'package:game_uts/theme/app_theme.dart';
import 'package:game_uts/view/game_detail_page.dart';
import 'package:game_uts/view/genre_games_page.dart';
import 'package:game_uts/viewmodel/api_service.dart';
import 'package:game_uts/viewmodel/app_state.dart';
import 'package:game_uts/viewmodel/app_state_scope.dart';
import 'package:game_uts/widgets/shimmer_skeleton.dart';

void main() {
  final sampleGames = [
    const GameModel(
      id: 540,
      title: 'Overwatch 2',
      thumbnail: 'https://example.com/ow2.jpg',
      shortDescription: 'Hero-focused first-person team shooter.',
      genre: 'Shooter',
      platform: 'PC (Windows)',
      publisher: 'Activision Blizzard',
      developer: 'Blizzard Entertainment',
      releaseDate: '2022-10-04',
      gameUrl: 'https://www.freetogame.com/open/overwatch',
      freetogameProfileUrl: 'https://www.freetogame.com/overwatch',
    ),
    const GameModel(
      id: 11,
      title: 'Neverwinter',
      thumbnail: 'https://example.com/nw.jpg',
      shortDescription: 'Action MMORPG set in Forgotten Realms.',
      genre: 'MMORPG',
      platform: 'Web Browser',
      publisher: 'Arc Games',
      developer: 'Cryptic Studios',
      releaseDate: '2013-12-06',
      gameUrl: 'https://www.freetogame.com/open/neverwinter',
      freetogameProfileUrl: 'https://www.freetogame.com/neverwinter',
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('GameDetailModel handles null system requirements safely', () {
    final detail = GameDetailModel.fromJson({
      'id': 11,
      'title': 'Neverwinter',
      'thumbnail': 'https://example.com/nw.jpg',
      'short_description': 'Action MMORPG.',
      'description': 'Full description here.',
      'genre': 'MMORPG',
      'platform': 'Web Browser',
      'minimum_system_requirements': null,
      'screenshots': [
        {'id': 1, 'image': 'https://example.com/shot1.jpg'},
      ],
    });

    expect(detail.game.id, 11);
    expect(detail.minimumSystemRequirements, isNull);
    expect(detail.screenshots.length, 1);
  });

  test('ApiService fetches list, genre category, and game detail', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/games')) {
        final category = request.url.queryParameters['category'];
        if (category == 'shooter') {
          return http.Response(
            json.encode([sampleGames.first.toJson()]),
            200,
          );
        }
        return http.Response(
          json.encode(sampleGames.map((g) => g.toJson()).toList()),
          200,
        );
      }
      if (request.url.path.endsWith('/game')) {
        return http.Response(
          json.encode({
            ...sampleGames.first.toJson(),
            'status': 'Live',
            'description': 'Detailed text',
            'screenshots': [],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final games = await ApiService.fetchGames(client: mockClient);
    expect(games.length, 2);
    expect(games.first.title, 'Overwatch 2');

    final shooters = await ApiService.fetchGamesByGenre(
      'Shooter',
      client: mockClient,
    );
    expect(shooters.length, 1);
    expect(shooters.first.genre, 'Shooter');

    final detail = await ApiService.fetchGameDetail(540, client: mockClient);
    expect(detail.description, 'Detailed text');
  });

  test('AppState persists favorites and platform preference', () async {
    final state = AppState(
      gamesLoader: () async => sampleGames,
    );
    await state.init();

    expect(state.games.length, 2);
    expect(state.favoriteCount, 0);

    await state.toggleFavorite(sampleGames.first);
    expect(state.isFavorite(540), isTrue);
    expect(state.favoriteCount, 1);
    expect(state.topFavoriteGenre, 'Shooter');

    await state.setPreferredPlatform(PlatformPreference.browser);
    expect(state.preferredPlatform, PlatformPreference.browser);
  });

  testWidgets('NavBar switches between 4 integrated pages and routes',
      (WidgetTester tester) async {
    final state = AppState(
      gamesLoader: () async => sampleGames,
    );
    await state.init();

    await tester.pumpWidget(MyApp(appState: state, autoInit: false));
    await tester.pumpAndSettle();

    expect(find.text('GameVault'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Jelajah'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Switch to Jelajah tab and open Shooter genre route
    await tester.tap(find.text('Jelajah'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Genre Favoritmu'), findsOneWidget);

    await tester.tap(find.text('Shooter'));
    await tester.pumpAndSettle();
    expect(find.text('Genre: Shooter'), findsOneWidget);

    // Navigate back to tabs and open Profil
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Preferensi Platform Default'), findsOneWidget);
    expect(find.text('GameVault Player'), findsOneWidget);

    // Switch to Favorit tab (empty state)
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Favorit'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Game Favorit'), findsOneWidget);

    // Toggle favorite in state and verify Favorit updates
    await state.toggleFavorite(sampleGames.first);
    await tester.pumpAndSettle();
    expect(find.text('Overwatch 2'), findsWidgets);
  });

  testWidgets('GenreGamesPage handles Loading, Error, Retry, and Success',
      (WidgetTester tester) async {
    final state = AppState(gamesLoader: () async => sampleGames);
    await state.init();

    var shouldFail = true;
    late Completer<List<GameModel>> completer;

    await tester.pumpWidget(
      AppStateScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.darkTheme(),
          home: GenreGamesPage(
            genre: 'Shooter',
            gamesLoader: ({
              required String genre,
              required String platform,
              required String sortBy,
            }) {
              completer = Completer<List<GameModel>>();
              return completer.future;
            },
          ),
        ),
      ),
    );

    // Loading state
    expect(find.byType(GameLoadingSkeleton), findsOneWidget);

    // Error state
    if (shouldFail) {
      completer.completeError(Exception('Koneksi terputus'));
    }
    await tester.pumpAndSettle();
    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Koneksi terputus'), findsOneWidget);

    // Retry -> Loading -> Success
    shouldFail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    expect(find.byType(GameLoadingSkeleton), findsOneWidget);

    completer.complete([sampleGames.first]);
    await tester.pumpAndSettle();
    expect(find.text('Overwatch 2'), findsOneWidget);
  });

  testWidgets('GameDetailPage handles Loading, Error, Retry, and Success',
      (WidgetTester tester) async {
    final state = AppState(gamesLoader: () async => sampleGames);
    await state.init();

    late Completer<GameDetailModel> completer;

    await tester.pumpWidget(
      AppStateScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.darkTheme(),
          home: GameDetailPage(
            game: sampleGames.first,
            detailLoader: (id) {
              completer = Completer<GameDetailModel>();
              return completer.future;
            },
          ),
        ),
      ),
    );

    // Loading state
    expect(
      find.text('Memuat detail lengkap, screenshot & spesifikasi...'),
      findsOneWidget,
    );

    // Error state
    completer.completeError(Exception('Server error'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(
      find.text('Detail tambahan gagal dimuat. Periksa koneksi Anda.'),
      findsOneWidget,
    );

    // Retry -> Success state
    await tester.tap(find.text('Ulangi'));
    await tester.pump();
    expect(
      find.text('Memuat detail lengkap, screenshot & spesifikasi...'),
      findsOneWidget,
    );

    completer.complete(
      GameDetailModel(
        game: sampleGames.first,
        status: 'Live',
        description: 'Deskripsi lengkap Overwatch 2 untuk pengujian.',
        minimumSystemRequirements: const SystemRequirements(
          os: 'Windows 10',
          processor: 'Intel Core i3',
          memory: '6 GB RAM',
          graphics: 'GTX 600',
          storage: '50 GB',
        ),
        screenshots: const [],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tentang Game'), findsOneWidget);
    expect(
      find.text('Deskripsi lengkap Overwatch 2 untuk pengujian.'),
      findsOneWidget,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Spesifikasi Minimum'), findsOneWidget);
    expect(find.text('Windows 10'), findsOneWidget);
  });
}
