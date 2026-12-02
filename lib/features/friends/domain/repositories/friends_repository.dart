import '../../../profile/domain/entities/player_profile.dart';
import '../entities/friend_entry.dart';
import '../entities/friend_request.dart';

abstract class FriendsRepository {
  Future<List<PlayerProfile>> searchPlayers(
    String query, {
    String? currentUid,
  });

  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  });

  Future<void> acceptFriendRequest(FriendRequest request);

  Future<void> declineFriendRequest(String requestId);

  Future<void> removeFriend({
    required String currentUid,
    required String friendUid,
  });

  Stream<List<FriendEntry>> watchFriends(String currentUid);

  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid);
}
