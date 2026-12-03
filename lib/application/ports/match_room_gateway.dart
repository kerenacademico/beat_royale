import 'dart:async';

import '../../domain/entities/match_room.dart';

abstract interface class MatchRoomGateway {
  Future<MatchRoom> createRoom(RoomRequest request);

  Stream<RoomEvent> roomEvents(String roomId);

  void publish(RoomEvent event);

  Future<void> closeRoom(String roomId);
}
