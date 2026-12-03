import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/assets/game_assets.dart';
import '../../domain/entities/avatar_loadout.dart';
import '../../domain/entities/beat_note.dart';
import '../../domain/entities/track.dart';
import '../../infrastructure/audio/track_audio_player.dart';
import '../game_engine/rhythm_match_engine.dart';

final tracksProvider = Provider<List<Track>>((ref) {
  return const [
    Track(
      id: 'neon_pulse',
      title: 'Neon Pulse',
      artist: 'Sonora Lab',
      assetPath: 'assets/audio/tracks/neon_pulse.mp3',
      coverAsset: GameAssets.neonPulseCover,
      bpm: 128,
      durationMs: 173531,
    ),
    Track(
      id: 'midnight_drift',
      title: 'Midnight Drift',
      artist: 'Beat Royale OST',
      assetPath: 'assets/audio/tracks/midnight_drift.mp3',
      coverAsset: GameAssets.midnightDriftCover,
      bpm: 140,
      durationMs: 175230,
    ),
  ];
});

class SelectedTrackNotifier extends Notifier<Track> {
  @override
  Track build() => ref.watch(tracksProvider).first;

  void select(Track track) {
    state = track;
  }
}

final selectedTrackProvider = NotifierProvider<SelectedTrackNotifier, Track>(
  SelectedTrackNotifier.new,
);

class AvatarLoadoutNotifier extends Notifier<AvatarLoadout> {
  @override
  AvatarLoadout build() {
    return const AvatarLoadout(
      baseModelAsset: GameAssets.avatar,
      outfitId: 'street_neon',
      accessoryId: 'visor_pulse',
      idleAnimation: 'Idle',
      danceAnimation: 'Dance',
    );
  }

  void updateLoadout(AvatarLoadout loadout) {
    state = loadout;
  }
}

final avatarLoadoutProvider =
    NotifierProvider<AvatarLoadoutNotifier, AvatarLoadout>(
      AvatarLoadoutNotifier.new,
    );

final trackAudioPlayerProvider = Provider<TrackAudioPlayer>((ref) {
  final player = TrackAudioPlayer();
  ref.onDispose(player.dispose);
  return player;
});

class MatchController extends Notifier<MatchSnapshot> {
  late RhythmMatchEngine _engine;

  @override
  MatchSnapshot build() {
    final track = ref.watch(selectedTrackProvider);
    _engine = RhythmMatchEngine(initialNotes: _notesFor(track), bpm: track.bpm);
    return _engine.state;
  }

  void beginMatch({int? durationMs}) {
    final track = ref.read(selectedTrackProvider);
    _engine = RhythmMatchEngine(
      initialNotes: _notesFor(track, durationMs: durationMs),
      bpm: track.bpm,
    );
    state = _engine.state;
  }

  void tapLane(int lane, int currentAudioMs) {
    state = _engine.registerTap(lane: lane, currentAudioMs: currentAudioMs);
  }

  void syncAudioTime(int currentAudioMs) {
    state = _engine.advanceAudioTime(currentAudioMs);
  }

  void completeMatch() {
    state = _engine.completeMatch();
  }

  List<BeatNote> _notesFor(Track track, {int? durationMs}) {
    final firstBeatMs = (track.msPerBeat * 2).round();
    final noteCount =
        (((durationMs ?? track.durationMs) - firstBeatMs) / track.msPerBeat)
            .floor()
            .clamp(0, 10000)
            .toInt();

    return List.generate(noteCount, (index) {
      return BeatNote(
        id: '${track.id}_$index',
        lane: index % 4,
        targetTimeMs: firstBeatMs + (index * track.msPerBeat).round(),
      );
    });
  }
}

final matchControllerProvider =
    NotifierProvider<MatchController, MatchSnapshot>(MatchController.new);
