import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/game_room.dart';
import '../../domain/entities/room_participant.dart';
import '../../domain/exceptions/room_exception.dart';
import '../../domain/repositories/room_repository.dart';

class FirebaseRoomRepository implements RoomRepository {
  FirebaseRoomRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore;

  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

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

  static String normalizeCode(String rawCode) {
    String cleaned = rawCode.trim().toUpperCase();
    while (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1).trim();
    }
    return cleaned;
  }

  static String buildDeterministicInviteId({
    required String roomId,
    required String uid,
  }) {
    return '${roomId.trim()}_${uid.trim()}';
  }

  static bool shouldExpireInviteOnLeave(String? rawStatus) {
    final String normalized = (rawStatus ?? '').trim().toLowerCase();
    return normalized == 'pending' || normalized == 'accepted';
  }

  static String generateRoomCode([Random? random]) {
    final Random rng = random ?? Random.secure();
    final StringBuffer buffer = StringBuffer('MAF');
    for (int i = 0; i < 3; i++) {
      buffer.write(_codeChars[rng.nextInt(_codeChars.length)]);
    }
    return buffer.toString();
  }

  Future<String> _generateUniqueRoomCode(
    CollectionReference<Map<String, dynamic>> roomsRef,
  ) async {
    final Random rng = Random.secure();
    for (int attempt = 0; attempt < 6; attempt++) {
      final String candidate = generateRoomCode(rng);
      final QuerySnapshot<Map<String, dynamic>> existing = await roomsRef
          .where('roomCode', isEqualTo: candidate)
          .where('status', isEqualTo: GameRoomStatus.waiting.value)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) {
        return candidate;
      }
    }
    final StringBuffer fallback = StringBuffer();
    for (int i = 0; i < 6; i++) {
      fallback.write(_codeChars[rng.nextInt(_codeChars.length)]);
    }
    return fallback.toString();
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

  Map<String, dynamic> _participantToMap(RoomParticipant participant) {
    return <String, dynamic>{
      'uid': participant.uid,
      'displayName': participant.displayName,
      'playerTag': participant.playerTag,
      'seatNumber': participant.seatNumber,
      'isHost': participant.isHost,
      'isReady': participant.isReady,
      'joinedAt': Timestamp.fromDate(participant.joinedAt),
    };
  }

  RoomParticipant _mapToParticipant(Map<String, dynamic> data) {
    return RoomParticipant(
      uid: (data['uid'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? 'لاعب',
      playerTag: (data['playerTag'] as String?) ?? 'MAF000',
      seatNumber: (data['seatNumber'] as num?)?.toInt() ?? 1,
      isHost: (data['isHost'] as bool?) ?? false,
      isReady: (data['isReady'] as bool?) ?? true,
      joinedAt: _parseTimestamp(data['joinedAt']),
    );
  }

  GameRoom _mapDocToRoom(String roomId, Map<String, dynamic> data) {
    final List<dynamic> rawParticipants =
        (data['participants'] as List<dynamic>?) ?? const <dynamic>[];
    final List<RoomParticipant> parsedParticipants = rawParticipants
        .whereType<Map<String, dynamic>>()
        .map(_mapToParticipant)
        .toList();
    parsedParticipants.sort(
      (RoomParticipant a, RoomParticipant b) =>
          a.seatNumber.compareTo(b.seatNumber),
    );

    return GameRoom(
      roomId: (data['roomId'] as String?) ?? roomId,
      roomCode: (data['roomCode'] as String?) ?? 'MAF000',
      hostUid: (data['hostUid'] as String?) ?? '',
      status: GameRoomStatus.fromString(
        (data['status'] as String?) ?? GameRoomStatus.waiting.value,
      ),
      maxPlayers: (data['maxPlayers'] as num?)?.toInt() ?? 18,
      participants: List<RoomParticipant>.unmodifiable(parsedParticipants),
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Future<void> _expireStaleRoomInvites({
    required FirebaseFirestore firestore,
    required String roomId,
    required String receiverUid,
  }) async {
    try {
      final String inviteId = buildDeterministicInviteId(
        roomId: roomId,
        uid: receiverUid,
      );
      await firestore
          .collection('room_invites')
          .doc(inviteId)
          .update(<String, dynamic>{'status': 'expired'});
    } catch (_) {}
  }

  @override
  Future<GameRoom> createRoom({
    required PlayerProfile host,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomException('لا يتوفر اتصال بالخادم حالياً');
    }

    final CollectionReference<Map<String, dynamic>> roomsRef =
        firestore.collection('rooms');
    final DocumentReference<Map<String, dynamic>> docRef = roomsRef.doc();
    final String uniqueCode = await _generateUniqueRoomCode(roomsRef);
    final DateTime now = DateTime.now();

    final RoomParticipant hostParticipant = RoomParticipant(
      uid: host.uid,
      displayName: host.displayName,
      playerTag: host.playerTag,
      seatNumber: 1,
      isHost: true,
      isReady: true,
      joinedAt: now,
    );

    final GameRoom createdRoom = GameRoom(
      roomId: docRef.id,
      roomCode: uniqueCode,
      hostUid: host.uid,
      status: GameRoomStatus.waiting,
      maxPlayers: 18,
      participants: <RoomParticipant>[hostParticipant],
      createdAt: now,
    );

    await docRef.set(<String, dynamic>{
      'roomId': createdRoom.roomId,
      'roomCode': createdRoom.roomCode,
      'hostUid': createdRoom.hostUid,
      'status': createdRoom.status.value,
      'maxPlayers': createdRoom.maxPlayers,
      'participants': <Map<String, dynamic>>[
        _participantToMap(hostParticipant),
      ],
      'createdAt': Timestamp.fromDate(now),
    });

    await docRef
        .collection('participants')
        .doc(host.uid)
        .set(_participantToMap(hostParticipant));

    return createdRoom;
  }

  @override
  Future<GameRoom> joinRoomByCode({
    required String roomCode,
    required PlayerProfile player,
  }) async {
    final String normalizedCode = normalizeCode(roomCode);
    if (normalizedCode.isEmpty) {
      throw const RoomException('يرجى إدخال كود الغرفة');
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomException('لا يتوفر اتصال بالخادم حالياً');
    }

    final QuerySnapshot<Map<String, dynamic>> query = await firestore
        .collection('rooms')
        .where('roomCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw const RoomException('لم يتم العثور على غرفة بهذا الكود');
    }

    return joinRoomById(
      roomId: query.docs.first.id,
      player: player,
    );
  }

  @override
  Future<GameRoom> joinRoomById({
    required String roomId,
    required PlayerProfile player,
  }) async {
    final String trimmedId = roomId.trim();
    if (trimmedId.isEmpty) {
      throw const RoomException('معرف الغرفة غير صالح');
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const RoomException('لا يتوفر اتصال بالخادم حالياً');
    }

    final DocumentReference<Map<String, dynamic>> roomRef =
        firestore.collection('rooms').doc(trimmedId);

    return firestore.runTransaction<GameRoom>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(roomRef);

      if (!snapshot.exists || snapshot.data() == null) {
        throw const RoomException('الغرفة غير موجودة أو تم إغلاقها');
      }

      final GameRoom currentRoom = _mapDocToRoom(trimmedId, snapshot.data()!);

      for (final RoomParticipant existing in currentRoom.participants) {
        if (existing.uid == player.uid) {
          return currentRoom;
        }
      }

      if (!currentRoom.isWaiting) {
        throw const RoomException('بدأت الجولة في هذه الغرفة بالفعل');
      }

      if (currentRoom.participants.length >= currentRoom.maxPlayers) {
        throw const RoomException('الغرفة ممتلئة بالكامل (18 لاعب)');
      }

      final int assignedSeat = currentRoom.participants.length + 1;
      final DateTime now = DateTime.now();
      final RoomParticipant joinedParticipant = RoomParticipant(
        uid: player.uid,
        displayName: player.displayName,
        playerTag: player.playerTag,
        seatNumber: assignedSeat,
        isHost: player.uid == currentRoom.hostUid,
        isReady: true,
        joinedAt: now,
      );

      final List<RoomParticipant> updatedParticipants =
          List<RoomParticipant>.from(currentRoom.participants)
            ..add(joinedParticipant);

      transaction.update(roomRef, <String, dynamic>{
        'participants': updatedParticipants.map(_participantToMap).toList(),
      });

      transaction.set(
        roomRef.collection('participants').doc(player.uid),
        _participantToMap(joinedParticipant),
      );

      return currentRoom.copyWith(
        participants: List<RoomParticipant>.unmodifiable(updatedParticipants),
      );
    });
  }

  @override
  Future<void> leaveRoom({
    required String roomId,
    required String uid,
  }) async {
    final String trimmedId = roomId.trim();
    final String trimmedUid = uid.trim();
    if (trimmedId.isEmpty || trimmedUid.isEmpty) {
      return;
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      return;
    }

    final DocumentReference<Map<String, dynamic>> roomRef =
        firestore.collection('rooms').doc(trimmedId);

    await firestore.runTransaction<void>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(roomRef);

      if (!snapshot.exists || snapshot.data() == null) {
        return;
      }

      final GameRoom currentRoom = _mapDocToRoom(trimmedId, snapshot.data()!);

      if (currentRoom.hostUid == trimmedUid && currentRoom.isWaiting) {
        transaction.delete(roomRef.collection('participants').doc(trimmedUid));
        transaction.delete(roomRef);
        return;
      }

      final List<RoomParticipant> remaining = currentRoom.participants
          .where((RoomParticipant p) => p.uid != trimmedUid)
          .toList()
        ..sort(
          (RoomParticipant a, RoomParticipant b) =>
              a.seatNumber.compareTo(b.seatNumber),
        );

      if (remaining.isEmpty) {
        transaction.delete(roomRef.collection('participants').doc(trimmedUid));
        transaction.delete(roomRef);
        return;
      }

      final List<RoomParticipant> reindexed = <RoomParticipant>[];
      for (int i = 0; i < remaining.length; i++) {
        final RoomParticipant updated =
            remaining[i].copyWith(seatNumber: i + 1);
        reindexed.add(updated);
        transaction.set(
          roomRef.collection('participants').doc(updated.uid),
          _participantToMap(updated),
        );
      }

      transaction.delete(roomRef.collection('participants').doc(trimmedUid));
      transaction.update(roomRef, <String, dynamic>{
        'participants': reindexed.map(_participantToMap).toList(),
      });
    });

    await _expireStaleRoomInvites(
      firestore: firestore,
      roomId: trimmedId,
      receiverUid: trimmedUid,
    );
  }

  @override
  Stream<GameRoom?> watchRoom(String roomId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedId = roomId.trim();
    if (firestore == null || trimmedId.isEmpty) {
      return Stream<GameRoom?>.value(null);
    }

    return firestore
        .collection('rooms')
        .doc(trimmedId)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return _mapDocToRoom(trimmedId, snapshot.data()!);
    }).handleError((_) {});
  }
}
