import 'dart:async';

import 'package:barber_sync/features/friends/domain/entities/friend_entry.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/room/domain/entities/game_room.dart';
import 'package:barber_sync/features/room/domain/entities/room_participant.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_cubit.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_state.dart';
import 'package:barber_sync/features/room_invites/domain/entities/room_invite.dart';
import 'package:barber_sync/features/room_invites/domain/exceptions/room_invite_exception.dart';
import 'package:barber_sync/features/room_invites/domain/repositories/room_invite_repository.dart';
import 'package:barber_sync/features/room_invites/presentation/cubit/room_invite_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../room/room_cubit_test.dart';

class FakeRoomInviteRepository implements RoomInviteRepository {
  final List<RoomInvite> _invites = <RoomInvite>[];
  final StreamController<List<RoomInvite>> _incomingController =
      StreamController<List<RoomInvite>>.broadcast();
  final StreamController<Set<String>> _sentUidsController =
      StreamController<Set<String>>.broadcast();

  void _emitUpdates(String receiverUid, String roomId) {
    if (!_incomingController.isClosed) {
      final List<RoomInvite> pendingForReceiver = _invites
          .where(
            (RoomInvite inv) =>
                inv.receiverUid == receiverUid &&
                inv.status == RoomInviteStatus.pending,
          )
          .toList(growable: false);
      _incomingController.add(pendingForReceiver);
    }
    if (!_sentUidsController.isClosed) {
      final Set<String> pendingForRoom = _invites
          .where(
            (RoomInvite inv) =>
                inv.roomId == roomId &&
                inv.status == RoomInviteStatus.pending,
          )
          .map((RoomInvite inv) => inv.receiverUid)
          .toSet();
      _sentUidsController.add(pendingForRoom);
    }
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

    if (room.participants.any((RoomParticipant p) => p.uid == friend.uid)) {
      throw const RoomInviteException('هذا الصديق موجود في الغرفة بالفعل');
    }

    final bool duplicate = _invites.any(
      (RoomInvite inv) =>
          inv.roomId == room.roomId &&
          inv.receiverUid == friend.uid &&
          inv.status == RoomInviteStatus.pending,
    );
    if (duplicate) {
      throw const RoomInviteException('تم إرسال دعوة لهذا الصديق مسبقاً');
    }

    final RoomInvite created = RoomInvite(
      inviteId: '${room.roomId}_${friend.uid}',
      roomId: room.roomId,
      roomCode: room.roomCode,
      senderUid: sender.uid,
      senderName: sender.displayName,
      senderTag: sender.playerTag,
      receiverUid: friend.uid,
      status: RoomInviteStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30),
    );
    _invites.add(created);
    _emitUpdates(friend.uid, room.roomId);
  }

  @override
  Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final int index =
        _invites.indexWhere((RoomInvite inv) => inv.inviteId == inviteId);
    if (index == -1) {
      return;
    }
    final RoomInvite existing = _invites[index];
    _invites[index] = existing.copyWith(
      status: accept ? RoomInviteStatus.accepted : RoomInviteStatus.declined,
    );
    _emitUpdates(existing.receiverUid, existing.roomId);
  }

  @override
  Stream<List<RoomInvite>> watchIncomingRoomInvites(String receiverUid) {
    return _incomingController.stream;
  }

  @override
  Stream<Set<String>> watchSentPendingInviteUids(String roomId) {
    return _sentUidsController.stream;
  }

  Future<void> dispose() async {
    await _incomingController.close();
    await _sentUidsController.close();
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

  final PlayerProfile friendProfile = PlayerProfile(
    uid: 'uid_friend',
    displayName: 'أبو صقر',
    playerTag: 'MAF200',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  final FriendEntry friendEntry = FriendEntry(
    uid: friendProfile.uid,
    displayName: friendProfile.displayName,
    playerTag: friendProfile.playerTag,
    isOnline: true,
    addedAt: DateTime.utc(2026, 11, 30),
  );

  group('RoomInviteCubit Real-Time Room Invitations Tests', () {
    test(
      'sendInvite dispatches invite, updates invitedFriendUids, and prevents duplicate pending invites or already-in-room friends',
      () async {
        final FakeRoomRepository roomRepo = FakeRoomRepository();
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        expect(room, isNotNull);

        hostInviteCubit.startWatchingRoomSentInvites(room!.roomId);

        final bool firstSend = await hostInviteCubit.sendInvite(
          room: room,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(firstSend, isTrue);
        expect(
          hostInviteCubit.state.invitedFriendUids,
          contains(friendEntry.uid),
        );

        final bool duplicateSend = await hostInviteCubit.sendInvite(
          room: room,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(duplicateSend, isFalse);
        expect(
          hostInviteCubit.state.errorMessage,
          'تم إرسال دعوة لهذا الصديق مسبقاً',
        );

        final FriendEntry hostAsFriend = FriendEntry(
          uid: hostProfile.uid,
          displayName: hostProfile.displayName,
          playerTag: hostProfile.playerTag,
          isOnline: true,
          addedAt: DateTime.utc(2026, 11, 30),
        );
        final bool alreadyInRoomSend = await hostInviteCubit.sendInvite(
          room: room,
          sender: hostProfile,
          friend: hostAsFriend,
        );
        expect(alreadyInRoomSend, isFalse);
        expect(
          hostInviteCubit.state.errorMessage,
          'هذا الصديق موجود في الغرفة بالفعل',
        );

        await hostInviteCubit.close();
        await hostRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );

    test(
      'acceptInvite marks invite accepted, joins the room via RoomCubit, and removes invite from incomingInvites',
      () async {
        final FakeRoomRepository roomRepo = FakeRoomRepository();
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final RoomCubit friendRoomCubit = RoomCubit(repository: roomRepo);
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);
        final RoomInviteCubit friendInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        friendInviteCubit.startWatchingIncomingInvites(friendProfile.uid);

        await hostInviteCubit.sendInvite(
          room: room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        await Future<void>.delayed(Duration.zero);

        expect(friendInviteCubit.state.incomingInvites.length, 1);
        final RoomInvite incoming = friendInviteCubit.state.activeTopInvite!;
        expect(incoming.roomCode, room.roomCode);
        expect(incoming.senderName, hostProfile.displayName);

        final GameRoom? joinedRoom = await friendInviteCubit.acceptInvite(
          invite: incoming,
          currentProfile: friendProfile,
          roomCubit: friendRoomCubit,
        );

        expect(joinedRoom, isNotNull);
        expect(friendRoomCubit.state.status, RoomStatus.inLobby);
        expect(friendRoomCubit.state.room!.participants.length, 2);
        expect(friendRoomCubit.state.room!.participants[1].seatNumber, 2);
        expect(friendInviteCubit.state.incomingInvites, isEmpty);

        await hostInviteCubit.close();
        await friendInviteCubit.close();
        await hostRoomCubit.close();
        await friendRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );

    test(
      'declineInvite marks invite declined and removes it from incomingInvites without joining room',
      () async {
        final FakeRoomRepository roomRepo = FakeRoomRepository();
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final RoomCubit friendRoomCubit = RoomCubit(repository: roomRepo);
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);
        final RoomInviteCubit friendInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        friendInviteCubit.startWatchingIncomingInvites(friendProfile.uid);

        await hostInviteCubit.sendInvite(
          room: room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        await Future<void>.delayed(Duration.zero);

        expect(friendInviteCubit.state.incomingInvites.length, 1);
        final RoomInvite incoming = friendInviteCubit.state.activeTopInvite!;

        final bool declined =
            await friendInviteCubit.declineInvite(incoming.inviteId);
        expect(declined, isTrue);
        expect(friendInviteCubit.state.incomingInvites, isEmpty);
        expect(friendRoomCubit.state.status, RoomStatus.initial);
        expect(friendRoomCubit.state.room, isNull);

        await hostInviteCubit.close();
        await friendInviteCubit.close();
        await hostRoomCubit.close();
        await friendRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );
  });
}
