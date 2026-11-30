import 'dart:async';
import 'dart:math';

import 'package:barber_sync/features/game/domain/entities/game_role.dart';
import 'package:barber_sync/features/game/domain/entities/playable_card.dart';
import 'package:barber_sync/features/game/domain/services/role_shuffler.dart';
import 'package:barber_sync/features/room/domain/entities/game_room.dart';
import 'package:barber_sync/features/room/domain/entities/room_participant.dart';
import 'package:barber_sync/features/room_game/domain/entities/online_game_session.dart';
import 'package:barber_sync/features/room_game/domain/entities/online_player_slot.dart';
import 'package:barber_sync/features/room_game/domain/exceptions/online_game_exception.dart';
import 'package:barber_sync/features/room_game/domain/repositories/online_game_repository.dart';
import 'package:barber_sync/features/room_game/presentation/cubit/online_game_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeOnlineGameRepository implements OnlineGameRepository {
  final Map<String, OnlineGameSession?> _sessions =
      <String, OnlineGameSession?>{};
  final Map<String, Map<String, GameRole>> _privateRolesByRoom =
      <String, Map<String, GameRole>>{};

  final Map<String, StreamController<OnlineGameSession?>> _sessionControllers =
      <String, StreamController<OnlineGameSession?>>{};
  final Map<String, StreamController<GameRole?>> _roleControllers =
      <String, StreamController<GameRole?>>{};

  StreamController<OnlineGameSession?> _sessionControllerFor(String roomId) {
    return _sessionControllers.putIfAbsent(
      roomId,
      () => StreamController<OnlineGameSession?>.broadcast(),
    );
  }

  StreamController<GameRole?> _roleControllerFor(String roomId, String uid) {
    return _roleControllers.putIfAbsent(
      '${roomId}_$uid',
      () => StreamController<GameRole?>.broadcast(),
    );
  }

  void _emitSession(String roomId) {
    final StreamController<OnlineGameSession?> controller =
        _sessionControllerFor(roomId);
    if (!controller.isClosed) {
      controller.add(_sessions[roomId]);
    }
  }

  void _emitPrivateRoles(String roomId) {
    final Map<String, GameRole>? roles = _privateRolesByRoom[roomId];
    if (roles == null) {
      return;
    }
    for (final MapEntry<String, GameRole> entry in roles.entries) {
      final StreamController<GameRole?> controller =
          _roleControllerFor(roomId, entry.key);
      if (!controller.isClosed) {
        controller.add(entry.value);
      }
    }
  }

  Map<String, GameRole> privateRolesForRoom(String roomId) =>
      Map<String, GameRole>.unmodifiable(
        _privateRolesByRoom[roomId] ?? const <String, GameRole>{},
      );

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

    final List<RoomParticipant> sorted =
        List<RoomParticipant>.from(room.participants)
          ..sort(
            (RoomParticipant a, RoomParticipant b) =>
                a.seatNumber.compareTo(b.seatNumber),
          );

    final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
      playerCount: sorted.length,
      enabledOptionalRoleIds:
          optionalRoles.map((GameRole r) => r.id).toSet(),
    );

    final Map<String, GameRole> secretRoles = <String, GameRole>{};
    final List<OnlinePlayerSlot> publicSlots = <OnlinePlayerSlot>[];
    int mafiaCount = 0;
    int goodCount = 0;

    for (int i = 0; i < sorted.length; i++) {
      final RoomParticipant p = sorted[i];
      final GameRole role = deck[i].role;
      secretRoles[p.uid] = role;
      if (role.team == RoleTeam.mafia) {
        mafiaCount++;
      } else {
        goodCount++;
      }
      publicSlots.add(
        OnlinePlayerSlot(
          uid: p.uid,
          displayName: p.displayName,
          playerTag: p.playerTag,
          seatNumber: p.seatNumber,
          isHost: p.isHost,
          isEliminated: false,
          revealedRole: null,
        ),
      );
    }

    _privateRolesByRoom[room.roomId] = secretRoles;
    _sessions[room.roomId] = OnlineGameSession(
      roomId: room.roomId,
      roomCode: room.roomCode,
      hostUid: room.hostUid,
      roundNumber: 1,
      phase: OnlineGamePhase.cardReveal,
      selectedOptionalRoles: List<GameRole>.unmodifiable(optionalRoles),
      slots: List<OnlinePlayerSlot>.unmodifiable(publicSlots),
      aliveMafiaCount: mafiaCount,
      aliveGoodCount: goodCount,
      winnerFaction: null,
    );

    _emitSession(room.roomId);
    _emitPrivateRoles(room.roomId);
  }

  @override
  Stream<OnlineGameSession?> watchSession(String roomId) {
    return _sessionControllerFor(roomId).stream;
  }

  @override
  Stream<GameRole?> watchMySecretRole({
    required String roomId,
    required String uid,
  }) {
    return _roleControllerFor(roomId, uid).stream;
  }

  @override
  Future<void> advancePhase({
    required String roomId,
    required String nextPhase,
  }) async {
    final OnlineGameSession? current = _sessions[roomId];
    if (current == null) {
      return;
    }
    _sessions[roomId] = current.copyWith(
      phase: OnlineGamePhase.fromString(nextPhase),
    );
    _emitSession(roomId);
  }

  @override
  Future<void> eliminateAndRevealPlayer({
    required String roomId,
    required String targetUid,
  }) async {
    final OnlineGameSession? current = _sessions[roomId];
    final GameRole? secretRole = _privateRolesByRoom[roomId]?[targetUid];
    if (current == null || secretRole == null) {
      throw const OnlineGameException('تعذر العثور على اللاعب');
    }

    final int index =
        current.slots.indexWhere((OnlinePlayerSlot s) => s.uid == targetUid);
    if (index == -1 || current.slots[index].isEliminated) {
      return;
    }

    final List<OnlinePlayerSlot> updatedSlots =
        List<OnlinePlayerSlot>.from(current.slots);
    updatedSlots[index] = updatedSlots[index].copyWith(
      isEliminated: true,
      revealedRole: secretRole,
    );

    final int nextMafia = secretRole.team == RoleTeam.mafia
        ? max(0, current.aliveMafiaCount - 1)
        : current.aliveMafiaCount;
    final int nextGood = secretRole.team == RoleTeam.citizens
        ? max(0, current.aliveGoodCount - 1)
        : current.aliveGoodCount;

    String? winner = current.winnerFaction;
    OnlineGamePhase nextPhase = current.phase;

    if (nextMafia == 0) {
      winner = 'citizens';
      nextPhase = OnlineGamePhase.finished;
    } else if (nextMafia >= nextGood) {
      winner = 'mafia';
      nextPhase = OnlineGamePhase.finished;
    }

    _sessions[roomId] = current.copyWith(
      slots: List<OnlinePlayerSlot>.unmodifiable(updatedSlots),
      aliveMafiaCount: nextMafia,
      aliveGoodCount: nextGood,
      phase: nextPhase,
      winnerFaction: winner,
    );
    _emitSession(roomId);
  }

  @override
  Future<void> resetRoomForNewRound(String roomId) async {
    _sessions[roomId] = null;
    _privateRolesByRoom.remove(roomId);
    _emitSession(roomId);
  }

  Future<void> dispose() async {
    for (final StreamController<OnlineGameSession?> c
        in _sessionControllers.values) {
      await c.close();
    }
    for (final StreamController<GameRole?> c in _roleControllers.values) {
      await c.close();
    }
  }
}

