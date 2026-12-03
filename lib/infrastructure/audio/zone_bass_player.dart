import 'dart:async';

import 'package:just_audio/just_audio.dart';

class ZoneBassPlayer {
  final AudioPlayer _player = AudioPlayer();
  bool _isLoaded = false;

  Future<void> playPulse() async {
    if (!_isLoaded) {
      await _player.setAsset('assets/audio/sfx/zone_bass.wav');
      await _player.setVolume(0.65);
      _isLoaded = true;
    }
    await _player.seek(Duration.zero);
    await _player.play();
  }

  void dispose() {
    unawaited(_player.dispose());
  }
}
