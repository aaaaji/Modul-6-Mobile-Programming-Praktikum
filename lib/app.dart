import 'package:flutter/material.dart';

import 'data/recipe_repository.dart';
import 'models/recipe.dart';
import 'screens/detail_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/timer_screen.dart';
import 'theme/app_palette.dart';
import 'services/api_service.dart';
import 'services/timer_notification_service.dart';
import 'screens/login_screen.dart';

class TemanMemasakApp extends StatefulWidget {
  const TemanMemasakApp({super.key, this.api});
  final ApiService? api;

  @override
  State<TemanMemasakApp> createState() => _TemanMemasakAppState();
}

class _TemanMemasakAppState extends State<TemanMemasakApp> {
  late Future<List<Recipe>> _recipeFuture;
  late final ApiService _api = widget.api ?? ApiService();
  bool _loggedIn = false;
  final ValueNotifier<Set<String>> _favorites = ValueNotifier(<String>{});

  @override
  void dispose() {
    _api.close();
    _favorites.dispose();
    super.dispose();
  }

  void _toggleFavorite(String recipeId) {
    final updated = <String>{..._favorites.value};
    if (updated.contains(recipeId)) {
      updated.remove(recipeId);
    } else {
      updated.add(recipeId);
    }
    _favorites.value = updated;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Teman Memasak',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppPalette.primary),
        scaffoldBackgroundColor: AppPalette.background,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: AppPalette.ink,
              displayColor: AppPalette.ink,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppPalette.background,
          surfaceTintColor: Colors.transparent,
          foregroundColor: AppPalette.ink,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppPalette.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      ),
      home: !_loggedIn ? LoginScreen(api: _api, onLoggedIn: () {
        setState(() {
          _recipeFuture = RecipeRepository(_api).loadRecipes();
          _loggedIn = true;
        });
      }) : FutureBuilder<List<Recipe>>(
        future: _recipeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: AppPalette.primary)),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 48, color: AppPalette.primary),
                      const SizedBox(height: 12),
                      Text('Resep belum berhasil dimuat. ${snapshot.error ?? ''}'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => setState(() {
                          _recipeFuture = RecipeRepository(_api).loadRecipes();
                        }),
                        child: const Text('Coba lagi'),
                      ),
                      TextButton(onPressed: () async {
                        try { await _api.logout(); } catch (_) {}
                        if (mounted) setState(() => _loggedIn = false);
                      }, child: const Text('Kembali ke login')),
                    ],
                  ),
                ),
              ),
            );
          }
          return MainShell(
            username: _api.username!,
            onLogout: () async {
              try { await _api.logout(); } catch (_) { /* Sesi lokal tetap dihapus. */ }
              await TimerNotificationService.cancel();
              if (!mounted) return;
              setState(() { _loggedIn = false; _favorites.value = <String>{}; });
            },
            recipes: snapshot.data!,
            favorites: _favorites,
            onFavoriteToggle: _toggleFavorite,
          );
        },
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.recipes,
    required this.username,
    required this.onLogout,
    required this.favorites,
    required this.onFavoriteToggle,
  });

  final String username;
  final Future<void> Function() onLogout;
  final List<Recipe> recipes;
  final ValueNotifier<Set<String>> favorites;
  final ValueChanged<String> onFavoriteToggle;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _timerKey = GlobalKey<TimerScreenState>();
  bool _loggingOut = false;
  int _selectedIndex = 0;
  String _browseCategory = 'Semua';
  String _browseQuery = '';
  int _browseVersion = 0;

  void _openExplore(String category, String query) {
    setState(() {
      _browseCategory = category;
      _browseQuery = query;
      _browseVersion++;
      _selectedIndex = 1;
    });
  }

  Future<void> _startCooking(Recipe recipe) async {
    if (_timerKey.currentState?.hasSession ?? false) {
      final replace = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: const Text('Ganti timer memasak?'),
        content: const Text('Timer sebelumnya akan dihentikan dan diganti dengan menu ini.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ganti'))],
      ));
      if (replace != true || !mounted) return;
    }
    Navigator.of(context).pop();
    setState(() => _selectedIndex = 3);
    _timerKey.currentState?.startRecipe(recipe);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Keluar dari akun?'),
      content: const Text('Timer memasak akan dihentikan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar'))],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => _loggingOut = true);
    _timerKey.currentState?.stopSession();
    await widget.onLogout();
  }

  void _openRecipe(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => DetailScreen(
          recipe: recipe,
          onStartCooking: () => _startCooking(recipe),
          favorites: widget.favorites,
          onFavoriteToggle: widget.onFavoriteToggle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Halo, ${widget.username}', style: const TextStyle(fontSize: 16)),
        actions: [IconButton(tooltip: 'Keluar', onPressed: _loggingOut ? null : _logout,
          icon: const Icon(Icons.logout))]),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            recipes: widget.recipes,
            favorites: widget.favorites,
            onFavoriteToggle: widget.onFavoriteToggle,
            onRecipeTap: _openRecipe,
            onExplore: _openExplore,
          ),
          ExploreScreen(
            key: ValueKey(_browseVersion),
            recipes: widget.recipes,
            initialCategory: _browseCategory,
            initialQuery: _browseQuery,
            favorites: widget.favorites,
            onFavoriteToggle: widget.onFavoriteToggle,
            onRecipeTap: _openRecipe,
          ),
          FavoritesScreen(
            recipes: widget.recipes,
            favorites: widget.favorites,
            onFavoriteToggle: widget.onFavoriteToggle,
            onRecipeTap: _openRecipe,
            onExplore: () => _openExplore('Semua', ''),
          ),
          TimerScreen(key: _timerKey, recipes: widget.recipes),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppPalette.line)),
        ),
        child: NavigationBar(
          backgroundColor: Colors.white,
          indicatorColor: AppPalette.peach,
          surfaceTintColor: Colors.transparent,
          selectedIndex: _selectedIndex,
          height: 74,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (index) => setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: AppPalette.primary),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded, color: AppPalette.primary),
              label: 'Jelajahi',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded, color: AppPalette.primary),
              label: 'Favorit',
            ),
            NavigationDestination(
              icon: Icon(Icons.timer_outlined),
              selectedIcon: Icon(Icons.timer_rounded, color: AppPalette.primary),
              label: 'Timer',
            ),
          ],
        ),
      ),
    );
  }
}
