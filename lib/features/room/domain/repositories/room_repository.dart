import '../../../profile/domain/entities/player_profile.dart';
import '../entities/game_room.dart';

abstract class RoomRepository {
  Future<GameRoom> createRoom({
    required PlayerProfile host,
  });

  Future<GameRoom> joinRoomByCode({
    required String roomCode,
    required PlayerProfile player,
  });

  Future<GameRoom> joinRoomById({
    required String roomId,
    required PlayerProfile player,
  });

  Future<void> leaveRoom({
    required String roomId,
    required String uid,
  });

  Stream<GameRoom?> watchRoom(String roomId);
}
