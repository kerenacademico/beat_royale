import 'dart:math' as math;

import '../../domain/entities/beat_note.dart';

class RhythmMatchConfig {
  final int perfectWindowMs;
  final int goodWindowMs;
  final int missThresholdMs;
  final int minimumPerfectWindowMs;
  final int windowReductionPerWaveMs;
  final int notesPerWave;
  final double maxHealth;
  final double maxShield;
  final double damagePerMiss;
  final double damageIncreasePerWave;
  final double perfectHeal;
  final double goodHeal;
  final double perfectShield;
  final double goodShield;
  final double offBeatDamage;

  const RhythmMatchConfig({
    this.perfectWindowMs = 85,
    this.goodWindowMs = 160,
    this.missThresholdMs = 190,
    this.minimumPerfectWindowMs = 55,
    this.windowReductionPerWaveMs = 3,
    this.notesPerWave = 16,
    this.maxHealth = 100,
    this.maxShield = 100,
    this.damagePerMiss = 9,
    this.damageIncreasePerWave = 0.18,
    this.perfectHeal = 2.5,
    this.goodHeal = 1,
    this.perfectShield = 7,
    this.goodShield = 3,
    this.offBeatDamage = 5,
  }) : assert(notesPerWave > 0),
       assert(maxHealth > 0),
       assert(maxShield >= 0);
}

class MatchSnapshot {
  final double health;
  final double shield;
  final int score;
  final int combo;
  final int maxCombo;
  final int wave;
  final int positionMs;
  final int perfectCount;
  final int goodCount;
  final int missCount;
  final bool isGameOver;
  final bool isVictory;
  final HitRating? feedbackRating;
  final int? feedbackLane;
  final int feedbackSequence;
  final List<BeatNote> notes;

  const MatchSnapshot({
    required this.health,
    required this.shield,
    required this.score,
    required this.combo,
    required this.maxCombo,
    required this.wave,
    required this.positionMs,
    required this.perfectCount,
    required this.goodCount,
    required this.missCount,
    required this.isGameOver,
    required this.isVictory,
    required this.feedbackRating,
    required this.feedbackLane,
    required this.feedbackSequence,
    required this.notes,
  });

  MatchSnapshot copyWith({
    double? health,
    double? shield,
    int? score,
    int? combo,
    int? maxCombo,
    int? wave,
    int? positionMs,
    int? perfectCount,
    int? goodCount,
    int? missCount,
    bool? isGameOver,
    bool? isVictory,
    HitRating? feedbackRating,
    int? feedbackLane,
    int? feedbackSequence,
    List<BeatNote>? notes,
  }) {
    return MatchSnapshot(
      health: health ?? this.health,
      shield: shield ?? this.shield,
      score: score ?? this.score,
      combo: combo ?? this.combo,
      maxCombo: maxCombo ?? this.maxCombo,
      wave: wave ?? this.wave,
      positionMs: positionMs ?? this.positionMs,
      perfectCount: perfectCount ?? this.perfectCount,
      goodCount: goodCount ?? this.goodCount,
      missCount: missCount ?? this.missCount,
      isGameOver: isGameOver ?? this.isGameOver,
      isVictory: isVictory ?? this.isVictory,
      feedbackRating: feedbackRating ?? this.feedbackRating,
      feedbackLane: feedbackLane ?? this.feedbackLane,
      feedbackSequence: feedbackSequence ?? this.feedbackSequence,
      notes: notes ?? this.notes,
    );
  }
}

class _TimingWindows {
  final int perfect;
  final int good;
  final int miss;

  const _TimingWindows({
    required this.perfect,
    required this.good,
    required this.miss,
  });
}

class RhythmMatchEngine {
  final RhythmMatchConfig config;
  final double bpm;
  MatchSnapshot _state;

  RhythmMatchEngine({
    required List<BeatNote> initialNotes,
    required this.bpm,
    this.config = const RhythmMatchConfig(),
  }) : assert(bpm > 0),
       _state = MatchSnapshot(
         health: config.maxHealth,
         shield: 0,
         score: 0,
         combo: 0,
         maxCombo: 0,
         wave: 1,
         positionMs: 0,
         perfectCount: 0,
         goodCount: 0,
         missCount: 0,
         isGameOver: false,
         isVictory: false,
         feedbackRating: null,
         feedbackLane: null,
         feedbackSequence: 0,
         notes: List.unmodifiable(initialNotes),
       );

  MatchSnapshot get state => _state;

  MatchSnapshot completeMatch() {
    if (_state.isGameOver) return _state;
    _state = _state.copyWith(isVictory: true);
    return _state;
  }

