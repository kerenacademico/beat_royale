import 'combat_match.dart';
import 'player_profile.dart';

enum RoomEventType {
  snapshot,
  position,
  health,
  shot,
  damage,
  round,
  zone,
  matchEnded,
}

class MatchRoom {
  final String id;
  final GameMode mode;
  final String hostPlayerId;
  final int botSlots;
  final bool isLocal;

  const MatchRoom({
    required this.id,
    required this.mode,
    required this.hostPlayerId,
    required this.botSlots,
    required this.isLocal,
  });
}

class RoomEvent {
  final String roomId;
  final String playerId;
  final RoomEventType type;
  final int timestampMs;
  final double x;
  final double y;
  final double health;
  final double shield;
  final WeaponKind? weapon;
  final String? targetId;
  final double? damage;
  final int playerRounds;
  final int opponentRounds;
  final int zonePhase;
  final double safeRadius;

  const RoomEvent({
    required this.roomId,
    required this.playerId,
    required this.type,
    required this.timestampMs,
    required this.x,
    required this.y,
    required this.health,
    required this.shield,
    required this.weapon,
    required this.targetId,
    required this.damage,
    required this.playerRounds,
    required this.opponentRounds,
    required this.zonePhase,
    required this.safeRadius,
  });

  factory RoomEvent.fromSnapshot(
    CombatMatchSnapshot snapshot, {
    RoomEventType type = RoomEventType.snapshot,
    WeaponKind? weapon,
    String? targetId,
    double? damage,
  }) {
    return RoomEvent(
      roomId: snapshot.roomId,
      playerId: snapshot.playerId,
      type: type,
      timestampMs: snapshot.elapsedMs,
      x: snapshot.player.x,
      y: snapshot.player.y,
      health: snapshot.player.health,
      shield: snapshot.player.shield,
      weapon: weapon ?? snapshot.player.equippedWeapon,
      targetId: targetId,
      damage: damage,
      playerRounds: snapshot.team0Rounds,
      opponentRounds: snapshot.team1Rounds,
      zonePhase: snapshot.zonePhase,
      safeRadius: snapshot.safeRadius,
    );
  }
}

class RoomRequest {
  final GameMode mode;
  final PlayerProfile player;
  final int botSlots;

  const RoomRequest({
    required this.mode,
    required this.player,
    required this.botSlots,
  });
}
