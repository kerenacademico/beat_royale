import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/combat_providers.dart';
import '../../../core/assets/game_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/combat_match.dart';
import '../../widgets/tactical_ui.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final match = ref.watch(combatControllerProvider);
    final isVictory = match.phase == BattlePhase.victory;
    final isDuel = match.mode == GameMode.bandDuel;
    final badge = isVictory ? GameAssets.victoryBadge : GameAssets.rankBadge;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: TacticalBackdrop(
          assetPath: GameAssets.arena,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: TacticalPanel(
                    accent: isVictory
                        ? AppColors.neonAmber
                        : AppColors.neonMagenta,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: GameAssetImage(
                            assetPath: badge,
                            fit: BoxFit.contain,
                            cacheWidth: 480,
                            fallbackIcon: isVictory
                                ? Icons.emoji_events
                                : Icons.shield,
                            fallbackLabel: 'BADGE DE RANGO',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isVictory ? 'VICTORIA' : 'ELIMINADO',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isVictory
                                ? AppColors.neonAmber
                                : AppColors.neonMagenta,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          match.message,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'REPORTE DE BATALLA',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.7,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDuel
                            ? 'DUELO DE BANDAS · PRIMERO A 3 RONDAS'
                            : 'SOBREVIVIR · ZONA ${match.zonePhase}',
                        style: const TextStyle(
                          color: AppColors.neonCyan,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: GridView.count(
                          crossAxisCount: 2,
                          mainAxisSpacing: 9,
                          crossAxisSpacing: 9,
                          childAspectRatio: 2.45,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            _ResultCard(
                              label: isDuel ? 'RONDA GANADA' : 'BAJAS',
                              value: isDuel
                                  ? '${match.team0Rounds} - ${match.team1Rounds}'
                                  : '${match.kills}',
                              icon: isDuel ? Icons.groups : Icons.gps_fixed,
                            ),
                            _ResultCard(
                              label: 'ARMA EQUIPADA',
                              value:
                                  instrumentCatalog[match
                                          .player
                                          .equippedWeapon]!
                                      .name,
                              icon: Icons.graphic_eq,
                            ),
                            _ResultCard(
                              label: 'SUPERVIVENCIA',
                              value: '${match.player.health.round()} HP',
                              icon: Icons.favorite,
                            ),
                            _ResultCard(
                              label: 'BOTÍN',
                              value:
                                  '${match.player.weapons.length} INSTRUMENTOS',
                              icon: Icons.backpack,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TacticalButton(
                              label: 'VOLVER AL LOBBY',
                              icon: Icons.home,
                              accent: AppColors.neonCyan,
                              compact: true,
                              onPressed: () => context.go('/'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TacticalButton(
                              label: 'JUGAR OTRA VEZ',
                              icon: Icons.refresh,
                              accent: AppColors.neonAmber,
                              onPressed: () => context.go('/arena'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ResultCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TacticalPanel(
      accent: AppColors.neonCyan,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Icon(icon, size: 23, color: AppColors.neonCyan),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
