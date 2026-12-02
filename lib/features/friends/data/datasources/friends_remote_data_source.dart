import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../profile/data/models/player_profile_model.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../../domain/entities/user_report_reason.dart';
import '../../domain/exceptions/friends_exception.dart';
import '../models/blocked_user_model.dart';
import '../models/friend_entry_model.dart';
import '../models/friend_request_model.dart';

abstract class FriendsRemoteDataSource {
  Future<List<PlayerProfile>> findPlayersByNormalizedTag(
    String normalizedTag, {
    int limit = PlayerTagValidator.maxSearchResults,
  });

  Future<List<PlayerProfile>> searchPlayersByNormalizedName(
    String normalizedName, {
    int limit = PlayerTagValidator.maxSearchResults,
  });

  Future<bool> isAlreadyFriend({
    required String currentUid,
    required String targetUid,
  });

  Future<bool> hasPendingRequest({
    required String senderUid,
    required String receiverUid,
  });

  Future<void> createFriendRequest(FriendRequestModel requestModel);

  Future<void> acceptFriendRequestAtomically(FriendRequestModel requestModel);

  Future<void> updateRequestStatus({
    required String requestId,
    required FriendRequestStatus status,
  });

  Future<void> removeFriendAtomically({
    required String currentUid,
    required String friendUid,
  });

  Stream<List<FriendEntryModel>> watchFriendModels(String currentUid);

  Stream<List<FriendRequestModel>> watchIncomingRequestModels(
    String currentUid,
  );

  Future<Set<String>> getBlockedUids(String currentUid);

  Stream<List<BlockedUserModel>> watchBlockedUserModels(String currentUid);

  Future<void> blockUserAtomically({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  });

  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  });

  Future<void> createUserReport({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  });
}

