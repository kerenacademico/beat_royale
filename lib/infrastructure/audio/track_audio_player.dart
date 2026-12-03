import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../domain/entities/track.dart';

class TrackAudioPlayer {
  final AudioPlayer _player = AudioPlayer();

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Duration get position => _player.position;
  bool get isPlaying => _player.playing;

  Future<Duration?> loadTrack(Track track) async {
    await _player.stop();
    return _player.setAsset(track.assetPath);
  }

  Future<void> play() => _player.play();

  Future<void> pause() => _player.pause();

  Future<void> stop() => _player.stop();

  void dispose() {
    unawaited(_player.dispose());
  }
}
