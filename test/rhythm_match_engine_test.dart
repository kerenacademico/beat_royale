import 'package:beat_royale/application/game_engine/rhythm_match_engine.dart';
import 'package:beat_royale/domain/entities/beat_note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RhythmMatchEngine', () {
    test('advances survival waves from BPM and audio position', () {
      final engine = RhythmMatchEngine(
        initialNotes: const [],
        bpm: 120,
        config: const RhythmMatchConfig(notesPerWave: 4),
      );

      expect(engine.advanceAudioTime(1999).wave, 1);
      expect(engine.advanceAudioTime(2000).wave, 2);
    });

    test('perfect hits build combo and recharge shield', () {
      final engine = RhythmMatchEngine(
        initialNotes: const [
          BeatNote(id: 'beat-1', lane: 1, targetTimeMs: 1000),
        ],
        bpm: 120,
      );

      final state = engine.registerTap(lane: 1, currentAudioMs: 1000);

      expect(state.perfectCount, 1);
      expect(state.score, 300);
      expect(state.combo, 1);
      expect(state.shield, 7);
      expect(state.feedbackRating, HitRating.perfect);
      expect(state.feedbackLane, 1);
    });

    test('misses consume shield before health and reset the combo', () {
      final engine = RhythmMatchEngine(
        initialNotes: const [
          BeatNote(id: 'beat-1', lane: 0, targetTimeMs: 1000),
          BeatNote(id: 'beat-2', lane: 1, targetTimeMs: 1500),
        ],
        bpm: 120,
      );
      engine.registerTap(lane: 0, currentAudioMs: 1000);

      final state = engine.advanceAudioTime(1700);

      expect(state.missCount, 1);
      expect(state.combo, 0);
      expect(state.shield, 0);
      expect(state.health, 98);
      expect(state.feedbackRating, HitRating.miss);
      expect(state.feedbackLane, 1);
    });

    test(
      'an off-beat tap reports an immediate miss without consuming a note',
      () {
        final engine = RhythmMatchEngine(
          initialNotes: const [
            BeatNote(id: 'beat-1', lane: 0, targetTimeMs: 1000),
          ],
          bpm: 120,
        );

        final state = engine.registerTap(lane: 2, currentAudioMs: 1000);

        expect(state.feedbackRating, HitRating.miss);
        expect(state.missCount, 1);
        expect(state.health, 95);
        expect(state.notes.single.isHit, isFalse);
      },
    );
  });
}
