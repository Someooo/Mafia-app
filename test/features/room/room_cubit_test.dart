import 'dart:async';

import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/room/data/repositories/firebase_room_repository.dart';
import 'package:barber_sync/features/room/domain/entities/game_room.dart';
import 'package:barber_sync/features/room/domain/entities/room_participant.dart';
import 'package:barber_sync/features/room/domain/exceptions/room_exception.dart';
import 'package:barber_sync/features/room/domain/repositories/room_repository.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_cubit.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_state.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRoomRepository implements RoomRepository {
  FakeRoomRepository({this.onParticipantLeft});

  final Future<void> Function(String roomId, String uid)? onParticipantLeft;
  final Map<String, GameRoom> _roomsById = <String, GameRoom>{};
  final Map<String, StreamController<GameRoom?>> _controllers =
      <String, StreamController<GameRoom?>>{};
  int _roomCounter = 0;

  StreamController<GameRoom?> _controllerFor(String roomId) {
    return _controllers.putIfAbsent(
      roomId,
      () => StreamController<GameRoom?>.broadcast(),
    );
  }

  void _emitRoom(String roomId) {
    final StreamController<GameRoom?> controller = _controllerFor(roomId);
    if (!controller.isClosed) {
      controller.add(_roomsById[roomId]);
    }
  }

  @override
  Future<GameRoom> createRoom({
    required PlayerProfile host,
  }) async {
    _roomCounter++;
    final String roomId = 'room_$_roomCounter';
    final String roomCode = 'MAF94$_roomCounter';
    final DateTime now = DateTime.utc(2026, 11, 30);

    final RoomParticipant hostParticipant = RoomParticipant(
      uid: host.uid,
      displayName: host.displayName,
      playerTag: host.playerTag,
      seatNumber: 1,
      isHost: true,
      isReady: true,
      joinedAt: now,
    );

    final GameRoom room = GameRoom(
      roomId: roomId,
      roomCode: roomCode,
      hostUid: host.uid,
      status: GameRoomStatus.waiting,
      maxPlayers: 18,
      participants: <RoomParticipant>[hostParticipant],
      createdAt: now,
    );

    _roomsById[roomId] = room;
    _emitRoom(roomId);
    return room;
  }

  @override
  Future<GameRoom> joinRoomByCode({
    required String roomCode,
    required PlayerProfile player,
  }) async {
    final String normalized = FirebaseRoomRepository.normalizeCode(roomCode);
    for (final GameRoom room in _roomsById.values) {
      if (FirebaseRoomRepository.normalizeCode(room.roomCode) == normalized) {
        return joinRoomById(roomId: room.roomId, player: player);
      }
    }
    throw const RoomException('لم يتم العثور على غرفة بهذا الكود');
  }

  @override
  Future<GameRoom> joinRoomById({
    required String roomId,
    required PlayerProfile player,
  }) async {
    final GameRoom? current = _roomsById[roomId];
    if (current == null) {
      throw const RoomException('الغرفة غير موجودة أو تم إغلاقها');
    }

    for (final RoomParticipant existing in current.participants) {
      if (existing.uid == player.uid) {
        return current;
      }
    }

    if (!current.isWaiting) {
      throw const RoomException('بدأت الجولة في هذه الغرفة بالفعل');
    }

    if (current.participants.length >= current.maxPlayers) {
      throw const RoomException('الغرفة ممتلئة بالكامل (18 لاعب)');
    }

    final RoomParticipant joined = RoomParticipant(
      uid: player.uid,
      displayName: player.displayName,
      playerTag: player.playerTag,
      seatNumber: current.participants.length + 1,
      isHost: player.uid == current.hostUid,
      isReady: true,
      joinedAt: DateTime.utc(2026, 11, 30),
    );

    final List<RoomParticipant> updatedParticipants =
        List<RoomParticipant>.from(current.participants)..add(joined);
    final GameRoom updatedRoom = current.copyWith(
      participants: List<RoomParticipant>.unmodifiable(updatedParticipants),
    );

    _roomsById[roomId] = updatedRoom;
    _emitRoom(roomId);
    return updatedRoom;
  }

  @override
  Future<void> leaveRoom({
    required String roomId,
    required String uid,
  }) async {
    final GameRoom? current = _roomsById[roomId];
    if (current == null) {
      return;
    }

    if (current.hostUid == uid && current.isWaiting) {
      _roomsById.remove(roomId);
      _emitRoom(roomId);
      return;
    }

    final List<RoomParticipant> remaining = current.participants
        .where((RoomParticipant p) => p.uid != uid)
        .toList();

    final List<RoomParticipant> reindexed = <RoomParticipant>[];
    for (int i = 0; i < remaining.length; i++) {
      reindexed.add(remaining[i].copyWith(seatNumber: i + 1));
    }

    _roomsById[roomId] = current.copyWith(
      participants: List<RoomParticipant>.unmodifiable(reindexed),
    );
    _emitRoom(roomId);
    if (onParticipantLeft != null) {
      await onParticipantLeft!(roomId, uid);
    }
  }

  @override
  Stream<GameRoom?> watchRoom(String roomId) {
    return _controllerFor(roomId).stream;
  }

  Future<void> dispose() async {
    for (final StreamController<GameRoom?> controller in _controllers.values) {
      await controller.close();
    }
  }
}

