enum HitRating { perfect, good, miss }

class BeatNote {
  final String id;
  final int lane;
  final int targetTimeMs;
  final bool isHit;
  final HitRating? rating;

  const BeatNote({
    required this.id,
    required this.lane,
    required this.targetTimeMs,
    this.isHit = false,
    this.rating,
  });

  BeatNote copyWith({
    String? id,
    int? lane,
    int? targetTimeMs,
    bool? isHit,
    HitRating? rating,
  }) {
    return BeatNote(
      id: id ?? this.id,
      lane: lane ?? this.lane,
      targetTimeMs: targetTimeMs ?? this.targetTimeMs,
      isHit: isHit ?? this.isHit,
      rating: rating ?? this.rating,
    );
  }
}
