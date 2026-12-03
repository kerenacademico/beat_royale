enum GameMode { bandDuel, survive }

enum BattlePhase { shop, airborne, combat, victory, eliminated }

enum WeaponKind { electricGuitar, heavyBass, synthSniper, percussion }

enum HitZone { head, torso, limb }

enum LootKind { instrument, rhythmShield }

enum CombatEventKind { shot, hit, headshot, elimination, zoneWarning, info }

class InstrumentWeapon {
  final WeaponKind kind;
  final String name;
  final String role;
  final double damage;
  final double range;
  final int cooldownMs;
  final double aimAssistRadius;
  final double splashRadius;
  final int price;
  final int slowDurationMs;

  const InstrumentWeapon({
    required this.kind,
    required this.name,
    required this.role,
    required this.damage,
    required this.range,
    required this.cooldownMs,
    required this.aimAssistRadius,
    required this.splashRadius,
    required this.price,
    this.slowDurationMs = 0,
  });

  double damageFor(HitZone zone) =>
      damage *
      switch (zone) {
        HitZone.head => 2,
        HitZone.torso => 1,
        HitZone.limb => 0.75,
      };
}

const instrumentCatalog = <WeaponKind, InstrumentWeapon>{
  WeaponKind.electricGuitar: InstrumentWeapon(
    kind: WeaponKind.electricGuitar,
    name: 'GUITARRA SÓNICA',
    role: 'RIFLE · RÁPIDO',
    damage: 20,
    range: 42,
    cooldownMs: 300,
    aimAssistRadius: 9,
    splashRadius: 0,
    price: 300,
  ),
  WeaponKind.heavyBass: InstrumentWeapon(
    kind: WeaponKind.heavyBass,
    name: 'BAJO PESADO',
    role: 'CAÑÓN · ÁREA',
    damage: 58,
    range: 22,
    cooldownMs: 1050,
    aimAssistRadius: 12,
    splashRadius: 9,
    price: 500,
  ),
  WeaponKind.synthSniper: InstrumentWeapon(
    kind: WeaponKind.synthSniper,
    name: 'SINTETIZADOR',
    role: 'FRANCO · PRECISO',
    damage: 42,
    range: 76,
    cooldownMs: 1250,
    aimAssistRadius: 5,
    splashRadius: 0,
    price: 700,
  ),
  WeaponKind.percussion: InstrumentWeapon(
    kind: WeaponKind.percussion,
    name: 'PERCUSIÓN TÁCTICA',
    role: 'PULSO · RALENTIZA',
    damage: 21,
    range: 29,
    cooldownMs: 950,
    aimAssistRadius: 10,
    splashRadius: 14,
    price: 400,
    slowDurationMs: 2200,
  ),
};

class Combatant {
  final String id;
  final String name;
  final int team;
  final bool isPlayer;
  final double x;
  final double y;
  final double health;
  final double shield;
  final bool isAlive;
  final bool isCrouching;
  final bool isJumping;
  final int slowRemainingMs;
  final List<WeaponKind> weapons;
  final WeaponKind equippedWeapon;

  const Combatant({
    required this.id,
    required this.name,
    required this.team,
    required this.isPlayer,
    required this.x,
    required this.y,
    required this.health,
    required this.shield,
    required this.isAlive,
    required this.isCrouching,
    required this.isJumping,
    required this.slowRemainingMs,
    required this.weapons,
    required this.equippedWeapon,
  });

  Combatant copyWith({
    double? x,
    double? y,
    double? health,
    double? shield,
    bool? isAlive,
    bool? isCrouching,
    bool? isJumping,
    int? slowRemainingMs,
    List<WeaponKind>? weapons,
    WeaponKind? equippedWeapon,
  }) {
    return Combatant(
      id: id,
      name: name,
      team: team,
      isPlayer: isPlayer,
      x: x ?? this.x,
      y: y ?? this.y,
      health: health ?? this.health,
      shield: shield ?? this.shield,
      isAlive: isAlive ?? this.isAlive,
      isCrouching: isCrouching ?? this.isCrouching,
      isJumping: isJumping ?? this.isJumping,
      slowRemainingMs: slowRemainingMs ?? this.slowRemainingMs,
      weapons: List.unmodifiable(weapons ?? this.weapons),
      equippedWeapon: equippedWeapon ?? this.equippedWeapon,
    );
  }
}

class LootDrop {
  final String id;
  final LootKind kind;
  final WeaponKind? weapon;
  final double x;
  final double y;

  const LootDrop({
    required this.id,
    required this.kind,
    required this.weapon,
    required this.x,
    required this.y,
  });
}

class ProjectileTrace {
  final int id;
  final double fromX;
  final double fromY;
  final double toX;
  final double toY;
  final WeaponKind weapon;
  final bool hostile;
  final int remainingMs;

  const ProjectileTrace({
    required this.id,
    required this.fromX,
    required this.fromY,
    required this.toX,
    required this.toY,
    required this.weapon,
    required this.hostile,
    required this.remainingMs,
  });

  ProjectileTrace copyWith({int? remainingMs}) => ProjectileTrace(
    id: id,
    fromX: fromX,
    fromY: fromY,
    toX: toX,
    toY: toY,
    weapon: weapon,
    hostile: hostile,
    remainingMs: remainingMs ?? this.remainingMs,
  );
}

class CombatMatchSnapshot {
  final GameMode mode;
  final BattlePhase phase;
  final String roomId;
  final String playerId;
  final List<Combatant> combatants;
  final List<LootDrop> loot;
  final List<ProjectileTrace> projectiles;
  final int roundNumber;
  final int team0Rounds;
  final int team1Rounds;
  final int credits;
  final int elapsedMs;
  final double safeRadius;
  final int zonePhase;
  final bool isOutsideZone;
  final int kills;
  final String message;
  final CombatEventKind eventKind;
  final HitZone? lastHitZone;
  final int eventSequence;

  const CombatMatchSnapshot({
    required this.mode,
    required this.phase,
    required this.roomId,
    required this.playerId,
    required this.combatants,
    required this.loot,
    required this.projectiles,
    required this.roundNumber,
    required this.team0Rounds,
    required this.team1Rounds,
    required this.credits,
    required this.elapsedMs,
    required this.safeRadius,
    required this.zonePhase,
    required this.isOutsideZone,
    required this.kills,
    required this.message,
    required this.eventKind,
    required this.lastHitZone,
    required this.eventSequence,
  });

  Combatant get player => combatants.firstWhere((actor) => actor.isPlayer);

  List<Combatant> get opponents => combatants
      .where((actor) => actor.isAlive && actor.team != player.team)
      .toList(growable: false);
}