void main() {
  final PlayerProfile hostProfile = PlayerProfile(
    uid: 'uid_host',
    displayName: 'سامي',
    playerTag: 'MAF100',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  final PlayerProfile player2Profile = PlayerProfile(
    uid: 'uid_p2',
    displayName: 'خالد',
    playerTag: 'MAF200',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  final PlayerProfile player3Profile = PlayerProfile(
    uid: 'uid_p3',
    displayName: 'فهد',
    playerTag: 'MAF300',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  group('GameRoom & RoomCubit Multiplayer Room Tests', () {
    test(
      'createRoom assigns host to seat #1 with isHost: true and generates valid QR payload',
      () async {
        final FakeRoomRepository repository = FakeRoomRepository();
        final RoomCubit cubit = RoomCubit(repository: repository);

        final GameRoom? created = await cubit.createRoom(host: hostProfile);
        expect(created, isNotNull);
        expect(cubit.state.status, RoomStatus.inLobby);
        expect(created!.roomCode, 'MAF941');
        expect(created.hostUid, hostProfile.uid);
        expect(created.participants.length, 1);
        expect(created.participants.first.seatNumber, 1);
        expect(created.participants.first.isHost, isTrue);
        expect(created.qrPayload, 'mafia_room:room_1');
        expect(
          GameRoom.parseRoomIdFromQrPayload(created.qrPayload),
          'room_1',
        );
        expect(
          GameRoom.parseRoomIdFromQrPayload('invalid_payload'),
          isNull,
        );

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'joinByCode and joinByQrPayload assign sequential seat numbers and handle duplicate joins idempotently',
      () async {
        final FakeRoomRepository repository = FakeRoomRepository();
        final RoomCubit hostCubit = RoomCubit(repository: repository);
        final RoomCubit p2Cubit = RoomCubit(repository: repository);
        final RoomCubit p3Cubit = RoomCubit(repository: repository);

        final GameRoom? room = await hostCubit.createRoom(host: hostProfile);
        expect(room, isNotNull);

        final GameRoom? joinedP2 = await p2Cubit.joinByCode(
          roomCode: room!.roomCode.toLowerCase(),
          player: player2Profile,
        );
        expect(joinedP2, isNotNull);
        expect(joinedP2!.participants.length, 2);
        expect(joinedP2.participants[1].uid, player2Profile.uid);
        expect(joinedP2.participants[1].seatNumber, 2);
        expect(joinedP2.participants[1].isHost, isFalse);

        final GameRoom? joinedP3 = await p3Cubit.joinByQrPayload(
          qrPayload: room.qrPayload,
          player: player3Profile,
        );
        expect(joinedP3, isNotNull);
        expect(joinedP3!.participants.length, 3);
        expect(joinedP3.participants[2].uid, player3Profile.uid);
        expect(joinedP3.participants[2].seatNumber, 3);

        final GameRoom? duplicateJoinP2 = await p2Cubit.joinByCode(
          roomCode: room.roomCode,
          player: player2Profile,
        );
        expect(duplicateJoinP2!.participants.length, 3);

        await Future<void>.delayed(Duration.zero);
        expect(hostCubit.state.room!.participants.length, 3);

        await hostCubit.close();
        await p2Cubit.close();
        await p3Cubit.close();
        await repository.dispose();
      },
    );

    test(
      'leaveRoom re-indexes remaining participant seat numbers and closes room when host leaves',
      () async {
        final FakeRoomRepository repository = FakeRoomRepository();
        final RoomCubit hostCubit = RoomCubit(repository: repository);
        final RoomCubit p2Cubit = RoomCubit(repository: repository);
        final RoomCubit p3Cubit = RoomCubit(repository: repository);

        final GameRoom? room = await hostCubit.createRoom(host: hostProfile);
        await p2Cubit.joinByCode(
          roomCode: room!.roomCode,
          player: player2Profile,
        );
        await p3Cubit.joinByQrPayload(
          qrPayload: room.qrPayload,
          player: player3Profile,
        );

        await p2Cubit.leaveCurrentRoom(uid: player2Profile.uid);
        await Future<void>.delayed(Duration.zero);

        expect(p2Cubit.state.status, RoomStatus.initial);
        expect(hostCubit.state.room!.participants.length, 2);
        expect(hostCubit.state.room!.participants[0].seatNumber, 1);
        expect(hostCubit.state.room!.participants[1].uid, player3Profile.uid);
        expect(hostCubit.state.room!.participants[1].seatNumber, 2);

        await hostCubit.leaveCurrentRoom(uid: hostProfile.uid);
        await Future<void>.delayed(Duration.zero);

        expect(hostCubit.state.status, RoomStatus.initial);
        expect(p3Cubit.state.status, RoomStatus.initial);
        expect(p3Cubit.state.room, isNull);

        await hostCubit.close();
        await p2Cubit.close();
        await p3Cubit.close();
        await repository.dispose();
      },
    );

    test(
      'buildDeterministicInviteId and shouldExpireInviteOnLeave match room_invites deterministic doc convention',
      () {
        expect(
          FirebaseRoomRepository.buildDeterministicInviteId(
            roomId: 'room_1',
            uid: 'uid_p2',
          ),
          'room_1_uid_p2',
        );
        expect(
          FirebaseRoomRepository.shouldExpireInviteOnLeave('pending'),
          isTrue,
        );
        expect(
          FirebaseRoomRepository.shouldExpireInviteOnLeave('accepted'),
          isTrue,
        );
        expect(
          FirebaseRoomRepository.shouldExpireInviteOnLeave('declined'),
          isFalse,
        );
        expect(
          FirebaseRoomRepository.shouldExpireInviteOnLeave('expired'),
          isFalse,
        );
        expect(
          FirebaseRoomRepository.shouldExpireInviteOnLeave(null),
          isFalse,
        );
      },
    );
  });
}
