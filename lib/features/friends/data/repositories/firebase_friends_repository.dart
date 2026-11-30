import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/exceptions/friends_exception.dart';
import '../../domain/repositories/friends_repository.dart';

class FirebaseFriendsRepository implements FriendsRepository {
  FirebaseFriendsRepository({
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

  static String normalizeTag(String rawTag) {
    String cleaned = rawTag.trim().toUpperCase();
    while (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1).trim();
    }
    return cleaned;
  }

  DateTime _parseTimestamp(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }

  @override
  Future<PlayerProfile?> findPlayerByTag(String playerTag) async {
    final String normalizedTag = normalizeTag(playerTag);
    if (normalizedTag.isEmpty) {
      return null;
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }

    final QuerySnapshot<Map<String, dynamic>> query = await firestore
        .collection('users')
        .where('playerTag', isEqualTo: normalizedTag)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return null;
    }

    final QueryDocumentSnapshot<Map<String, dynamic>> doc = query.docs.first;
    final Map<String, dynamic> data = doc.data();
    return PlayerProfile(
      uid: (data['uid'] as String?) ?? doc.id,
      displayName: (data['displayName'] as String?) ?? 'لاعب جديد',
      playerTag: (data['playerTag'] as String?) ?? normalizedTag,
      isOnline: (data['isOnline'] as bool?) ?? false,
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  @override
  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {
    final String senderTag = normalizeTag(currentUser.playerTag);
    final String targetTag = normalizeTag(targetPlayer.playerTag);

    if (currentUser.uid == targetPlayer.uid || senderTag == targetTag) {
      throw const FriendsException('لا يمكنك إرسال طلب صداقة لنفسك');
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }

    final DocumentSnapshot<Map<String, dynamic>> existingFriendDoc =
        await firestore
            .collection('users')
            .doc(currentUser.uid)
            .collection('friends')
            .doc(targetPlayer.uid)
            .get();

    if (existingFriendDoc.exists) {
      throw const FriendsException(
        'هذا اللاعب موجود بالفعل في قائمة أصدقائك',
      );
    }

    final CollectionReference<Map<String, dynamic>> requestsRef =
        firestore.collection('friend_requests');

    final QuerySnapshot<Map<String, dynamic>> outgoingPending =
        await requestsRef
            .where('senderUid', isEqualTo: currentUser.uid)
            .where('receiverUid', isEqualTo: targetPlayer.uid)
            .where('status', isEqualTo: FriendRequestStatus.pending.value)
            .limit(1)
            .get();

    if (outgoingPending.docs.isNotEmpty) {
      throw const FriendsException(
        'تم إرسال طلب صداقة لهذا اللاعب مسبقاً وهو قيد الانتظار',
      );
    }

    final QuerySnapshot<Map<String, dynamic>> incomingPending =
        await requestsRef
            .where('senderUid', isEqualTo: targetPlayer.uid)
            .where('receiverUid', isEqualTo: currentUser.uid)
            .where('status', isEqualTo: FriendRequestStatus.pending.value)
            .limit(1)
            .get();

    if (incomingPending.docs.isNotEmpty) {
      throw const FriendsException(
        'لديك طلب صداقة وارد من هذا اللاعب بالفعل في قائمة الطلبات',
      );
    }

    final String requestId = '${currentUser.uid}_${targetPlayer.uid}';
    await requestsRef.doc(requestId).set(<String, dynamic>{
      'requestId': requestId,
      'senderUid': currentUser.uid,
      'senderName': currentUser.displayName,
      'senderTag': senderTag,
      'receiverUid': targetPlayer.uid,
      'status': FriendRequestStatus.pending.value,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  @override
  Future<void> acceptFriendRequest(FriendRequest request) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }

    final CollectionReference<Map<String, dynamic>> usersRef =
        firestore.collection('users');

    String receiverName = 'لاعب جديد';
    String receiverTag = 'MAF000';
    bool receiverOnline = true;

    final DocumentSnapshot<Map<String, dynamic>> receiverDoc =
        await usersRef.doc(request.receiverUid).get();
    final Map<String, dynamic>? receiverData = receiverDoc.data();
    if (receiverData != null) {
      receiverName =
          (receiverData['displayName'] as String?) ?? receiverName;
      receiverTag = (receiverData['playerTag'] as String?) ?? receiverTag;
      receiverOnline = (receiverData['isOnline'] as bool?) ?? true;
    }

    bool senderOnline = true;
    final DocumentSnapshot<Map<String, dynamic>> senderDoc =
        await usersRef.doc(request.senderUid).get();
    final Map<String, dynamic>? senderData = senderDoc.data();
    if (senderData != null) {
      senderOnline = (senderData['isOnline'] as bool?) ?? true;
    }

    final Timestamp nowTimestamp = Timestamp.fromDate(DateTime.now());
    final WriteBatch batch = firestore.batch();

    final DocumentReference<Map<String, dynamic>> receiverFriendRef = usersRef
        .doc(request.receiverUid)
        .collection('friends')
        .doc(request.senderUid);

    final DocumentReference<Map<String, dynamic>> senderFriendRef = usersRef
        .doc(request.senderUid)
        .collection('friends')
        .doc(request.receiverUid);

    final DocumentReference<Map<String, dynamic>> requestRef =
        firestore.collection('friend_requests').doc(request.requestId);

    batch.set(receiverFriendRef, <String, dynamic>{
      'uid': request.senderUid,
      'displayName': request.senderName,
      'playerTag': request.senderTag,
      'isOnline': senderOnline,
      'addedAt': nowTimestamp,
    });

    batch.set(senderFriendRef, <String, dynamic>{
      'uid': request.receiverUid,
      'displayName': receiverName,
      'playerTag': receiverTag,
      'isOnline': receiverOnline,
      'addedAt': nowTimestamp,
    });

    batch.update(requestRef, <String, dynamic>{
      'status': FriendRequestStatus.accepted.value,
    });

    await batch.commit();
  }

  @override
  Future<void> declineFriendRequest(String requestId) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }

    await firestore.collection('friend_requests').doc(requestId).update(
      <String, dynamic>{
        'status': FriendRequestStatus.declined.value,
      },
    );
  }

  @override
  Future<void> removeFriend({
    required String currentUid,
    required String friendUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const FriendsException('لا يتوفر اتصال بالخادم حالياً');
    }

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
  Stream<List<FriendEntry>> watchFriends(String currentUid) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null || currentUid.trim().isEmpty) {
      return Stream<List<FriendEntry>>.value(const <FriendEntry>[]);
    }

    return firestore
        .collection('users')
        .doc(currentUid)
        .collection('friends')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<FriendEntry> entries = snapshot.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          final Map<String, dynamic> data = doc.data();
          return FriendEntry(
            uid: (data['uid'] as String?) ?? doc.id,
            displayName: (data['displayName'] as String?) ?? 'لاعب',
            playerTag: (data['playerTag'] as String?) ?? 'MAF000',
            isOnline: (data['isOnline'] as bool?) ?? false,
            addedAt: _parseTimestamp(data['addedAt']),
          );
        },
      ).toList(growable: false);

      final List<FriendEntry> sorted = List<FriendEntry>.from(entries)
        ..sort(
          (FriendEntry a, FriendEntry b) => b.addedAt.compareTo(a.addedAt),
        );
      return List<FriendEntry>.unmodifiable(sorted);
    }).handleError((_) {});
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null || currentUid.trim().isEmpty) {
      return Stream<List<FriendRequest>>.value(const <FriendRequest>[]);
    }

    return firestore
        .collection('friend_requests')
        .where('receiverUid', isEqualTo: currentUid)
        .where('status', isEqualTo: FriendRequestStatus.pending.value)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<FriendRequest> requests = snapshot.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          final Map<String, dynamic> data = doc.data();
          return FriendRequest(
            requestId: (data['requestId'] as String?) ?? doc.id,
            senderUid: (data['senderUid'] as String?) ?? '',
            senderName: (data['senderName'] as String?) ?? 'لاعب',
            senderTag: (data['senderTag'] as String?) ?? 'MAF000',
            receiverUid: (data['receiverUid'] as String?) ?? currentUid,
            status: FriendRequestStatus.fromString(
              (data['status'] as String?) ?? 'pending',
            ),
            createdAt: _parseTimestamp(data['createdAt']),
          );
        },
      ).toList(growable: false);

      final List<FriendRequest> sorted = List<FriendRequest>.from(requests)
        ..sort(
          (FriendRequest a, FriendRequest b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      return List<FriendRequest>.unmodifiable(sorted);
    }).handleError((_) {});
  }
}