  MatchSnapshot registerTap({required int lane, required int currentAudioMs}) {
    if (_state.isGameOver || _state.isVictory) return _state;

    final audioMs = math.max(0, currentAudioMs);
    int? bestIndex;
    var bestDeltaMs = config.goodWindowMs + 1;
    var bestWindows = _windowsForWave(_waveAt(audioMs));

    for (var i = 0; i < _state.notes.length; i++) {
      final note = _state.notes[i];
      if (note.isHit || note.lane != lane) continue;

      final wave = _waveAt(note.targetTimeMs);
      final windows = _windowsForWave(wave);
      final delta = (note.targetTimeMs - audioMs).abs();
      if (delta <= windows.good && delta < bestDeltaMs) {
        bestDeltaMs = delta;
        bestIndex = i;
        bestWindows = windows;
      }
    }

    if (bestIndex == null) {
      return _registerMiss(
        audioMs: audioMs,
        lane: lane,
        damage:
            config.offBeatDamage *
            (1 + ((_waveAt(audioMs) - 1) * config.damageIncreasePerWave)),
      );
    }

    final rating = bestDeltaMs <= bestWindows.perfect
        ? HitRating.perfect
        : HitRating.good;
    final updatedNotes = List<BeatNote>.from(_state.notes);
    updatedNotes[bestIndex] = updatedNotes[bestIndex].copyWith(
      isHit: true,
      rating: rating,
    );

    final nextCombo = _state.combo + 1;
    final multiplier = 1 + (nextCombo ~/ 10);
    final isPerfect = rating == HitRating.perfect;
    final nextWave = math.max(_state.wave, _waveAt(audioMs));

    _state = _state.copyWith(
      health:
          (_state.health + (isPerfect ? config.perfectHeal : config.goodHeal))
              .clamp(0.0, config.maxHealth),
      shield:
          (_state.shield +
                  (isPerfect ? config.perfectShield : config.goodShield))
              .clamp(0.0, config.maxShield),
      score: _state.score + ((isPerfect ? 300 : 150) * multiplier),
      combo: nextCombo,
      maxCombo: math.max(nextCombo, _state.maxCombo),
      wave: nextWave,
      positionMs: math.max(audioMs, _state.positionMs),
      perfectCount: _state.perfectCount + (isPerfect ? 1 : 0),
      goodCount: _state.goodCount + (isPerfect ? 0 : 1),
      feedbackRating: rating,
      feedbackLane: lane,
      feedbackSequence: _state.feedbackSequence + 1,
      notes: List.unmodifiable(updatedNotes),
    );

    return _state;
  }

  MatchSnapshot advanceAudioTime(int currentAudioMs) {
    if (_state.isGameOver || _state.isVictory) return _state;

    final audioMs = math.max(0, currentAudioMs);
    final nextWave = math.max(_state.wave, _waveAt(audioMs));
    final updatedNotes = List<BeatNote>.from(_state.notes);
    var damage = 0.0;
    var missesAdded = 0;
    int? lastMissedLane;

    for (var i = 0; i < updatedNotes.length; i++) {
      final note = updatedNotes[i];
      if (note.isHit) continue;

      final wave = _waveAt(note.targetTimeMs);
      final windows = _windowsForWave(wave);
      if (audioMs - note.targetTimeMs <= windows.miss) continue;

      updatedNotes[i] = note.copyWith(isHit: true, rating: HitRating.miss);
      missesAdded++;
      lastMissedLane = note.lane;
      damage +=
          config.damagePerMiss *
          (1 + ((wave - 1) * config.damageIncreasePerWave));
    }

    final nextHealthShield = _absorbDamage(damage);
    _state = _state.copyWith(
      health: nextHealthShield.$1,
      shield: nextHealthShield.$2,
      combo: missesAdded > 0 ? 0 : _state.combo,
      wave: nextWave,
      positionMs: math.max(audioMs, _state.positionMs),
      missCount: _state.missCount + missesAdded,
      isGameOver: nextHealthShield.$1 <= 0,
      feedbackRating: missesAdded > 0 ? HitRating.miss : _state.feedbackRating,
      feedbackLane: lastMissedLane ?? _state.feedbackLane,
      feedbackSequence: _state.feedbackSequence + missesAdded,
      notes: List.unmodifiable(updatedNotes),
    );
    return _state;
  }

  MatchSnapshot _registerMiss({
    required int audioMs,
    required int lane,
    required double damage,
  }) {
    final nextHealthShield = _absorbDamage(damage);
    _state = _state.copyWith(
      health: nextHealthShield.$1,
      shield: nextHealthShield.$2,
      combo: 0,
      wave: math.max(_state.wave, _waveAt(audioMs)),
      positionMs: math.max(audioMs, _state.positionMs),
      missCount: _state.missCount + 1,
      isGameOver: nextHealthShield.$1 <= 0,
      feedbackRating: HitRating.miss,
      feedbackLane: lane,
      feedbackSequence: _state.feedbackSequence + 1,
    );
    return _state;
  }

  (double, double) _absorbDamage(double damage) {
    final absorbed = math.min(_state.shield, damage);
    final remainingDamage = damage - absorbed;
    final nextShield = _state.shield - absorbed;
    final nextHealth = (_state.health - remainingDamage).clamp(
      0.0,
      config.maxHealth,
    );
    return (nextHealth, nextShield);
  }

  int _waveAt(int audioMs) {
    final msPerBeat = 60000 / bpm;
    final msPerWave = msPerBeat * config.notesPerWave;
    return (math.max(0, audioMs) / msPerWave).floor() + 1;
  }

  _TimingWindows _windowsForWave(int wave) {
    final reduction = (wave - 1) * config.windowReductionPerWaveMs;
    final perfect = math.max(
      config.minimumPerfectWindowMs,
      config.perfectWindowMs - reduction,
    );
    final good = math.max(perfect + 20, config.goodWindowMs - reduction * 2);
    final miss = math.max(good + 25, config.missThresholdMs - reduction * 2);
    return _TimingWindows(perfect: perfect, good: good, miss: miss);
  }
}
