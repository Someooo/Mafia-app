import '../../../profile/domain/entities/player_profile.dart';
import '../entities/blocked_user.dart';
import '../entities/friend_entry.dart';
import '../entities/friend_request.dart';
import '../entities/user_report_reason.dart';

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

  Stream<Set<String>> watchBlockedUids(String currentUid);

  Stream<List<BlockedUser>> watchBlockedUsers(String currentUid);

  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  });

  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  });

  Future<void> reportUser({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  });
}
