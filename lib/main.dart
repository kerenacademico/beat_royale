import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/avatar_wardrobe/avatar_wardrobe_screen.dart';
import 'presentation/screens/battle_arena/battle_arena_screen.dart';
import 'presentation/screens/boot/boot_screen.dart';
import 'presentation/screens/home_player/home_player_screen.dart';
import 'presentation/screens/results/results_screen.dart';

final _router = GoRouter(
  initialLocation: '/boot',
  routes: [
    GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ProviderScope(child: BeatRoyaleApp()));
}

class BeatRoyaleApp extends StatelessWidget {
  const BeatRoyaleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Beat Fire Royale',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
