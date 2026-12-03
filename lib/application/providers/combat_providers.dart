import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/game_engine/combat_engine.dart';
import '../../application/ports/match_room_gateway.dart';
import '../../application/ports/player_identity_repository.dart';
import '../../domain/entities/combat_match.dart';
import '../../domain/entities/match_room.dart';
import '../../domain/entities/player_profile.dart';
import '../../infrastructure/auth/local_player_identity_repository.dart';
import '../../infrastructure/audio/zone_bass_player.dart';
import '../../infrastructure/matchmaking/local_bot_room_gateway.dart';

final playerIdentityRepositoryProvider = Provider<PlayerIdentityRepository>(
  (ref) => LocalPlayerIdentityRepository(),
);

final playerProfileProvider = FutureProvider<PlayerProfile>(
  (ref) => ref.read(playerIdentityRepositoryProvider).currentPlayer(),
);

final matchRoomGatewayProvider = Provider<MatchRoomGateway>(
  (ref) => LocalBotRoomGateway(),
);

final zoneBassPlayerProvider = Provider<ZoneBassPlayer>((ref) {
  final player = ZoneBassPlayer();
  ref.onDispose(player.dispose);
  return player;
});

class SelectedGameModeNotifier extends Notifier<GameMode> {
  @override
  GameMode build() => GameMode.survive;

  void select(GameMode mode) {
    state = mode;
  }
}

final selectedGameModeProvider =
    NotifierProvider<SelectedGameModeNotifier, GameMode>(
      SelectedGameModeNotifier.new,
    );

class CombatController extends Notifier<CombatMatchSnapshot> {
  late CombatEngine _engine;
  late MatchRoomGateway _gateway;
  String? _roomId;
  int _syncRemainderMs = 0;

  @override
  CombatMatchSnapshot build() {
    _gateway = ref.read(matchRoomGatewayProvider);
    final mode = ref.watch(selectedGameModeProvider);
    _engine = CombatEngine(mode: mode, roomId: 'local-pending');
    ref.onDispose(() {
      final roomId = _roomId;
      if (roomId != null) unawaited(_gateway.closeRoom(roomId));
    });
    return _engine.state;
  }

  Future<void> startMatch() async {
    final previousRoom = _roomId;
    if (previousRoom != null) {
      await _gateway.closeRoom(previousRoom);
      _roomId = null;
    }
    final profile = await ref
        .read(playerIdentityRepositoryProvider)
        .currentPlayer();
    final mode = ref.read(selectedGameModeProvider);
    final botSlots = mode == GameMode.bandDuel ? 7 : 11;
    final room = await _gateway.createRoom(
      RoomRequest(mode: mode, player: profile, botSlots: botSlots),
    );
    _roomId = room.id;
    _engine = CombatEngine(
      mode: mode,
      roomId: room.id,
      seed: room.id.hashCode,
      surviveBotCount: botSlots,
    );
    _syncRemainderMs = 0;
    _commit(RoomEventType.snapshot);
  }

  void startRound() {
    _engine.startRound();
    _commit(RoomEventType.round);
  }

  void move({
    required int elapsedMs,
    required double x,
    required double y,
    required bool running,
  }) {
    final oldPlayer = state.player;
    final oldZonePhase = state.zonePhase;
    final oldPhase = state.phase;
    _engine.tick(elapsedMs: elapsedMs, moveX: x, moveY: y, running: running);
    state = _engine.state;
    _syncRemainderMs += elapsedMs;
    if (state.player.health != oldPlayer.health ||
        state.player.shield != oldPlayer.shield) {
      _publish(RoomEventType.health);
    }
    if (state.zonePhase != oldZonePhase) _publish(RoomEventType.zone);
    if (state.phase != oldPhase) _publish(RoomEventType.matchEnded);
    if (_syncRemainderMs >= 100) {
      _syncRemainderMs %= 100;
      _publish(RoomEventType.position);
    }
  }

  bool fireAt({double? x, double? y, HitZone targetZone = HitZone.torso}) {
    final fired = _engine.fireAt(aimX: x, aimY: y, targetZone: targetZone);
    if (fired) _commit(RoomEventType.shot);
    return fired;
  }

  void jump() {
    _engine.jump();
    _commit(RoomEventType.position);
  }

  void toggleCrouch() {
    _engine.toggleCrouch();
    _commit(RoomEventType.position);
  }

  bool buyWeapon(WeaponKind kind) {
    final bought = _engine.buyWeapon(kind);
    if (bought) _commit(RoomEventType.snapshot);
    return bought;
  }

  bool buyShield() {
    final bought = _engine.buyRhythmShield();
    if (bought) _commit(RoomEventType.snapshot);
    return bought;
  }

  bool collectLoot(String id) {
    final collected = _engine.collectLoot(id);
    if (collected) _commit(RoomEventType.snapshot);
    return collected;
  }

  bool equipWeapon(WeaponKind kind) {
    final equipped = _engine.equipWeapon(kind);
    if (equipped) _commit(RoomEventType.snapshot);
    return equipped;
  }

  bool dropEquippedWeapon() {
    final dropped = _engine.dropEquippedWeapon();
    if (dropped) _commit(RoomEventType.snapshot);
    return dropped;
  }

  void _commit(RoomEventType type) {
    state = _engine.state;
    _publish(type);
  }

  void _publish(RoomEventType type) {
    if (_roomId == null) return;
    _gateway.publish(RoomEvent.fromSnapshot(state, type: type));
  }
}

final combatControllerProvider =
    NotifierProvider<CombatController, CombatMatchSnapshot>(
      CombatController.new,
    );
