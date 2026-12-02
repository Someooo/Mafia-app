import '../../../friends/domain/entities/friend_entry.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../room/domain/entities/game_room.dart';
import '../entities/room_invite.dart';

abstract class RoomInviteRepository {
  Future<void> sendRoomInvite({
    required GameRoom room,
    required PlayerProfile sender,
    required FriendEntry friend,
  });

  Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  });

  Stream<List<RoomInvite>> watchIncomingRoomInvites(String receiverUid);

  Stream<Set<String>> watchSentPendingInviteUids({
    required String roomId,
    required String senderUid,
  });
}
