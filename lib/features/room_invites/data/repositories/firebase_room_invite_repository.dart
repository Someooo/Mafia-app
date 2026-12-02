import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../friends/domain/entities/friend_entry.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/domain/entities/room_participant.dart';
import '../../domain/entities/room_invite.dart';
import '../../domain/exceptions/room_invite_exception.dart';
import '../../domain/repositories/room_invite_repository.dart';

class FirebaseRoomInviteRepository implements RoomInviteRepository {
  FirebaseRoomInviteRepository({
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

  static String buildInviteId({
    required String roomId,
    required String receiverUid,
  }) {
    return '${roomId.trim()}_${receiverUid.trim()}';
  }

  static DateTime parseTimestamp(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is DateTime) {
      return raw;
    }
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static RoomInvite mapDocumentToInvite(
    String docId,
    Map<String, dynamic> data,
  ) {
    final String rawSenderName = (data['senderName'] as String?)?.trim() ?? '';
    final String rawSenderTag = (data['senderTag'] as String?)?.trim() ?? '';
    final String rawRoomCode = (data['roomCode'] as String?)?.trim() ?? '';

    return RoomInvite(
      inviteId: (data['inviteId'] as String?)?.trim().isNotEmpty == true
          ? (data['inviteId'] as String).trim()
          : docId,
      roomId: (data['roomId'] as String?)?.trim() ?? '',
      roomCode: rawRoomCode.isNotEmpty ? rawRoomCode : 'MAF000',
      senderUid: (data['senderUid'] as String?)?.trim() ?? '',
      senderName: rawSenderName.isNotEmpty ? rawSenderName : 'لاعب',
      senderTag: rawSenderTag.isNotEmpty ? rawSenderTag : 'MAF000',
      receiverUid: (data['receiverUid'] as String?)?.trim() ?? '',
      status: RoomInviteStatus.fromString(
        (data['status'] as String?)?.trim() ?? RoomInviteStatus.pending.value,
      ),
      createdAt: parseTimestamp(data['createdAt']),
    );
  }

  static List<RoomInvite> filterAndSortPendingInvites(
    Iterable<RoomInvite> rawInvites, {
    Set<String> blockedUids = const <String>{},
  }) {
    final List<RoomInvite> pending = rawInvites
        .where(
          (RoomInvite invite) =>
              invite.status == RoomInviteStatus.pending &&
              invite.roomId.isNotEmpty &&
              !blockedUids.contains(invite.senderUid),
        )
        .toList()
      ..sort(
        (RoomInvite a, RoomInvite b) => b.createdAt.compareTo(a.createdAt),
      );
    return List<RoomInvite>.unmodifiable(pending);
  }

  static Set<String> extractPendingReceiverUids(
    Iterable<RoomInvite> rawInvites,
  ) {
    final Set<String> uids = <String>{};
    for (final RoomInvite invite in rawInvites) {
      if (invite.status == RoomInviteStatus.pending &&
          invite.receiverUid.isNotEmpty) {
        uids.add(invite.receiverUid);
      }
    }
    return Set<String>.unmodifiable(uids);
  }

  static bool hasActivePendingInvite({
    required Iterable<RoomInvite> existingInvites,
    required String roomId,
    required String receiverUid,
  }) {
    return existingInvites.any(
      (RoomInvite invite) =>
          invite.roomId == roomId &&
          invite.receiverUid == receiverUid &&
          invite.status == RoomInviteStatus.pending,
    );
  }

  static RoomInviteException mapStreamError(Object error) {
    if (error is RoomInviteException) {
      return error;
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return const RoomInviteException('لا توجد صلاحية لقراءة دعوات الغرفة');
      }
      if (error.code == 'unavailable') {
        return const RoomInviteException('تعذر الاتصال بخادم الدعوات حالياً');
      }
    }
    return const RoomInviteException('حدث خطأ أثناء مزامنة دعوات الغرفة');
  }

  @override
  Future<void> sendRoomInvite({
    required GameRoom room,
    required PlayerProfile sender,
    required FriendEntry friend,
  }) async {
    if (!room.isWaiting) {
      throw const RoomInviteException('لا يمكن إرسال دعوات بعد بدء الجولة');
    }

    final String roomId = room.roomId.trim();
    final String roomCode = room.roomCode.trim();
    final String senderUid = sender.uid.trim();
    final String receiverUid = friend.uid.trim();

    if (roomId.isEmpty ||
        roomCode.isEmpty ||
        senderUid.isEmpty ||
        receiverUid.isEmpty) {
      throw const RoomInviteException('بيانات الدعوة غير مكتملة');
    }

    final bool alreadyInRoom = room.participants.any(
      (RoomParticipant p) => p.uid == receiverUid,
    );
    if (alreadyInRoom) {
      throw const RoomInviteException('اللاعب موجود في الغرفة بالفعل');
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomInviteException('لا يتوفر اتصال بالخادم حالياً');
    }

    final String inviteId = buildInviteId(
      roomId: roomId,
      receiverUid: receiverUid,
    );
    final DocumentReference<Map<String, dynamic>> docRef =
        firestore.collection('room_invites').doc(inviteId);

    try {
      final DocumentSnapshot<Map<String, dynamic>> existingDoc =
          await docRef.get();
      final Map<String, dynamic>? existingData = existingDoc.data();
      if (existingDoc.exists && existingData != null) {
        final RoomInvite existingInvite =
            mapDocumentToInvite(existingDoc.id, existingData);
        if (existingInvite.status == RoomInviteStatus.pending) {
          throw const RoomInviteException(
            'تم إرسال دعوة معلقة لهذا اللاعب بالفعل',
          );
        }
      }
    } on RoomInviteException {
      rethrow;
    } catch (_) {}

    final String senderName =
        sender.displayName.trim().isNotEmpty ? sender.displayName.trim() : 'لاعب';
    final String senderTag =
        sender.playerTag.trim().isNotEmpty ? sender.playerTag.trim() : 'MAF000';

    await docRef.set(<String, dynamic>{
      'inviteId': inviteId,
      'roomId': roomId,
      'roomCode': roomCode,
      'senderUid': senderUid,
      'senderName': senderName,
      'senderTag': senderTag,
      'receiverUid': receiverUid,
      'status': RoomInviteStatus.pending.value,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final String trimmedId = inviteId.trim();
    if (trimmedId.isEmpty) {
      return;
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomInviteException('لا يتوفر اتصال بالخادم حالياً');
    }

    final RoomInviteStatus nextStatus =
        accept ? RoomInviteStatus.accepted : RoomInviteStatus.declined;

    await firestore.collection('room_invites').doc(trimmedId).update(
      <String, dynamic>{
        'status': nextStatus.value,
      },
    );
  }

  @override
  Stream<List<RoomInvite>> watchIncomingRoomInvites(String receiverUid) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedUid = receiverUid.trim();
    if (firestore == null || trimmedUid.isEmpty) {
      return Stream<List<RoomInvite>>.value(const <RoomInvite>[]);
    }

    final StreamController<List<RoomInvite>> controller =
        StreamController<List<RoomInvite>>();
    List<RoomInvite> latestRawInvites = const <RoomInvite>[];
    Set<String> latestBlockedUids = const <String>{};
    bool hasInvitesSnapshot = false;

    void emitFiltered() {
      if (!hasInvitesSnapshot || controller.isClosed) {
        return;
      }
      controller.add(
        filterAndSortPendingInvites(
          latestRawInvites,
          blockedUids: latestBlockedUids,
        ),
      );
    }

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? invitesSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? blockedSub;

    controller.onListen = () {
      blockedSub = firestore
          .collection('users')
          .doc(trimmedUid)
          .collection('blocked_users')
          .snapshots()
          .listen(
        (QuerySnapshot<Map<String, dynamic>> snapshot) {
          final Set<String> blocked = <String>{};
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in snapshot.docs) {
            final String uid =
                (doc.data()['uid'] as String?)?.trim() ?? doc.id;
            if (uid.isNotEmpty) {
              blocked.add(uid);
            }
          }
          latestBlockedUids = Set<String>.unmodifiable(blocked);
          emitFiltered();
        },
        onError: (_) {},
      );

      invitesSub = firestore
          .collection('room_invites')
          .where('receiverUid', isEqualTo: trimmedUid)
          .snapshots()
          .listen(
        (QuerySnapshot<Map<String, dynamic>> snapshot) {
          latestRawInvites = snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    mapDocumentToInvite(doc.id, doc.data()),
              )
              .toList(growable: false);
          hasInvitesSnapshot = true;
          emitFiltered();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) {
            controller.addError(mapStreamError(error), stackTrace);
          }
        },
      );
    };

