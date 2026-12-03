import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/combat_providers.dart';
import '../../../application/providers/game_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/combat_match.dart';
import '../../../domain/entities/track.dart';
import '../../widgets/avatar_3d/avatar_3d_view.dart';
import '../../widgets/tactical_ui.dart';

class HomePlayerScreen extends ConsumerWidget {
  const HomePlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(tracksProvider);
    final selectedTrack = ref.watch(selectedTrackProvider);
    final selectedMode = ref.watch(selectedGameModeProvider);
    final loadout = ref.watch(avatarLoadoutProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: TacticalBackdrop(
          assetPath: 'assets/images/ui/backgrounds/lobby_stage_bg.jpg',
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Avatar3DView(
                              loadout: loadout,
                              height: constraints.maxHeight,
                            ),
                          ),
                          const Positioned(
                            top: 0,
                            left: 0,
                            child: _PlayerStatus(),
                          ),
                          Positioned(
                            left: 0,
                            bottom: 0,
                            child: TacticalPanel(
                              accent: AppColors.neonCyan,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.shield_outlined,
                                    size: 18,
                                    color: AppColors.neonCyan,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    selectedMode == GameMode.bandDuel
                                        ? 'DUELO DE BANDAS  ·  4v4'
                                        : 'SOBREVIVIR  ·  BATTLE ROYALE',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.graphic_eq,
                                color: AppColors.neonCyan,
                                size: 25,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'BEAT FIRE ROYALE',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'INSTRUMENTOS LISTOS. ZONA HOSTIL.',
                            style: TextStyle(
                              color: AppColors.neonMagenta,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _ModeCard(
                                  title: 'DUELO DE BANDAS',
                                  subtitle: '4v4 · PRIMERO A 3',
                                  icon: Icons.groups,
                                  selected: selectedMode == GameMode.bandDuel,
                                  onTap: () => ref
                                      .read(selectedGameModeProvider.notifier)
                                      .select(GameMode.bandDuel),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ModeCard(
                                  title: 'SOBREVIVIR',
                                  subtitle: 'AÉREO · LOOT · ZONA',
                                  icon: Icons.flight_takeoff,
                                  selected: selectedMode == GameMode.survive,
                                  onTap: () => ref
                                      .read(selectedGameModeProvider.notifier)
                                      .select(GameMode.survive),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'SELECCIONA TU TRACK',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              _TrackMetadata(track: selectedTrack),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Row(
                              children: [
                                for (
                                  var index = 0;
                                  index < tracks.length;
                                  index++
                                ) ...[
                                  if (index > 0) const SizedBox(width: 10),
                                  Expanded(
                                    child: _TrackCard(
                                      track: tracks[index],
                                      selected:
                                          selectedTrack.id == tracks[index].id,
                                      onTap: () => ref
                                          .read(selectedTrackProvider.notifier)
                                          .select(tracks[index]),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TacticalButton(
                                  label: 'Camerino',
                                  icon: Icons.checkroom,
                                  accent: AppColors.neonCyan,
                                  compact: true,
                                  onPressed: () => context.go('/wardrobe'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TacticalButton(
                                  label: selectedMode == GameMode.bandDuel
                                      ? 'JUGAR DUELO'
                                      : 'SALTAR AL MAPA',
                                  icon: selectedMode == GameMode.bandDuel
                                      ? Icons.sports_esports
                                      : Icons.flash_on,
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
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PlayerStatus extends StatelessWidget {
  const _PlayerStatus();

  @override
  Widget build(BuildContext context) {
    return const TacticalPanel(
      accent: AppColors.neonAmber,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.neonAmber,
            child: Icon(Icons.person, color: AppColors.background, size: 19),
          ),
          SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PLAYER 001',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'INVITADO LOCAL  ·  BOTS',
                style: TextStyle(
                  color: AppColors.neonCyan,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.neonAmber : AppColors.neonCyan;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: TacticalPanel(
            accent: color,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 7,
                          fontWeight: FontWeight.w800,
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
}

class _TrackMetadata extends StatelessWidget {
  final Track track;

  const _TrackMetadata({required this.track});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.music_note, size: 14, color: AppColors.neonAmber),
        const SizedBox(width: 4),
        Text(
          '${track.bpm.toStringAsFixed(0)} BPM',
          style: const TextStyle(
            color: AppColors.neonAmber,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _TrackCard extends StatelessWidget {
  final Track track;
  final bool selected;
  final VoidCallback onTap;

  const _TrackCard({
    required this.track,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.neonAmber : AppColors.neonCyan;
    return Semantics(
      button: true,
      selected: selected,
      label: '${track.title}, ${track.bpm.toStringAsFixed(0)} BPM',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: TacticalPanel(
            accent: accent,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GameAssetImage(
                        assetPath: track.coverAsset,
                        cacheWidth: 720,
                        fallbackIcon: Icons.album,
                        fallbackLabel: 'CARÁTULA NO DISPONIBLE',
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppColors.background.withValues(alpha: 0.92),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          selected ? Icons.radio_button_checked : Icons.circle,
                          size: 18,
                          color: accent,
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 8,
                        child: Text(
                          track.title.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.speed,
                        color: AppColors.neonCyan,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${track.bpm.toStringAsFixed(0)} BPM  ·  ${(track.durationMs / 1000).round()}s',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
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
}
