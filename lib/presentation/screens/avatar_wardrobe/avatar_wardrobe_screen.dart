import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/game_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/avatar_3d/avatar_3d_view.dart';

class AvatarWardrobeScreen extends ConsumerWidget {
  const AvatarWardrobeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loadout = ref.watch(avatarLoadoutProvider);
    final loadoutController = ref.read(avatarLoadoutProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        title: const Text('Camerino 3D'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Avatar3DView(loadout: loadout, height: 300),
            const SizedBox(height: 20),
            Text('Atuendo', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['street_neon', 'cyber_runner', 'night_dj'].map((
                outfit,
              ) {
                return ChoiceChip(
                  label: Text(outfit),
                  selected: loadout.outfitId == outfit,
                  onSelected: (_) => loadoutController.updateLoadout(
                    loadout.copyWith(outfitId: outfit),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text('Accesorio', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['none', 'visor_pulse', 'headphones'].map((accessory) {
                return ChoiceChip(
                  label: Text(accessory == 'none' ? 'Ninguno' : accessory),
                  selected: loadout.accessoryId == accessory,
                  onSelected: (_) => loadoutController.updateLoadout(
                    loadout.copyWith(accessoryId: accessory),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => loadoutController.updateLoadout(
                loadout.copyWith(
                  idleAnimation: loadout.idleAnimation == loadout.danceAnimation
                      ? 'Idle'
                      : loadout.danceAnimation,
                ),
              ),
              icon: const Icon(Icons.animation, color: AppColors.neonCyan),
              label: Text(
                loadout.idleAnimation == loadout.danceAnimation
                    ? 'Reproducir pose idle'
                    : 'Reproducir baile',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
