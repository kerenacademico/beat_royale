import '../../domain/entities/beat_note.dart';

class RhythmMatchConfig {
  final int perfectWindowMs;
  final int goodWindowMs;
  final int missThresholdMs;
  final double maxHealth;
  final int notesPerWave;

  const RhythmMatchConfig({
    this.perfectWindowMs = 85,
    this.goodWindowMs = 160,
    this.missThresholdMs = 190,
    this.maxHealth = 100.0,
    this.notesPerWave = 16,
  });
}

class MatchSnapshot {
  final double health;
  final int score;
  final int combo;
  final int maxCombo;
  final int wave;
  final int perfectCount;
  final int goodCount;
  final int missCount;
  final bool isGameOver;
  final bool isVictory;
  final List<BeatNote> notes;

  const MatchSnapshot({
    required this.health,
    required this.score,
    required this.combo,
    required this.maxCombo,
    required this.wave,
    required this.perfectCount,
    required this.goodCount,
    required this.missCount,
    required this.isGameOver,
    required this.isVictory,
    required this.notes,
  });

  MatchSnapshot copyWith({
    double? health,
    int? score,
    int? combo,
    int? maxCombo,
    int? wave,
    int? perfectCount,
    int? goodCount,
    int? missCount,
    bool? isGameOver,
    bool? isVictory,
    List<BeatNote>? notes,
  }) {
    return MatchSnapshot(
      health: health ?? this.health,
      score: score ?? this.score,
      combo: combo ?? this.combo,
      maxCombo: maxCombo ?? this.maxCombo,
      wave: wave ?? this.wave,
      perfectCount: perfectCount ?? this.perfectCount,
      goodCount: goodCount ?? this.goodCount,
      missCount: missCount ?? this.missCount,
      isGameOver: isGameOver ?? this.isGameOver,
      isVictory: isVictory ?? this.isVictory,
      notes: notes ?? this.notes,
    );
  }
}

class RhythmMatchEngine {
  final RhythmMatchConfig config;
  MatchSnapshot _state;

  RhythmMatchEngine({
    required List<BeatNote> initialNotes,
    this.config = const RhythmMatchConfig(),
  }) : _state = MatchSnapshot(
         health: config.maxHealth,
         score: 0,
         combo: 0,
         maxCombo: 0,
         wave: 1,
         perfectCount: 0,
         goodCount: 0,
         missCount: 0,
         isGameOver: false,
         isVictory: false,
         notes: List.unmodifiable(initialNotes),
       );

  MatchSnapshot get state => _state;

  MatchSnapshot completeMatch() {
    if (_state.isGameOver) return _state;
    _state = _state.copyWith(isVictory: true);
    return _state;
  }

  MatchSnapshot registerTap({required int lane, required int currentAudioMs}) {
    if (_state.isGameOver) return _state;

    int? bestIndex;
    int bestDeltaMs = config.goodWindowMs + 1;

    for (var i = 0; i < _state.notes.length; i++) {
      final note = _state.notes[i];
      if (note.isHit || note.lane != lane) continue;
      final delta = (note.targetTimeMs - currentAudioMs).abs();
      if (delta <= config.goodWindowMs && delta < bestDeltaMs) {
        bestDeltaMs = delta;
        bestIndex = i;
      }
    }

    if (bestIndex == null) return _state;

    final rating = bestDeltaMs <= config.perfectWindowMs
        ? HitRating.perfect
        : HitRating.good;
    final updatedNotes = List<BeatNote>.from(_state.notes);
    updatedNotes[bestIndex] = updatedNotes[bestIndex].copyWith(
      isHit: true,
      rating: rating,
    );

    final nextCombo = _state.combo + 1;
    final multiplier = 1 + (nextCombo ~/ 10);
    final basePoints = rating == HitRating.perfect ? 300 : 150;
    final healAmount = rating == HitRating.perfect ? 2.5 : 1.0;

    final updatedHealth = (_state.health + healAmount).clamp(
      0.0,
      config.maxHealth,
    );
    final hitsTotal = _state.perfectCount + _state.goodCount + 1;
    final nextWave = (hitsTotal ~/ config.notesPerWave) + 1;

    _state = _state.copyWith(
      health: updatedHealth,
      score: _state.score + (basePoints * multiplier),
      combo: nextCombo,
      maxCombo: nextCombo > _state.maxCombo ? nextCombo : _state.maxCombo,
      wave: nextWave,
      perfectCount: rating == HitRating.perfect
          ? _state.perfectCount + 1
          : _state.perfectCount,
      goodCount: rating == HitRating.good
          ? _state.goodCount + 1
          : _state.goodCount,
      notes: List.unmodifiable(updatedNotes),
    );

    return _state;
  }

  MatchSnapshot advanceAudioTime(int currentAudioMs) {
    if (_state.isGameOver) return _state;

    var changed = false;
    var missesAdded = 0;
    final updatedNotes = List<BeatNote>.from(_state.notes);

    for (var i = 0; i < updatedNotes.length; i++) {
      final note = updatedNotes[i];
      if (!note.isHit &&
          currentAudioMs - note.targetTimeMs > config.missThresholdMs) {
        updatedNotes[i] = note.copyWith(isHit: true, rating: HitRating.miss);
        missesAdded++;
        changed = true;
      }
    }

    if (!changed) return _state;

    final waveDamageMultiplier = 1.0 + ((_state.wave - 1) * 0.15);
    final damage = 10.0 * missesAdded * waveDamageMultiplier;
    final nextHealth = (_state.health - damage).clamp(0.0, config.maxHealth);

    _state = _state.copyWith(
      health: nextHealth,
      combo: 0,
      missCount: _state.missCount + missesAdded,
      isGameOver: nextHealth <= 0.0,
      notes: List.unmodifiable(updatedNotes),
    );

    return _state;
  }
}
