import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/game_providers.dart';
import '../../../core/assets/game_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/avatar_loadout.dart';
import '../../widgets/avatar_3d/avatar_3d_view.dart';
import '../../widgets/tactical_ui.dart';

class AvatarWardrobeScreen extends ConsumerWidget {
  const AvatarWardrobeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loadout = ref.watch(avatarLoadoutProvider);
    final controller = ref.read(avatarLoadoutProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: TacticalBackdrop(
          assetPath: GameAssets.lobby,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Avatar3DView(
                          loadout: loadout,
                          height: MediaQuery.sizeOf(context).height,
                        ),
                      ),
                      Align(
                        alignment: Alignment.topLeft,
                        child: TacticalButton(
                          label: 'Lobby',
                          icon: Icons.arrow_back,
                          accent: AppColors.neonCyan,
                          compact: true,
                          onPressed: () => context.go('/'),
                        ),
                      ),
                      const Align(
                        alignment: Alignment.bottomLeft,
                        child: TacticalPanel(
                          accent: AppColors.neonMagenta,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            'AVATAR 3D  ·  PREVIEW DE EQUIPAMIENTO',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.checkroom,
                            color: AppColors.neonCyan,
                            size: 23,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'CAMERINO DE COMBATE',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'ELIGE TU EQUIPAMIENTO',
                        style: TextStyle(
                          color: AppColors.neonAmber,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        flex: 6,
                        child: Row(
                          children: [
                            Expanded(
                              child: _WardrobeCard(
                                assetPath: GameAssets.streetNeon,
                                label: 'STREET NEON',
                                selected: loadout.outfitId == 'street_neon',
                                onTap: () => _selectOutfit(
                                  controller,
                                  loadout,
                                  'street_neon',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WardrobeCard(
                                assetPath: GameAssets.cyberRunner,
                                label: 'CYBER RUNNER',
                                selected: loadout.outfitId == 'cyber_runner',
                                onTap: () => _selectOutfit(
                                  controller,
                                  loadout,
                                  'cyber_runner',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WardrobeCard(
                                assetPath: GameAssets.nightDj,
                                label: 'NIGHT DJ',
                                selected: loadout.outfitId == 'night_dj',
                                onTap: () => _selectOutfit(
                                  controller,
                                  loadout,
                                  'night_dj',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'ACCESORIOS',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Expanded(
                        flex: 4,
                        child: Row(
                          children: [
                            Expanded(
                              child: _WardrobeCard(
                                assetPath: GameAssets.visorPulse,
                                label: 'VISOR PULSE',
                                selected: loadout.accessoryId == 'visor_pulse',
                                onTap: () => _selectAccessory(
                                  controller,
                                  loadout,
                                  'visor_pulse',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WardrobeCard(
                                assetPath: GameAssets.headphones,
                                label: 'HEADPHONES',
                                selected: loadout.accessoryId == 'headphones',
                                onTap: () => _selectAccessory(
                                  controller,
                                  loadout,
                                  'headphones',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TacticalPanel(
                                accent: AppColors.neonMagenta,
                                padding: const EdgeInsets.all(8),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.animation,
                                      color: AppColors.neonMagenta,
                                      size: 20,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'SIN CLIPS DE ANIMACIÓN EN ESTE GLB',
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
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

  void _selectOutfit(
    AvatarLoadoutNotifier controller,
    AvatarLoadout loadout,
    String outfitId,
  ) {
    controller.updateLoadout(loadout.copyWith(outfitId: outfitId));
  }

  void _selectAccessory(
    AvatarLoadoutNotifier controller,
    AvatarLoadout loadout,
    String accessoryId,
  ) {
    controller.updateLoadout(loadout.copyWith(accessoryId: accessoryId));
  }
}

class _WardrobeCard extends StatelessWidget {
  final String assetPath;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WardrobeCard({
    required this.assetPath,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.neonAmber : AppColors.neonCyan;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: TacticalPanel(
          accent: accent,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Expanded(
                child: GameAssetImage(
                  assetPath: assetPath,
                  cacheWidth: 640,
                  fit: BoxFit.cover,
                  fallbackIcon: Icons.checkroom,
                  fallbackLabel: 'PREVIEW NO DISPONIBLE',
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                color: AppColors.background.withValues(alpha: 0.9),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? AppColors.neonAmber
                        : AppColors.textPrimary,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
