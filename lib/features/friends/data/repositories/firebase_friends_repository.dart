import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/blocked_user.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../../domain/entities/user_report_reason.dart';
import '../../domain/exceptions/friends_exception.dart';
import '../../domain/repositories/friends_repository.dart';
import '../datasources/friends_remote_data_source.dart';
import '../models/blocked_user_model.dart';
import '../models/friend_entry_model.dart';
import '../models/friend_request_model.dart';

class FirebaseFriendsRepository implements FriendsRepository {
  FirebaseFriendsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
    FriendsRemoteDataSource? remoteDataSource,
  })  : _firebaseAuth = firebaseAuth,
        _remoteDataSource = remoteDataSource ??
            FirestoreFriendsRemoteDataSource(firestore: firestore);

  final FirebaseAuth? _firebaseAuth;
  final FriendsRemoteDataSource _remoteDataSource;

  static String normalizeTag(String rawTag) =>
      PlayerTagValidator.normalize(rawTag);

  String? _resolveCurrentAuthUid() {
    if (_firebaseAuth != null) {
      return _firebaseAuth.currentUser?.uid;
    }
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<PlayerProfile>> searchPlayers(
    String query, {
    String? currentUid,
  }) async {
    final String trimmed = PlayerTagValidator.validateSearchQuery(query);
    final String? excludedUid =
        (currentUid != null && currentUid.trim().isNotEmpty)
            ? currentUid.trim()
            : _resolveCurrentAuthUid();
    final bool shouldQueryTag = PlayerTagValidator.isTagQuery(trimmed);
    final String normalizedTag = PlayerTagValidator.normalize(trimmed);
    final String normalizedName = PlayerTagValidator.normalizeNameQuery(trimmed);

    try {
      final Future<List<PlayerProfile>> tagFuture =
          (shouldQueryTag && normalizedTag.isNotEmpty)
              ? _remoteDataSource.findPlayersByNormalizedTag(
                  normalizedTag,
                  limit: PlayerTagValidator.maxSearchResults,
                )
              : Future<List<PlayerProfile>>.value(const <PlayerProfile>[]);

      final Future<List<PlayerProfile>> nameFuture =
          _remoteDataSource.searchPlayersByNormalizedName(
        normalizedName,
        limit: PlayerTagValidator.maxSearchResults,
      );

      final Future<Set<String>> blockedFuture =
          (excludedUid != null && excludedUid.isNotEmpty)
              ? _remoteDataSource.getBlockedUids(excludedUid)
              : Future<Set<String>>.value(const <String>{});

      final List<Object> results = await Future.wait(<Future<Object>>[
        tagFuture,
        nameFuture,
        blockedFuture,
      ]);

      return PlayerTagValidator.mergeAndDeduplicateResults(
        tagMatches: results[0] as List<PlayerProfile>,
        nameMatches: results[1] as List<PlayerProfile>,
        excludeUid: excludedUid,
        blockedUids: results[2] as Set<String>,
        limit: PlayerTagValidator.maxSearchResults,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر البحث عن اللاعبين حالياً');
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

    final Set<String> blockedUids =
        await _remoteDataSource.getBlockedUids(currentUser.uid);
    if (blockedUids.contains(targetPlayer.uid)) {
      throw const FriendsException(
        'لا يمكنك إرسال طلب صداقة للاعب قمت بحظره',
      );
    }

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
    final StreamController<List<FriendRequest>> controller =
        StreamController<List<FriendRequest>>();
    List<FriendRequest> latestRequests = const <FriendRequest>[];
    Set<String> latestBlockedUids = const <String>{};
    bool hasRequests = false;

    void emitFiltered() {
      if (!hasRequests || controller.isClosed) {
        return;
      }
      final List<FriendRequest> filtered = latestRequests
          .where(
            (FriendRequest req) => !latestBlockedUids.contains(req.senderUid),
          )
          .toList(growable: false);
      controller.add(List<FriendRequest>.unmodifiable(filtered));
    }

    StreamSubscription<List<FriendRequestModel>>? requestsSub;
    StreamSubscription<Set<String>>? blockedSub;

    controller.onListen = () {
      blockedSub = watchBlockedUids(currentUid).listen(
        (Set<String> blocked) {
          latestBlockedUids = blocked;
          emitFiltered();
        },
        onError: (_) {},
      );
      requestsSub =
          _remoteDataSource.watchIncomingRequestModels(currentUid).listen(
        (List<FriendRequestModel> models) {
          latestRequests = models
              .map((FriendRequestModel m) => m.toEntity())
              .toList(growable: false);
          hasRequests = true;
          emitFiltered();
        },
        onError: controller.addError,
      );
    };

    controller.onCancel = () async {
      await requestsSub?.cancel();
      await blockedSub?.cancel();
    };

    return controller.stream;
  }

  @override
  Stream<Set<String>> watchBlockedUids(String currentUid) {
    return watchBlockedUsers(currentUid).map(
      (List<BlockedUser> users) => Set<String>.unmodifiable(
        users.map((BlockedUser u) => u.uid),
      ),
    );
  }

  @override
  Stream<List<BlockedUser>> watchBlockedUsers(String currentUid) {
    return _remoteDataSource.watchBlockedUserModels(currentUid).map(
          (List<BlockedUserModel> models) => List<BlockedUser>.unmodifiable(
            models.map((BlockedUserModel m) => m.toEntity()),
          ),
        );
  }

  @override
  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  }) async {
    final String trimmedCurrent = currentUid.trim();
    final String trimmedTarget = targetUid.trim();
    if (trimmedCurrent.isEmpty ||
        trimmedTarget.isEmpty ||
        trimmedCurrent == trimmedTarget) {
      throw const FriendsException('لا يمكنك حظر هذا الحساب');
    }

    try {
      await _remoteDataSource.blockUserAtomically(
        currentUid: trimmedCurrent,
        targetUid: trimmedTarget,
        targetName: targetName,
        targetTag: targetTag,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر حظر اللاعب حالياً');
    }
  }

  @override
  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    final String trimmedCurrent = currentUid.trim();
    final String trimmedTarget = targetUid.trim();
    if (trimmedCurrent.isEmpty || trimmedTarget.isEmpty) {
      return;
    }

    try {
      await _remoteDataSource.unblockUser(
        currentUid: trimmedCurrent,
        targetUid: trimmedTarget,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر إلغاء الحظر حالياً');
    }
  }

  @override
  Future<void> reportUser({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  }) async {
    final String trimmedReporter = reporterUid.trim();
    final String trimmedTarget = targetUid.trim();
    if (trimmedReporter.isEmpty ||
        trimmedTarget.isEmpty ||
        trimmedReporter == trimmedTarget) {
      throw const FriendsException('لا يمكنك الإبلاغ عن هذا الحساب');
    }

    try {
      await _remoteDataSource.createUserReport(
        reporterUid: trimmedReporter,
        targetUid: trimmedTarget,
        targetName: targetName,
        targetTag: targetTag,
        reason: reason,
        details: details,
      );
    } on FriendsException {
      rethrow;
    } catch (_) {
      throw const FriendsException('تعذر إرسال البلاغ حالياً');
    }
  }
}
