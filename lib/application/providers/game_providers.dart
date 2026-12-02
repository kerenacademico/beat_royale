import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      bpm: 128,
      durationMs: 90000,
    ),
    Track(
      id: 'midnight_drift',
      title: 'Midnight Drift',
      artist: 'Beat Royale OST',
      assetPath: 'assets/audio/tracks/midnight_drift.mp3',
      bpm: 140,
      durationMs: 105000,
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
      baseModelAsset: 'assets/models/avatar/base/avatar_base.glb',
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
    _engine = RhythmMatchEngine(initialNotes: _notesFor(track));
    return _engine.state;
  }

  void beginMatch() {
    final track = ref.read(selectedTrackProvider);
    _engine = RhythmMatchEngine(initialNotes: _notesFor(track));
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

  List<BeatNote> _notesFor(Track track) {
    final firstBeatMs = (track.msPerBeat * 2).round();
    final noteCount = ((track.durationMs - firstBeatMs) / track.msPerBeat)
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
