import '../../../game/domain/entities/game_role.dart';
import '../../../room/domain/entities/game_room.dart';
import '../entities/online_game_session.dart';

abstract class OnlineGameRepository {
  Future<void> startOnlineRound({
    required GameRoom room,
    required List<GameRole> optionalRoles,
  });

  Stream<OnlineGameSession?> watchSession(String roomId);

  Stream<GameRole?> watchMySecretRole({
    required String roomId,
    required String uid,
  });

  Future<void> advancePhase({
    required String roomId,
    required String nextPhase,
  });

  Future<void> eliminateAndRevealPlayer({
    required String roomId,
    required String targetUid,
  });

  Future<void> resetRoomForNewRound(String roomId);
}