GameRoom _buildTestRoom(int count) {
  final DateTime now = DateTime.utc(2026, 11, 30);
  final List<RoomParticipant> participants = List<RoomParticipant>.generate(
    count,
    (int i) => RoomParticipant(
      uid: 'uid_${i + 1}',
      displayName: 'لاعب ${i + 1}',
      playerTag: 'MAF10${i + 1}',
      seatNumber: i + 1,
      isHost: i == 0,
      isReady: true,
      joinedAt: now,
    ),
  );
  return GameRoom(
    roomId: 'room_online_1',
    roomCode: 'MAF900',
    hostUid: 'uid_1',
    status: GameRoomStatus.waiting,
    maxPlayers: 18,
    participants: participants,
    createdAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OnlineGameCubit Multi-Device Synchronized Gameplay Tests', () {
    test(
      'startOnlineRound assigns private roles, keeps public revealedRole null, and isolates each device secret role',
      () async {
        final FakeOnlineGameRepository repository = FakeOnlineGameRepository();
        final OnlineGameCubit hostCubit =
            OnlineGameCubit(repository: repository);
        final OnlineGameCubit player2Cubit =
            OnlineGameCubit(repository: repository);

        final GameRoom room = _buildTestRoom(6);

        hostCubit.startWatchingGame(
          roomId: room.roomId,
          currentUid: 'uid_1',
        );
        player2Cubit.startWatchingGame(
          roomId: room.roomId,
          currentUid: 'uid_2',
        );

        final bool started = await hostCubit.startOnlineRound(room: room);
        await Future<void>.delayed(Duration.zero);

        expect(started, isTrue);
        expect(hostCubit.state.session, isNotNull);
        expect(hostCubit.state.session!.phase, OnlineGamePhase.cardReveal);
        expect(hostCubit.state.session!.aliveMafiaCount, 2);
        expect(hostCubit.state.session!.aliveGoodCount, 4);
        expect(
          hostCubit.state.session!.slots.every(
            (OnlinePlayerSlot s) =>
                !s.isEliminated && s.revealedRole == null,
          ),
          isTrue,
        );

        final Map<String, GameRole> secretMap =
            repository.privateRolesForRoom(room.roomId);
        expect(hostCubit.state.mySecretRole, secretMap['uid_1']);
        expect(player2Cubit.state.mySecretRole, secretMap['uid_2']);

        await hostCubit.close();
        await player2Cubit.close();
        await repository.dispose();
      },
    );

    test(
      'eliminateAndRevealPlayer reveals role publicly, updates live counters, and detects citizens victory when aliveMafiaCount == 0',
      () async {
        final FakeOnlineGameRepository repository = FakeOnlineGameRepository();
        final OnlineGameCubit hostCubit =
            OnlineGameCubit(repository: repository);
        final GameRoom room = _buildTestRoom(6);

        hostCubit.startWatchingGame(
          roomId: room.roomId,
          currentUid: 'uid_1',
        );
        await hostCubit.startOnlineRound(room: room);
        await Future<void>.delayed(Duration.zero);

        await hostCubit.advancePhase(
          roomId: room.roomId,
          nextPhase: OnlineGamePhase.verificationVault,
        );
        await Future<void>.delayed(Duration.zero);
        expect(
          hostCubit.state.session!.phase,
          OnlineGamePhase.verificationVault,
        );

        final Map<String, GameRole> secretMap =
            repository.privateRolesForRoom(room.roomId);
        final List<String> mafiaUids = secretMap.entries
            .where((MapEntry<String, GameRole> e) =>
                e.value.team == RoleTeam.mafia)
            .map((MapEntry<String, GameRole> e) => e.key)
            .toList();
        expect(mafiaUids.length, 2);

        await hostCubit.eliminateAndRevealPlayer(
          roomId: room.roomId,
          targetUid: mafiaUids[0],
        );
        await Future<void>.delayed(Duration.zero);

        expect(hostCubit.state.session!.aliveMafiaCount, 1);
        expect(hostCubit.state.session!.isFinished, isFalse);
        final OnlinePlayerSlot firstEliminated =
            hostCubit.state.session!.findSlotForUid(mafiaUids[0])!;
        expect(firstEliminated.isEliminated, isTrue);
        expect(firstEliminated.revealedRole, secretMap[mafiaUids[0]]);

        await hostCubit.eliminateAndRevealPlayer(
          roomId: room.roomId,
          targetUid: mafiaUids[1],
        );
        await Future<void>.delayed(Duration.zero);

        expect(hostCubit.state.session!.aliveMafiaCount, 0);
        expect(hostCubit.state.session!.phase, OnlineGamePhase.finished);
        expect(hostCubit.state.session!.winnerFaction, 'citizens');
        expect(hostCubit.state.session!.isCitizensVictory, isTrue);

        await hostCubit.close();
        await repository.dispose();
      },
    );

    test(
      'detects mafia victory when aliveMafiaCount >= aliveGoodCount and resets room for new round cleanly',
      () async {
        final FakeOnlineGameRepository repository = FakeOnlineGameRepository();
        final OnlineGameCubit hostCubit =
            OnlineGameCubit(repository: repository);
        final GameRoom room = _buildTestRoom(6);

        hostCubit.startWatchingGame(
          roomId: room.roomId,
          currentUid: 'uid_1',
        );
        await hostCubit.startOnlineRound(room: room);
        await Future<void>.delayed(Duration.zero);

        final Map<String, GameRole> secretMap =
            repository.privateRolesForRoom(room.roomId);
        final List<String> citizenUids = secretMap.entries
            .where((MapEntry<String, GameRole> e) =>
                e.value.team == RoleTeam.citizens)
            .map((MapEntry<String, GameRole> e) => e.key)
            .toList();
        expect(citizenUids.length, 4);

        await hostCubit.eliminateAndRevealPlayer(
          roomId: room.roomId,
          targetUid: citizenUids[0],
        );
        await Future<void>.delayed(Duration.zero);
        expect(hostCubit.state.session!.aliveGoodCount, 3);
        expect(hostCubit.state.session!.isFinished, isFalse);

        await hostCubit.eliminateAndRevealPlayer(
          roomId: room.roomId,
          targetUid: citizenUids[1],
        );
        await Future<void>.delayed(Duration.zero);
        expect(hostCubit.state.session!.aliveGoodCount, 2);
        expect(hostCubit.state.session!.aliveMafiaCount, 2);
        expect(hostCubit.state.session!.phase, OnlineGamePhase.finished);
        expect(hostCubit.state.session!.winnerFaction, 'mafia');
        expect(hostCubit.state.session!.isMafiaVictory, isTrue);

        final bool reset = await hostCubit.resetRoomForNewRound(room.roomId);
        expect(reset, isTrue);
        expect(hostCubit.state.session, isNull);
        expect(hostCubit.state.mySecretRole, isNull);

        await hostCubit.close();
        await repository.dispose();
      },
    );
  });
}
