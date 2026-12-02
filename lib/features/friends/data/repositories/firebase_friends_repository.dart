import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../../domain/exceptions/friends_exception.dart';
import '../../domain/repositories/friends_repository.dart';
import '../datasources/friends_remote_data_source.dart';
import '../models/friend_entry_model.dart';
import '../models/friend_request_model.dart';

class FirebaseFriendsRepository implements FriendsRepository {
  FirebaseFriendsRepository({
    FirebaseFirestore? firestore,
    FriendsRemoteDataSource? remoteDataSource,
  }) : _remoteDataSource = remoteDataSource ??
            FirestoreFriendsRemoteDataSource(firestore: firestore);

  final FriendsRemoteDataSource _remoteDataSource;

  static String normalizeTag(String rawTag) =>
      PlayerTagValidator.normalize(rawTag);

  @override
  Future<PlayerProfile?> findPlayerByTag(String playerTag) async {
    final String normalizedTag = PlayerTagValidator.normalize(playerTag);
    if (normalizedTag.isEmpty) {
      return null;
    }

    try {
      return await _remoteDataSource.findPlayerByNormalizedTag(normalizedTag);
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر البحث عن اللاعب حالياً');
    }
  }

  @override
  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {
    PlayerTagValidator.validateNotSelfRequest(
      currentUser: currentUser,
      targetPlayer: targetPlayer,
    );

    final String senderTag =
        PlayerTagValidator.normalize(currentUser.playerTag);

    final bool alreadyFriends = await _remoteDataSource.isAlreadyFriend(
      currentUid: currentUser.uid,
      targetUid: targetPlayer.uid,
    );
    if (alreadyFriends) {
      throw const FriendsException(
        'هذا اللاعب موجود بالفعل في قائمة أصدقائك',
      );
    }

    final bool outgoingExists = await _remoteDataSource.hasPendingRequest(
      senderUid: currentUser.uid,
      receiverUid: targetPlayer.uid,
    );
    if (outgoingExists) {
      throw const FriendsException(
        'تم إرسال طلب صداقة لهذا اللاعب مسبقاً وهو قيد الانتظار',
      );
    }

    final bool incomingExists = await _remoteDataSource.hasPendingRequest(
      senderUid: targetPlayer.uid,
      receiverUid: currentUser.uid,
    );
    if (incomingExists) {
      throw const FriendsException(
        'لديك طلب صداقة وارد من هذا اللاعب بالفعل في قائمة الطلبات',
      );
    }

    final String requestId = '${currentUser.uid}_${targetPlayer.uid}';
    final FriendRequestModel requestModel = FriendRequestModel(
      requestId: requestId,
      senderUid: currentUser.uid,
      senderName: currentUser.displayName,
      senderTag: senderTag,
      receiverUid: targetPlayer.uid,
      status: FriendRequestStatus.pending,
      createdAt: DateTime.now(),
    );

    try {
      await _remoteDataSource.createFriendRequest(requestModel);
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر إرسال طلب الصداقة');
    }
  }

  @override
  Future<void> acceptFriendRequest(FriendRequest request) async {
    try {
      await _remoteDataSource.acceptFriendRequestAtomically(
        FriendRequestModel.fromEntity(request),
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر قبول طلب الصداقة');
    }
  }

  @override
  Future<void> declineFriendRequest(String requestId) async {
    try {
      await _remoteDataSource.updateRequestStatus(
        requestId: requestId,
        status: FriendRequestStatus.declined,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر رفض طلب الصداقة');
    }
  }

  @override
  Future<void> removeFriend({
    required String currentUid,
    required String friendUid,
  }) async {
    try {
      await _remoteDataSource.removeFriendAtomically(
        currentUid: currentUid,
        friendUid: friendUid,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر إزالة الصديق');
    }
  }

  @override
  Stream<List<FriendEntry>> watchFriends(String currentUid) {
    return _remoteDataSource.watchFriendModels(currentUid).map(
          (List<FriendEntryModel> models) => List<FriendEntry>.unmodifiable(
            models.map((FriendEntryModel m) => m.toEntity()),
          ),
        );
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) {
    return _remoteDataSource.watchIncomingRequestModels(currentUid).map(
          (List<FriendRequestModel> models) => List<FriendRequest>.unmodifiable(
            models.map((FriendRequestModel m) => m.toEntity()),
          ),
        );
  }
}
