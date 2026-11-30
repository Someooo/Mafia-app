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

  RoomInvite _mapDocToInvite(String docId, Map<String, dynamic> data) {
    return RoomInvite(
      inviteId: (data['inviteId'] as String?) ?? docId,
      roomId: (data['roomId'] as String?) ?? '',
      roomCode: (data['roomCode'] as String?) ?? 'MAF000',
      senderUid: (data['senderUid'] as String?) ?? '',
      senderName: (data['senderName'] as String?) ?? 'لاعب',
      senderTag: (data['senderTag'] as String?) ?? 'MAF000',
      receiverUid: (data['receiverUid'] as String?) ?? '',
      status: RoomInviteStatus.fromString(
        (data['status'] as String?) ?? RoomInviteStatus.pending.value,
      ),
      createdAt: _parseTimestamp(data['createdAt']),
    );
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

    final bool alreadyInRoom = room.participants.any(
      (RoomParticipant p) => p.uid == friend.uid,
    );
    if (alreadyInRoom) {
      throw const RoomInviteException('هذا الصديق موجود في الغرفة بالفعل');
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomInviteException('لا يتوفر اتصال بالخادم حالياً');
    }

    final CollectionReference<Map<String, dynamic>> invitesRef =
        firestore.collection('room_invites');

    final QuerySnapshot<Map<String, dynamic>> duplicateCheck = await invitesRef
        .where('roomId', isEqualTo: room.roomId)
        .where('receiverUid', isEqualTo: friend.uid)
        .where('status', isEqualTo: RoomInviteStatus.pending.value)
        .limit(1)
        .get();

    if (duplicateCheck.docs.isNotEmpty) {
      throw const RoomInviteException('تم إرسال دعوة لهذا الصديق مسبقاً');
    }

    final String inviteId = '${room.roomId}_${friend.uid}';
    await invitesRef.doc(inviteId).set(<String, dynamic>{
      'inviteId': inviteId,
      'roomId': room.roomId,
      'roomCode': room.roomCode,
      'senderUid': sender.uid,
      'senderName': sender.displayName,
      'senderTag': sender.playerTag,
      'receiverUid': friend.uid,
      'status': RoomInviteStatus.pending.value,
      'createdAt': Timestamp.fromDate(DateTime.now()),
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

    return firestore
        .collection('room_invites')
        .where('receiverUid', isEqualTo: trimmedUid)
        .where('status', isEqualTo: RoomInviteStatus.pending.value)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<RoomInvite> parsed = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                _mapDocToInvite(doc.id, doc.data()),
          )
          .toList()
        ..sort(
          (RoomInvite a, RoomInvite b) => b.createdAt.compareTo(a.createdAt),
        );
      return List<RoomInvite>.unmodifiable(parsed);
    }).handleError((_) {});
  }

  @override
  Stream<Set<String>> watchSentPendingInviteUids(String roomId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    if (firestore == null || trimmedRoomId.isEmpty) {
      return Stream<Set<String>>.value(const <String>{});
    }

    return firestore
        .collection('room_invites')
        .where('roomId', isEqualTo: trimmedRoomId)
        .where('status', isEqualTo: RoomInviteStatus.pending.value)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final Set<String> uids = <String>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final String? receiverUid = doc.data()['receiverUid'] as String?;
        if (receiverUid != null && receiverUid.isNotEmpty) {
          uids.add(receiverUid);
        }
      }
      return Set<String>.unmodifiable(uids);
    }).handleError((_) {});
  }
}
