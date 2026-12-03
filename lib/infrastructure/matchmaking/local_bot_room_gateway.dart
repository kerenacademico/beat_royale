import 'dart:async';

import '../../application/ports/match_room_gateway.dart';
import '../../domain/entities/match_room.dart';

class LocalBotRoomGateway implements MatchRoomGateway {
  final Map<String, StreamController<RoomEvent>> _roomControllers = {};

  @override
  Future<MatchRoom> createRoom(RoomRequest request) async {
    final id = 'local-${DateTime.now().microsecondsSinceEpoch}';
    _roomControllers[id] = StreamController<RoomEvent>.broadcast();
    return MatchRoom(
      id: id,
      mode: request.mode,
      hostPlayerId: request.player.id,
      botSlots: request.botSlots,
      isLocal: true,
    );
  }

  @override
  Stream<RoomEvent> roomEvents(String roomId) {
    return _roomControllers[roomId]?.stream ?? const Stream<RoomEvent>.empty();
  }

  @override
  void publish(RoomEvent event) {
    _roomControllers[event.roomId]?.add(event);
  }

  @override
  Future<void> closeRoom(String roomId) async {
    final controller = _roomControllers.remove(roomId);
    await controller?.close();
  }
}
