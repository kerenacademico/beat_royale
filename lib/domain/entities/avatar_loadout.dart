enum AvatarActionState { idle, running, jumping, crouching, firing }

class AvatarLoadout {
  final String baseModelAsset;
  final String outfitId;
  final String accessoryId;
  final String idleAnimation;
  final String danceAnimation;

  const AvatarLoadout({
    required this.baseModelAsset,
    this.outfitId = 'default_street',
    this.accessoryId = 'none',
    this.idleAnimation = 'Idle',
    this.danceAnimation = 'Dance',
  });

  AvatarLoadout copyWith({
    String? baseModelAsset,
    String? outfitId,
    String? accessoryId,
    String? idleAnimation,
    String? danceAnimation,
  }) {
    return AvatarLoadout(
      baseModelAsset: baseModelAsset ?? this.baseModelAsset,
      outfitId: outfitId ?? this.outfitId,
      accessoryId: accessoryId ?? this.accessoryId,
      idleAnimation: idleAnimation ?? this.idleAnimation,
      danceAnimation: danceAnimation ?? this.danceAnimation,
    );
  }
}
