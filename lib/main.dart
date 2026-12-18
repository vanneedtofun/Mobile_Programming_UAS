import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'view/game_detail_page.dart';
import 'view/genre_games_page.dart';
import 'view/main_shell.dart';
import 'view/routes.dart';
import 'viewmodel/app_state.dart';
import 'viewmodel/app_state_scope.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  final AppState? appState;
  final bool autoInit;

  const MyApp({
    super.key,
    this.appState,
    this.autoInit = true,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = widget.appState ?? AppState();
    if (widget.autoInit) {
      _appState.init();
    }
  }

  @override
  void dispose() {
    if (widget.appState == null) {
      _appState.dispose();
    }
    super.dispose();
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.gameDetail:
        final args = settings.arguments as GameDetailArgs;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => GameDetailPage(
            game: args.game,
            heroTagPrefix: args.heroTagPrefix,
          ),
        );
      case AppRoutes.genreGames:
        final args = settings.arguments as GenreGamesArgs;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => GenreGamesPage(genre: args.genre),
        );
      case AppRoutes.home:
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const MainShell(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: _appState,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'GameVault - Free Games Library',
        theme: AppTheme.darkTheme(),
        initialRoute: AppRoutes.home,
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }
}
