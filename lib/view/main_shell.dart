import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../viewmodel/app_state_scope.dart';
import 'explore_page.dart';
import 'favorites_page.dart';
import 'home_page.dart';
import 'profile_page.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final favCount = appState.favoriteCount;

    final pages = [
      HomePage(onOpenExplore: () => _switchTab(1)),
      const ExplorePage(),
      FavoritesPage(onBrowseGames: () => _switchTab(1)),
      const ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.cardBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _switchTab,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.sports_esports_outlined),
              selectedIcon: Icon(Icons.sports_esports_rounded),
              label: 'Discover',
            ),
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Jelajah',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: favCount > 0,
                backgroundColor: AppColors.accentCoral,
                textColor: Colors.white,
                label: Text('$favCount'),
                child: const Icon(Icons.favorite_outline_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: favCount > 0,
                backgroundColor: AppColors.accentCoral,
                textColor: Colors.white,
                label: Text('$favCount'),
                child: const Icon(Icons.favorite_rounded),
              ),
              label: 'Favorit',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