    controller.onCancel = () async {
      final StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
          activeInvitesSub = invitesSub;
      final StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
          activeBlockedSub = blockedSub;
      invitesSub = null;
      blockedSub = null;
      await Future.wait(<Future<void>>[
        if (activeInvitesSub != null) activeInvitesSub.cancel(),
        if (activeBlockedSub != null) activeBlockedSub.cancel(),
      ]);
    };

    return controller.stream;
  }

  @override
  Stream<Set<String>> watchSentPendingInviteUids({
    required String roomId,
    required String senderUid,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    final String trimmedSenderUid = senderUid.trim();
    if (firestore == null ||
        trimmedRoomId.isEmpty ||
        trimmedSenderUid.isEmpty) {
      return Stream<Set<String>>.value(const <String>{});
    }

    return firestore
        .collection('room_invites')
        .where('senderUid', isEqualTo: trimmedSenderUid)
        .where('roomId', isEqualTo: trimmedRoomId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final Iterable<RoomInvite> parsed = snapshot.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            mapDocumentToInvite(doc.id, doc.data()),
      );
      return extractPendingReceiverUids(parsed);
    }).handleError((Object error, StackTrace stackTrace) {
      Error.throwWithStackTrace(mapStreamError(error), stackTrace);
    });
  }
}