class FirestoreFriendsRemoteDataSource implements FriendsRemoteDataSource {
  FirestoreFriendsRemoteDataSource({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore? _resolveFirestore() {
    if (_firestore != null) {
      return _firestore;
    }
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseFirestore _requireFirestore() {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }
    return firestore;
  }

  @override
  Future<List<PlayerProfile>> findPlayersByNormalizedTag(
    String normalizedTag, {
    int limit = PlayerTagValidator.maxSearchResults,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final QuerySnapshot<Map<String, dynamic>> query = await firestore
        .collection('users')
        .where('playerTag', isEqualTo: normalizedTag)
        .limit(limit)
        .get();

    return List<PlayerProfile>.unmodifiable(
      query.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            PlayerProfileModel.fromFirestore(
          doc.id,
          doc.data(),
          fallbackTag: normalizedTag,
        ).toEntity(),
      ),
    );
  }

  @override
  Future<List<PlayerProfile>> searchPlayersByNormalizedName(
    String normalizedName, {
    int limit = PlayerTagValidator.maxSearchResults,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final QuerySnapshot<Map<String, dynamic>> query = await firestore
        .collection('users')
        .where('displayNameLower', isGreaterThanOrEqualTo: normalizedName)
        .where(
          'displayNameLower',
          isLessThanOrEqualTo: '$normalizedName\uf8ff',
        )
        .limit(limit)
        .get();

    return List<PlayerProfile>.unmodifiable(
      query.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            PlayerProfileModel.fromFirestore(doc.id, doc.data()).toEntity(),
      ),
    );
  }

  @override
  Future<bool> isAlreadyFriend({
    required String currentUid,
    required String targetUid,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final DocumentSnapshot<Map<String, dynamic>> doc = await firestore
        .collection('users')
        .doc(currentUid)
        .collection('friends')
        .doc(targetUid)
        .get();
    return doc.exists;
  }

  @override
  Future<bool> hasPendingRequest({
    required String senderUid,
    required String receiverUid,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final QuerySnapshot<Map<String, dynamic>> query = await firestore
        .collection('friend_requests')
        .where('senderUid', isEqualTo: senderUid)
        .where('receiverUid', isEqualTo: receiverUid)
        .where('status', isEqualTo: FriendRequestStatus.pending.value)
        .limit(1)
        .get();
    return query.docs.isNotEmpty;
  }

  @override
  Future<void> createFriendRequest(FriendRequestModel requestModel) async {
    final FirebaseFirestore firestore = _requireFirestore();
    await firestore
        .collection('friend_requests')
        .doc(requestModel.requestId)
        .set(requestModel.toFirestore());
  }

  @override
  Future<void> acceptFriendRequestAtomically(
    FriendRequestModel requestModel,
  ) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final CollectionReference<Map<String, dynamic>> usersRef =
        firestore.collection('users');

    String receiverName = 'لاعب جديد';
    String receiverTag = 'MAF000';
    bool receiverOnline = true;

    final DocumentSnapshot<Map<String, dynamic>> receiverDoc =
        await usersRef.doc(requestModel.receiverUid).get();
    final Map<String, dynamic>? receiverData = receiverDoc.data();
    if (receiverData != null) {
      receiverName =
          (receiverData['displayName'] as String?) ?? receiverName;
      receiverTag = (receiverData['playerTag'] as String?) ?? receiverTag;
      receiverOnline = (receiverData['isOnline'] as bool?) ?? true;
    }

    bool senderOnline = true;
    final DocumentSnapshot<Map<String, dynamic>> senderDoc =
        await usersRef.doc(requestModel.senderUid).get();
    final Map<String, dynamic>? senderData = senderDoc.data();
    if (senderData != null) {
      senderOnline = (senderData['isOnline'] as bool?) ?? true;
    }

    final DateTime now = DateTime.now();
    final FriendEntryModel receiverSideFriend = FriendEntryModel(
      uid: requestModel.senderUid,
      displayName: requestModel.senderName,
      playerTag: requestModel.senderTag,
      isOnline: senderOnline,
      addedAt: now,
    );
    final FriendEntryModel senderSideFriend = FriendEntryModel(
      uid: requestModel.receiverUid,
      displayName: receiverName,
      playerTag: receiverTag,
      isOnline: receiverOnline,
      addedAt: now,
    );

    final WriteBatch batch = firestore.batch();

    final DocumentReference<Map<String, dynamic>> receiverFriendRef = usersRef
        .doc(requestModel.receiverUid)
        .collection('friends')
        .doc(requestModel.senderUid);

    final DocumentReference<Map<String, dynamic>> senderFriendRef = usersRef
        .doc(requestModel.senderUid)
        .collection('friends')
        .doc(requestModel.receiverUid);

    final DocumentReference<Map<String, dynamic>> requestRef =
        firestore.collection('friend_requests').doc(requestModel.requestId);

    batch.set(receiverFriendRef, receiverSideFriend.toFirestore());
    batch.set(senderFriendRef, senderSideFriend.toFirestore());
    batch.update(requestRef, <String, dynamic>{
      'status': FriendRequestStatus.accepted.value,
    });

    await batch.commit();
  }

  @override
  Future<void> updateRequestStatus({
    required String requestId,
    required FriendRequestStatus status,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    await firestore.collection('friend_requests').doc(requestId).update(
      <String, dynamic>{
        'status': status.value,
      },
    );
  }

  @override
  Future<void> removeFriendAtomically({
    required String currentUid,
    required String friendUid,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final CollectionReference<Map<String, dynamic>> usersRef =
        firestore.collection('users');
    final WriteBatch batch = firestore.batch();

    batch.delete(
      usersRef.doc(currentUid).collection('friends').doc(friendUid),
    );
    batch.delete(
      usersRef.doc(friendUid).collection('friends').doc(currentUid),
    );

    await batch.commit();
  }

  @override
  Stream<List<FriendEntryModel>> watchFriendModels(String currentUid) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedUid = currentUid.trim();
    if (firestore == null || trimmedUid.isEmpty) {
      return Stream<List<FriendEntryModel>>.value(const <FriendEntryModel>[]);
    }

    return firestore
        .collection('users')
        .doc(trimmedUid)
        .collection('friends')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<FriendEntryModel> models = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                FriendEntryModel.fromFirestore(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (FriendEntryModel a, FriendEntryModel b) =>
              b.addedAt.compareTo(a.addedAt),
        );
      return List<FriendEntryModel>.unmodifiable(models);
    }).handleError((_) {});
  }

  @override
  Stream<List<FriendRequestModel>> watchIncomingRequestModels(
    String currentUid,
  ) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedUid = currentUid.trim();
    if (firestore == null || trimmedUid.isEmpty) {
      return Stream<List<FriendRequestModel>>.value(
        const <FriendRequestModel>[],
      );
    }

    return firestore
        .collection('friend_requests')
        .where('receiverUid', isEqualTo: trimmedUid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<FriendRequestModel> models = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                FriendRequestModel.fromFirestore(
              doc.id,
              doc.data(),
              fallbackReceiverUid: trimmedUid,
            ),
          )
          .where(
            (FriendRequestModel m) => m.status == FriendRequestStatus.pending,
          )
          .toList()
        ..sort(
          (FriendRequestModel a, FriendRequestModel b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      return List<FriendRequestModel>.unmodifiable(models);
    }).handleError((_) {});
  }

  @override
  Future<Set<String>> getBlockedUids(String currentUid) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedUid = currentUid.trim();
    if (firestore == null || trimmedUid.isEmpty) {
      return const <String>{};
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await firestore
          .collection('users')
          .doc(trimmedUid)
          .collection('blocked_users')
          .get();
      final Set<String> uids = <String>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final String uid = (doc.data()['uid'] as String?)?.trim() ?? doc.id;
        if (uid.isNotEmpty) {
          uids.add(uid);
        }
      }
      return Set<String>.unmodifiable(uids);
    } catch (_) {
      return const <String>{};
    }
  }

  @override
  Stream<List<BlockedUserModel>> watchBlockedUserModels(String currentUid) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedUid = currentUid.trim();
    if (firestore == null || trimmedUid.isEmpty) {
      return Stream<List<BlockedUserModel>>.value(const <BlockedUserModel>[]);
    }

    return firestore
        .collection('users')
        .doc(trimmedUid)
        .collection('blocked_users')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<BlockedUserModel> models = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                BlockedUserModel.fromFirestore(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (BlockedUserModel a, BlockedUserModel b) =>
              b.blockedAt.compareTo(a.blockedAt),
        );
      return List<BlockedUserModel>.unmodifiable(models);
    }).handleError((_) {});
  }

  @override
  Future<void> blockUserAtomically({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    final CollectionReference<Map<String, dynamic>> usersRef =
        firestore.collection('users');
    final CollectionReference<Map<String, dynamic>> requestsRef =
        firestore.collection('friend_requests');

    final List<QuerySnapshot<Map<String, dynamic>>> requestSnapshots =
        await Future.wait(<Future<QuerySnapshot<Map<String, dynamic>>>>[
      requestsRef.where('senderUid', isEqualTo: currentUid).get(),
      requestsRef.where('receiverUid', isEqualTo: currentUid).get(),
    ]);

    final WriteBatch batch = firestore.batch();

    batch.set(
      usersRef.doc(currentUid).collection('blocked_users').doc(targetUid),
      BlockedUserModel.toCreateFirestore(
        uid: targetUid,
        displayName: targetName,
        playerTag: targetTag,
      ),
    );

    batch.delete(
      usersRef.doc(currentUid).collection('friends').doc(targetUid),
    );
    batch.delete(
      usersRef.doc(targetUid).collection('friends').doc(currentUid),
    );

    final Set<String> updatedRequestPaths = <String>{};
    for (final QuerySnapshot<Map<String, dynamic>> snapshot
        in requestSnapshots) {
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final Map<String, dynamic> data = doc.data();
        final String senderUid = (data['senderUid'] as String?) ?? '';
        final String receiverUid = (data['receiverUid'] as String?) ?? '';
        final String status = (data['status'] as String?) ?? '';
        final bool involvesTarget =
            (senderUid == currentUid && receiverUid == targetUid) ||
                (senderUid == targetUid && receiverUid == currentUid);
        if (involvesTarget &&
            status == FriendRequestStatus.pending.value &&
            updatedRequestPaths.add(doc.reference.path)) {
          batch.update(doc.reference, <String, dynamic>{
            'status': FriendRequestStatus.declined.value,
          });
        }
      }
    }

    await batch.commit();
  }

  @override
  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    await firestore
        .collection('users')
        .doc(currentUid)
        .collection('blocked_users')
        .doc(targetUid)
        .delete();
  }

  @override
  Future<void> createUserReport({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  }) async {
    final FirebaseFirestore firestore = _requireFirestore();
    await firestore.collection('user_reports').add(<String, dynamic>{
      'reporterUid': reporterUid.trim(),
      'targetUid': targetUid.trim(),
      'targetName': targetName.trim(),
      'targetTag': targetTag.trim().toUpperCase(),
      'reason': reason.value,
      'details': (details ?? '').trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
