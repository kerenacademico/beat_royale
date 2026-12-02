import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/avatar_wardrobe/avatar_wardrobe_screen.dart';
import 'presentation/screens/battle_arena/battle_arena_screen.dart';
import 'presentation/screens/home_player/home_player_screen.dart';
import 'presentation/screens/results/results_screen.dart';

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomePlayerScreen()),
    GoRoute(
      path: '/wardrobe',
      builder: (context, state) => const AvatarWardrobeScreen(),
    ),
    GoRoute(
      path: '/arena',
      builder: (context, state) => const BattleArenaScreen(),
    ),
    GoRoute(
      path: '/results',
      builder: (context, state) => const ResultsScreen(),
    ),
  ],
);

void main() {
  runApp(const ProviderScope(child: BeatRoyaleApp()));
}

class BeatRoyaleApp extends StatelessWidget {
  const BeatRoyaleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Beat Royale',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
