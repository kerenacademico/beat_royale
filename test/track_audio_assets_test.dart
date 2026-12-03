import 'package:beat_royale/application/providers/game_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog tracks resolve to registered MP3 files', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final tracks = container.read(tracksProvider);

    expect(tracks.map((track) => track.id).toList(), [
      'neon_pulse',
      'midnight_drift',
    ]);

    for (final track in tracks) {
      expect(track.assetPath, 'assets/audio/tracks/${track.id}.mp3');
      final data = await rootBundle.load(track.assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      expect(bytes.length, greaterThan(14));
      expect(String.fromCharCodes(bytes.take(3)), 'ID3');
      final tagSize = bytes[3] >= 4
          ? ((bytes[6] & 0x7f) << 21) |
                ((bytes[7] & 0x7f) << 14) |
                ((bytes[8] & 0x7f) << 7) |
                (bytes[9] & 0x7f)
          : (bytes[6] << 24) | (bytes[7] << 16) | (bytes[8] << 8) | bytes[9];
      final audioOffset = 10 + tagSize + ((bytes[5] & 0x10) == 0 ? 0 : 10);
      var hasMpegAudioFrame = false;
      final scanEnd = (audioOffset + 4096).clamp(0, bytes.length - 4);
      for (var offset = audioOffset; offset <= scanEnd; offset++) {
        if (bytes[offset] != 0xff || (bytes[offset + 1] & 0xe0) != 0xe0) {
          continue;
        }
        final version = (bytes[offset + 1] >> 3) & 0x03;
        final layer = (bytes[offset + 1] >> 1) & 0x03;
        final bitrateIndex = (bytes[offset + 2] >> 4) & 0x0f;
        final sampleRateIndex = (bytes[offset + 2] >> 2) & 0x03;
        if (version != 0x01 &&
            layer != 0 &&
            bitrateIndex != 0 &&
            bitrateIndex != 0x0f &&
            sampleRateIndex != 0x03) {
          hasMpegAudioFrame = true;
          break;
        }
      }
      expect(hasMpegAudioFrame, isTrue);
    }
  });

  test(
    'match note generation can use duration reported by the audio source',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final matcher = container.read(matchControllerProvider.notifier);

      matcher.beginMatch(durationMs: 173531);
      final loadedLength = container.read(matchControllerProvider).notes.length;
      matcher.beginMatch(durationMs: 90000);
      final fallbackLength = container
          .read(matchControllerProvider)
          .notes
          .length;

      expect(loadedLength, greaterThan(fallbackLength));
    },
  );
}
