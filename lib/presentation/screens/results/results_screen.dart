import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/game_providers.dart';
import '../../../core/theme/app_theme.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final match = ref.watch(matchControllerProvider);
    final hitCount = match.perfectCount + match.goodCount;
    final totalNotes = hitCount + match.missCount;
    final accuracy = totalNotes == 0
        ? 0.0
        : (hitCount / totalNotes * 100).roundToDouble();

    return Scaffold(
      appBar: AppBar(title: const Text('Resultados')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                match.isGameOver ? Icons.heart_broken : Icons.emoji_events,
                size: 64,
                color: match.isGameOver
                    ? AppColors.neonMagenta
                    : AppColors.neonAmber,
              ),
              const SizedBox(height: 12),
              Text(
                match.isGameOver
                    ? 'Eliminado'
                    : match.isVictory
                    ? '¡Victoria!'
                    : 'Partida finalizada',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 24),
              _ResultRow(label: 'Puntaje final', value: '${match.score}'),
              _ResultRow(label: 'Precisión', value: '$accuracy%'),
              _ResultRow(label: 'Combo máximo', value: '${match.maxCombo}x'),
              _ResultRow(label: 'Onda alcanzada', value: '${match.wave}'),
              const SizedBox(height: 12),
              Text(
                'Perfect: ${match.perfectCount} · Good: ${match.goodCount} · Miss: ${match.missCount}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => context.go('/arena'),
                icon: const Icon(Icons.replay),
                label: const Text('Reintentar'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.go('/'),
                child: const Text('Volver al Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label), Text(value)],
      ),
    );
  }
}
