import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/game_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/track.dart';
import '../../widgets/avatar_3d/avatar_3d_view.dart';

class HomePlayerScreen extends ConsumerWidget {
  const HomePlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(tracksProvider);
    final selectedTrack = ref.watch(selectedTrackProvider);
    final loadout = ref.watch(avatarLoadoutProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('BEAT ROYALE'),
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/wardrobe'),
            icon: const Icon(Icons.checkroom, color: AppColors.neonCyan),
            label: const Text('Camerino'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: Avatar3DView(loadout: loadout, height: 300),
                ),
              ),
              Text(
                'Pista activa',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<Track>(
                initialValue: selectedTrack,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.music_note),
                ),
                items: tracks
                    .map(
                      (track) => DropdownMenuItem<Track>(
                        value: track,
                        child: Text(
                          '${track.title} · ${track.bpm.toStringAsFixed(0)} BPM',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (track) {
                  if (track != null) {
                    ref.read(selectedTrackProvider.notifier).select(track);
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                '${selectedTrack.artist} · ${(selectedTrack.durationMs / 1000).round()} s',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.neonMagenta,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => context.go('/arena'),
                icon: const Icon(Icons.flash_on),
                label: const Text('ENTRAR A LA ARENA'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
