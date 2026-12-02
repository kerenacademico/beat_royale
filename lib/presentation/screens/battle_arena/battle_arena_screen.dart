import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/game_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/beat_note.dart';
import '../../../domain/entities/track.dart';
import '../../../infrastructure/audio/track_audio_player.dart';

class BattleArenaScreen extends ConsumerStatefulWidget {
  const BattleArenaScreen({super.key});

  @override
  ConsumerState<BattleArenaScreen> createState() => _BattleArenaScreenState();
}

class _BattleArenaScreenState extends ConsumerState<BattleArenaScreen>
    with WidgetsBindingObserver {
  late TrackAudioPlayer _audioPlayer;
  late Track _track;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  Duration _position = Duration.zero;
  bool _isLoading = true;
  bool _resumeOnForeground = false;
  bool _resultsOpened = false;
  String? _audioError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _track = ref.read(selectedTrackProvider);
    _audioPlayer = ref.read(trackAudioPlayerProvider);
    ref.read(matchControllerProvider.notifier).beginMatch();
    _positionSubscription = _audioPlayer.positionStream.listen(
      _onPosition,
      onError: _onAudioError,
    );
    _playerStateSubscription = _audioPlayer.playerStateStream.listen(
      _onPlayerState,
      onError: _onAudioError,
    );
    _startPlayback();
  }

  Future<void> _startPlayback() async {
    setState(() {
      _isLoading = true;
      _audioError = null;
    });
    try {
      await _audioPlayer.loadTrack(_track);
      if (!mounted) return;
      _playWithoutWaiting();
      if (mounted) setState(() => _isLoading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _audioError = 'No se pudo cargar la pista "${_track.title}": $error';
        });
      }
    }
  }

  void _onPosition(Duration position) {
    if (!mounted) return;
    setState(() => _position = position);
    ref
        .read(matchControllerProvider.notifier)
        .syncAudioTime(position.inMilliseconds);
    if (ref.read(matchControllerProvider).isGameOver) _openResults();
  }

  void _onPlayerState(PlayerState playerState) {
    if (mounted) setState(() {});
    if (playerState.processingState == ProcessingState.completed) {
      ref
          .read(matchControllerProvider.notifier)
          .syncAudioTime(_track.durationMs);
      ref.read(matchControllerProvider.notifier).completeMatch();
      _openResults();
    }
  }

  void _onAudioError(Object error, StackTrace stackTrace) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _audioError = 'Error de reproducción: $error';
      });
    }
  }

  void _openResults() {
    if (_resultsOpened || !mounted) return;
    _resultsOpened = true;
    context.go('/results');
  }

  Future<void> _togglePlayback() async {
    try {
      if (_audioPlayer.isPlaying) {
        await _audioPlayer.pause();
      } else if (_audioError != null) {
        await _startPlayback();
      } else {
        _playWithoutWaiting();
      }
    } catch (error) {
      _onAudioError(error, StackTrace.current);
    }
  }

  void _playWithoutWaiting() {
    unawaited(
      _audioPlayer.play().catchError((Object error, StackTrace stackTrace) {
        _onAudioError(error, stackTrace);
      }),
    );
  }

  void _pauseWithoutWaiting() {
    unawaited(
      _audioPlayer.pause().catchError((Object error, StackTrace stackTrace) {
        _onAudioError(error, stackTrace);
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _resumeOnForeground = _audioPlayer.isPlaying;
      if (_resumeOnForeground) _pauseWithoutWaiting();
    } else if (state == AppLifecycleState.resumed && _resumeOnForeground) {
      _resumeOnForeground = false;
      _playWithoutWaiting();
    }
  }

  BeatNote? _nextNoteForLane(List<BeatNote> notes, int lane) {
    for (final note in notes) {
      if (!note.isHit && note.lane == lane) return note;
    }
    return null;
  }

  void _tapLane(int lane) {
    ref
        .read(matchControllerProvider.notifier)
        .tapLane(lane, _audioPlayer.position.inMilliseconds);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_positionSubscription?.cancel());
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_audioPlayer.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final match = ref.watch(matchControllerProvider);
    final progress = (_position.inMilliseconds / _track.durationMs)
        .clamp(0.0, 1.0)
        .toDouble();

    return Scaffold(
      appBar: AppBar(
        title: Text('${_track.title} · Onda ${match.wave}'),
        actions: [
          TextButton(onPressed: _openResults, child: const Text('Finalizar')),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: progress,
                color: AppColors.neonCyan,
                minHeight: 10,
              ),
              const SizedBox(height: 8),
              Text(
                '${_formatDuration(_position)} / ${_formatDuration(Duration(milliseconds: _track.durationMs))}',
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Puntos: ${match.score}'),
                  Text('Combo: ${match.combo}x'),
                  Text('Vida: ${match.health.toStringAsFixed(0)}%'),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (match.health / 100).clamp(0.0, 1.0).toDouble(),
                color: match.health > 30
                    ? AppColors.neonCyan
                    : AppColors.neonMagenta,
                minHeight: 8,
              ),
              const Spacer(),
              Text(
                'Toca el carril cuando llegue el beat',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(4, (lane) {
                  final nextNote = _nextNoteForLane(match.notes, lane);
                  final deltaMs = nextNote == null
                      ? null
                      : nextNote.targetTimeMs - _position.inMilliseconds;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton(
                        onPressed: _audioPlayer.isPlaying
                            ? () => _tapLane(lane)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.surfaceElevated,
                          foregroundColor: AppColors.neonCyan,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('C${lane + 1}'),
                            if (deltaMs != null)
                              Text(
                                deltaMs >= 0 ? '+${deltaMs}ms' : '${deltaMs}ms',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              if (_audioError != null) ...[
                Text(
                  _audioError!,
                  style: const TextStyle(color: AppColors.neonMagenta),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              Center(
                child: IconButton.filled(
                  onPressed: _isLoading ? null : _togglePlayback,
                  icon: Icon(
                    _isLoading
                        ? Icons.hourglass_top
                        : _audioPlayer.isPlaying
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  tooltip: _audioPlayer.isPlaying ? 'Pausar' : 'Reanudar',
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
