import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../game/domain/entities/game_role.dart';
import '../../../game/domain/entities/playable_card.dart';
import '../../../game/domain/services/role_shuffler.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/domain/entities/room_participant.dart';
import '../../domain/entities/online_game_session.dart';
import '../../domain/entities/online_player_slot.dart';
import '../../domain/exceptions/online_game_exception.dart';
import '../../domain/repositories/online_game_repository.dart';

class FirebaseOnlineGameRepository implements OnlineGameRepository {
  FirebaseOnlineGameRepository({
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

  Map<String, dynamic> _slotToMap(OnlinePlayerSlot slot) {
    return <String, dynamic>{
      'uid': slot.uid,
      'displayName': slot.displayName,
      'playerTag': slot.playerTag,
      'seatNumber': slot.seatNumber,
      'isHost': slot.isHost,
      'isEliminated': slot.isEliminated,
      'revealedRoleId': slot.revealedRole?.id,
    };
  }

  OnlinePlayerSlot _mapToSlot(Map<String, dynamic> data) {
    final String? revealedRoleId = data['revealedRoleId'] as String?;
    return OnlinePlayerSlot(
      uid: (data['uid'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? 'لاعب',
      playerTag: (data['playerTag'] as String?) ?? 'MAF000',
      seatNumber: (data['seatNumber'] as num?)?.toInt() ?? 1,
      isHost: (data['isHost'] as bool?) ?? false,
      isEliminated: (data['isEliminated'] as bool?) ?? false,
      revealedRole:
          revealedRoleId != null ? GameRole.findById(revealedRoleId) : null,
    );
  }

  OnlineGameSession _mapDocToSession(String roomId, Map<String, dynamic> data) {
    final List<dynamic> rawOptionalIds =
        (data['selectedOptionalRoleIds'] as List<dynamic>?) ??
            const <dynamic>[];
    final List<GameRole> optionalRoles = <GameRole>[];
    for (final Object? rawId in rawOptionalIds) {
      if (rawId is String) {
        final GameRole? found = GameRole.findById(rawId);
        if (found != null) {
          optionalRoles.add(found);
        }
      }
    }

    final List<dynamic> rawSlots =
        (data['slots'] as List<dynamic>?) ?? const <dynamic>[];
    final List<OnlinePlayerSlot> slots = rawSlots
        .whereType<Map<String, dynamic>>()
        .map(_mapToSlot)
        .toList()
      ..sort(
        (OnlinePlayerSlot a, OnlinePlayerSlot b) =>
            a.seatNumber.compareTo(b.seatNumber),
      );

    return OnlineGameSession(
      roomId: (data['roomId'] as String?) ?? roomId,
      roomCode: (data['roomCode'] as String?) ?? 'MAF000',
      hostUid: (data['hostUid'] as String?) ?? '',
      roundNumber: (data['roundNumber'] as num?)?.toInt() ?? 1,
      phase: OnlineGamePhase.fromString(
        (data['phase'] as String?) ?? OnlineGamePhase.cardReveal.value,
      ),
      selectedOptionalRoles: List<GameRole>.unmodifiable(optionalRoles),
      slots: List<OnlinePlayerSlot>.unmodifiable(slots),
      aliveMafiaCount: (data['aliveMafiaCount'] as num?)?.toInt() ?? 0,
      aliveGoodCount: (data['aliveGoodCount'] as num?)?.toInt() ?? 0,
      winnerFaction: data['winnerFaction'] as String?,
    );
  }

  @override
  Future<void> startOnlineRound({
    required GameRoom room,
    required List<GameRole> optionalRoles,
  }) async {
    if (room.participants.length < GameRoom.minPlayersToStart) {
      throw const OnlineGameException(
        'يجب تواجد 6 لاعبين على الأقل لبدء الجولة',
      );
    }

    final FirebaseFirestore? firestore = _resolveFirestore();
    if (firestore == null) {
      throw const OnlineGameException('لا يتوفر اتصال بالخادم حالياً');
    }

    final List<RoomParticipant> sortedParticipants =
        List<RoomParticipant>.from(room.participants)
          ..sort(
            (RoomParticipant a, RoomParticipant b) =>
                a.seatNumber.compareTo(b.seatNumber),
          );

    final Set<String> optionalRoleIds =
        optionalRoles.map((GameRole r) => r.id).toSet();

    final List<PlayableCard> shuffledDeck = RoleShuffler.buildShuffledDeck(
      playerCount: sortedParticipants.length,
      enabledOptionalRoleIds: optionalRoleIds,
    );

    final DocumentReference<Map<String, dynamic>> roomRef =
        firestore.collection('rooms').doc(room.roomId);
    final DocumentReference<Map<String, dynamic>> sessionRef =
        roomRef.collection('session').doc('current');

    int initialMafiaCount = 0;
    int initialGoodCount = 0;
    final List<OnlinePlayerSlot> initialSlots = <OnlinePlayerSlot>[];
    final WriteBatch batch = firestore.batch();

    for (int i = 0; i < sortedParticipants.length; i++) {
      final RoomParticipant participant = sortedParticipants[i];
      final GameRole secretRole = shuffledDeck[i].role;

      if (secretRole.team == RoleTeam.mafia) {
        initialMafiaCount++;
      } else {
        initialGoodCount++;
      }

      final DocumentReference<Map<String, dynamic>> privateRoleRef =
          roomRef.collection('private_roles').doc(participant.uid);

      batch.set(privateRoleRef, <String, dynamic>{
        'uid': participant.uid,
        'seatNumber': participant.seatNumber,
        'roleId': secretRole.id,
      });

      initialSlots.add(
        OnlinePlayerSlot(
          uid: participant.uid,
          displayName: participant.displayName,
          playerTag: participant.playerTag,
          seatNumber: participant.seatNumber,
          isHost: participant.isHost,
          isEliminated: false,
          revealedRole: null,
        ),
      );
    }

    batch.set(sessionRef, <String, dynamic>{
      'roomId': room.roomId,
      'roomCode': room.roomCode,
      'hostUid': room.hostUid,
      'roundNumber': 1,
      'phase': OnlineGamePhase.cardReveal.value,
      'selectedOptionalRoleIds': optionalRoleIds.toList(growable: false),
      'slots': initialSlots.map(_slotToMap).toList(growable: false),
      'aliveMafiaCount': initialMafiaCount,
      'aliveGoodCount': initialGoodCount,
      'winnerFaction': null,
    });

    batch.update(roomRef, <String, dynamic>{
      'status': GameRoomStatus.playing.value,
    });

    await batch.commit();
  }

  @override
  Stream<OnlineGameSession?> watchSession(String roomId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    if (firestore == null || trimmedRoomId.isEmpty) {
      return Stream<OnlineGameSession?>.value(null);
    }

    return firestore
        .collection('rooms')
        .doc(trimmedRoomId)
        .collection('session')
        .doc('current')
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return _mapDocToSession(trimmedRoomId, snapshot.data()!);
    }).handleError((_) {});
  }

  @override
  Stream<GameRole?> watchMySecretRole({
    required String roomId,
    required String uid,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    final String trimmedUid = uid.trim();
    if (firestore == null || trimmedRoomId.isEmpty || trimmedUid.isEmpty) {
      return Stream<GameRole?>.value(null);
    }

    return firestore
        .collection('rooms')
        .doc(trimmedRoomId)
        .collection('private_roles')
        .doc(trimmedUid)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      final String? roleId = snapshot.data()!['roleId'] as String?;
      if (roleId == null) {
        return null;
      }
      return GameRole.findById(roleId);
    }).handleError((_) {});
  }

  @override
  Future<void> advancePhase({
    required String roomId,
    required String nextPhase,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    if (firestore == null || trimmedRoomId.isEmpty) {
      throw const OnlineGameException('لا يتوفر اتصال بالخادم حالياً');
    }

    await firestore
        .collection('rooms')
        .doc(trimmedRoomId)
        .collection('session')
        .doc('current')
        .update(<String, dynamic>{
      'phase': nextPhase,
    });
  }

  @override
  Future<void> eliminateAndRevealPlayer({
    required String roomId,
    required String targetUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    final String trimmedTargetUid = targetUid.trim();
    if (firestore == null ||
        trimmedRoomId.isEmpty ||
        trimmedTargetUid.isEmpty) {
      throw const OnlineGameException('لا يتوفر اتصال بالخادم حالياً');
    }

    final DocumentReference<Map<String, dynamic>> roomRef =
        firestore.collection('rooms').doc(trimmedRoomId);
    final DocumentReference<Map<String, dynamic>> sessionRef =
        roomRef.collection('session').doc('current');
    final DocumentReference<Map<String, dynamic>> privateRoleRef =
        roomRef.collection('private_roles').doc(trimmedTargetUid);

    await firestore.runTransaction<void>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> sessionSnap =
          await transaction.get(sessionRef);
      final DocumentSnapshot<Map<String, dynamic>> roleSnap =
          await transaction.get(privateRoleRef);

      if (!sessionSnap.exists || sessionSnap.data() == null) {
        throw const OnlineGameException('جلسة اللعب غير موجودة');
      }
      if (!roleSnap.exists || roleSnap.data() == null) {
        throw const OnlineGameException('تعذر العثور على بطاقة اللاعب السرية');
      }

      final OnlineGameSession currentSession =
          _mapDocToSession(trimmedRoomId, sessionSnap.data()!);
      final String? roleId = roleSnap.data()!['roleId'] as String?;
      final GameRole? secretRole =
          roleId != null ? GameRole.findById(roleId) : null;
      if (secretRole == null) {
        throw const OnlineGameException('بيانات الدور غير صالحة');
      }

      final int slotIndex = currentSession.slots
          .indexWhere((OnlinePlayerSlot s) => s.uid == trimmedTargetUid);
      if (slotIndex == -1) {
        throw const OnlineGameException('اللاعب غير موجود في هذه الجولة');
      }

      final OnlinePlayerSlot targetSlot = currentSession.slots[slotIndex];
      if (targetSlot.isEliminated) {
        return;
      }

      final List<OnlinePlayerSlot> updatedSlots =
          List<OnlinePlayerSlot>.from(currentSession.slots);
      updatedSlots[slotIndex] = targetSlot.copyWith(
        isEliminated: true,
        revealedRole: secretRole,
      );

      final int nextAliveMafia = secretRole.team == RoleTeam.mafia
          ? max(0, currentSession.aliveMafiaCount - 1)
          : currentSession.aliveMafiaCount;

      final int nextAliveGood = secretRole.team == RoleTeam.citizens
          ? max(0, currentSession.aliveGoodCount - 1)
          : currentSession.aliveGoodCount;

      String? winnerFaction = currentSession.winnerFaction;
      OnlineGamePhase nextPhase = currentSession.phase;

      if (nextAliveMafia == 0) {
        winnerFaction = 'citizens';
        nextPhase = OnlineGamePhase.finished;
      } else if (nextAliveMafia >= nextAliveGood) {
        winnerFaction = 'mafia';
        nextPhase = OnlineGamePhase.finished;
      }

      transaction.update(sessionRef, <String, dynamic>{
        'slots': updatedSlots.map(_slotToMap).toList(growable: false),
        'aliveMafiaCount': nextAliveMafia,
        'aliveGoodCount': nextAliveGood,
        'phase': nextPhase.value,
        'winnerFaction': winnerFaction,
      });

      if (nextPhase == OnlineGamePhase.finished) {
        transaction.update(roomRef, <String, dynamic>{
          'status': GameRoomStatus.finished.value,
        });
      }
    });
  }

  @override
  Future<void> resetRoomForNewRound(String roomId) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String trimmedRoomId = roomId.trim();
    if (firestore == null || trimmedRoomId.isEmpty) {
      throw const OnlineGameException('لا يتوفر اتصال بالخادم حالياً');
    }

    final DocumentReference<Map<String, dynamic>> roomRef =
        firestore.collection('rooms').doc(trimmedRoomId);
    final DocumentReference<Map<String, dynamic>> sessionRef =
        roomRef.collection('session').doc('current');

    final WriteBatch batch = firestore.batch();
    batch.delete(sessionRef);
    batch.update(roomRef, <String, dynamic>{
      'status': GameRoomStatus.waiting.value,
    });
    await batch.commit();
  }
}
