import 'dart:async';

import 'package:barber_sync/core/di/service_locator.dart';
import 'package:barber_sync/core/theme/app_theme.dart';
import 'package:barber_sync/features/friends/domain/entities/blocked_user.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_entry.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_request.dart';
import 'package:barber_sync/features/friends/domain/entities/user_report_reason.dart';
import 'package:barber_sync/features/friends/domain/repositories/friends_repository.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/profile/domain/repositories/profile_repository.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:barber_sync/features/room/domain/entities/game_room.dart';
import 'package:barber_sync/features/room/domain/entities/room_participant.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_cubit.dart';
import 'package:barber_sync/features/room/presentation/cubit/room_state.dart';
import 'package:barber_sync/features/room/presentation/screens/room_lobby_screen.dart';
import 'package:barber_sync/features/room_invites/data/repositories/firebase_room_invite_repository.dart';
import 'package:barber_sync/features/room_invites/domain/entities/room_invite.dart';
import 'package:barber_sync/features/room_invites/domain/exceptions/room_invite_exception.dart';
import 'package:barber_sync/features/room_invites/domain/repositories/room_invite_repository.dart';
import 'package:barber_sync/features/room_invites/presentation/cubit/room_invite_cubit.dart';
import 'package:barber_sync/features/room_invites/presentation/widgets/room_invite_listener_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../room/room_cubit_test.dart';

class FakeRoomInviteRepository implements RoomInviteRepository {
  FakeRoomInviteRepository({this.failSendWith});

  final Map<String, RoomInvite> _invitesById = <String, RoomInvite>{};
  int _timestampTick = 0;
  String? failSendWith;
  String? lastWatchedSentSenderUid;
  final StreamController<List<RoomInvite>> _incomingController =
      StreamController<List<RoomInvite>>.broadcast();
  final StreamController<Set<String>> _sentUidsController =
      StreamController<Set<String>>.broadcast();

  List<RoomInvite> get allInvites =>
      List<RoomInvite>.unmodifiable(_invitesById.values);

  void emitIncomingError(Object error) {
    if (!_incomingController.isClosed) {
      _incomingController.addError(error);
    }
  }

  Future<void> expireInvitesOnLeave({
    required String roomId,
    required String uid,
  }) async {
    final String inviteId = FirebaseRoomInviteRepository.buildInviteId(
      roomId: roomId,
      receiverUid: uid,
    );
    final RoomInvite? existing = _invitesById[inviteId];
    if (existing != null) {
      _invitesById[inviteId] =
          existing.copyWith(status: RoomInviteStatus.expired);
      _emitUpdates(uid, roomId, existing.senderUid);
    }
  }

  void _emitUpdates(String receiverUid, String roomId, String senderUid) {
    if (!_incomingController.isClosed) {
      final List<RoomInvite> forReceiver = _invitesById.values
          .where((RoomInvite inv) => inv.receiverUid == receiverUid)
          .toList(growable: false);
      _incomingController.add(
        FirebaseRoomInviteRepository.filterAndSortPendingInvites(forReceiver),
      );
    }
    if (!_sentUidsController.isClosed) {
      final List<RoomInvite> forRoom = _invitesById.values
          .where(
            (RoomInvite inv) =>
                inv.roomId == roomId && inv.senderUid == senderUid,
          )
          .toList(growable: false);
      _sentUidsController.add(
        FirebaseRoomInviteRepository.extractPendingReceiverUids(forRoom),
      );
    }
  }

  @override
  Future<void> sendRoomInvite({
    required GameRoom room,
    required PlayerProfile sender,
    required FriendEntry friend,
  }) async {
    if (failSendWith != null) {
      throw RoomInviteException(failSendWith!);
    }

    if (!room.isWaiting) {
      throw const RoomInviteException('لا يمكن إرسال دعوات بعد بدء الجولة');
    }

    if (room.participants.any((RoomParticipant p) => p.uid == friend.uid)) {
      throw const RoomInviteException('اللاعب موجود في الغرفة بالفعل');
    }

    final String inviteId = FirebaseRoomInviteRepository.buildInviteId(
      roomId: room.roomId,
      receiverUid: friend.uid,
    );
    final RoomInvite? existing = _invitesById[inviteId];
    if (existing != null && existing.status == RoomInviteStatus.pending) {
      throw const RoomInviteException(
        'تم إرسال دعوة معلقة لهذا اللاعب بالفعل',
      );
    }

    _timestampTick++;
    final RoomInvite created = RoomInvite(
      inviteId: inviteId,
      roomId: room.roomId,
      roomCode: room.roomCode,
      senderUid: sender.uid,
      senderName: sender.displayName,
      senderTag: sender.playerTag,
      receiverUid: friend.uid,
      status: RoomInviteStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30, 12, 0, _timestampTick),
    );
    _invitesById[inviteId] = created;
    _emitUpdates(friend.uid, room.roomId, sender.uid);
  }

  @override
  Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final RoomInvite? existing = _invitesById[inviteId];
    if (existing == null) {
      return;
    }
    _invitesById[inviteId] = existing.copyWith(
      status: accept ? RoomInviteStatus.accepted : RoomInviteStatus.declined,
    );
    _emitUpdates(existing.receiverUid, existing.roomId, existing.senderUid);
  }

  @override
  Stream<List<RoomInvite>> watchIncomingRoomInvites(String receiverUid) {
    return _incomingController.stream;
  }

  @override
  Stream<Set<String>> watchSentPendingInviteUids({
    required String roomId,
    required String senderUid,
  }) {
    lastWatchedSentSenderUid = senderUid;
    return _sentUidsController.stream;
  }

  Future<void> dispose() async {
    await _incomingController.close();
    await _sentUidsController.close();
  }
}

class _StubProfileRepository implements ProfileRepository {
  _StubProfileRepository(this._profile);

  final PlayerProfile _profile;

  @override
  Future<PlayerProfile> ensureAuthenticatedProfile() async => _profile;

  @override
  Future<PlayerProfile> updateDisplayName(String newName) async =>
      _profile.copyWith(displayName: newName);

  @override
  Future<void> deleteAccountAndData() async {}

  @override
  Stream<PlayerProfile> watchCurrentProfile() =>
      Stream<PlayerProfile>.value(_profile);
}

class _StubFriendsRepository implements FriendsRepository {
  _StubFriendsRepository(this._friends);

  final List<FriendEntry> _friends;
  String? watchedUid;

  @override
  Future<List<PlayerProfile>> searchPlayers(
    String query, {
    String? currentUid,
  }) async =>
      const <PlayerProfile>[];

  @override
  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {}

  @override
  Future<void> acceptFriendRequest(FriendRequest request) async {}

  @override
  Future<void> declineFriendRequest(String requestId) async {}

  @override
  Future<void> removeFriend({
    required String currentUid,
    required String friendUid,
  }) async {}

  @override
  Stream<List<FriendEntry>> watchFriends(String currentUid) {
    watchedUid = currentUid;
    return Stream<List<FriendEntry>>.value(_friends);
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) =>
      Stream<List<FriendRequest>>.value(const <FriendRequest>[]);

  @override
  Stream<Set<String>> watchBlockedUids(String currentUid) =>
      Stream<Set<String>>.value(const <String>{});

  @override
  Stream<List<BlockedUser>> watchBlockedUsers(String currentUid) =>
      Stream<List<BlockedUser>>.value(const <BlockedUser>[]);

  @override
  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  }) async {}

  @override
  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  }) async {}

  @override
  Future<void> reportUser({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  }) async {}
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

  setUp(() async {
    await sl.reset();
  });

  group('RoomInviteRepository & Service Locator Tests', () {
    test(
      'filterAndSortPendingInvites filters pending invites and sorts newest-first in pure Dart without composite index queries',
      () {
        final List<RoomInvite> raw = <RoomInvite>[
          RoomInvite(
            inviteId: 'inv_old_pending',
            roomId: 'room_1',
            roomCode: 'AAA111',
            senderUid: 'u1',
            senderName: 'أحمد',
            senderTag: 'MAF111',
            receiverUid: 'u_me',
            status: RoomInviteStatus.pending,
            createdAt: DateTime.utc(2026, 12, 1, 10, 0),
          ),
          RoomInvite(
            inviteId: 'inv_accepted',
            roomId: 'room_2',
            roomCode: 'BBB222',
            senderUid: 'u2',
            senderName: 'سعود',
            senderTag: 'MAF222',
            receiverUid: 'u_me',
            status: RoomInviteStatus.accepted,
            createdAt: DateTime.utc(2026, 12, 1, 12, 0),
          ),
          RoomInvite(
            inviteId: 'inv_declined',
            roomId: 'room_3',
            roomCode: 'CCC333',
            senderUid: 'u3',
            senderName: 'راشد',
            senderTag: 'MAF333',
            receiverUid: 'u_me',
            status: RoomInviteStatus.declined,
            createdAt: DateTime.utc(2026, 12, 1, 13, 0),
          ),
          RoomInvite(
            inviteId: 'inv_newest_pending',
            roomId: 'room_4',
            roomCode: 'DDD444',
            senderUid: 'u4',
            senderName: 'خالد',
            senderTag: 'MAF444',
            receiverUid: 'u_me',
            status: RoomInviteStatus.pending,
            createdAt: DateTime.utc(2026, 12, 1, 14, 0),
          ),
        ];

        final List<RoomInvite> filtered =
            FirebaseRoomInviteRepository.filterAndSortPendingInvites(raw);
        expect(filtered.length, 2);
        expect(filtered[0].inviteId, 'inv_newest_pending');
        expect(filtered[1].inviteId, 'inv_old_pending');

        final List<RoomInvite> filteredWithoutBlocked =
            FirebaseRoomInviteRepository.filterAndSortPendingInvites(
          raw,
          blockedUids: const <String>{'u4'},
        );
        expect(filteredWithoutBlocked.length, 1);
        expect(filteredWithoutBlocked.first.inviteId, 'inv_old_pending');

        final Set<String> pendingUids =
            FirebaseRoomInviteRepository.extractPendingReceiverUids(raw);
        expect(pendingUids, equals(<String>{'u_me'}));

        expect(
          FirebaseRoomInviteRepository.hasActivePendingInvite(
            existingInvites: raw,
            roomId: 'room_1',
            receiverUid: 'u_me',
          ),
          isTrue,
        );
        expect(
          FirebaseRoomInviteRepository.hasActivePendingInvite(
            existingInvites: raw,
            roomId: 'room_2',
            receiverUid: 'u_me',
          ),
          isFalse,
        );
        expect(
          FirebaseRoomInviteRepository.buildInviteId(
            roomId: 'room_1',
            receiverUid: 'u_me',
          ),
          'room_1_u_me',
        );
      },
    );

    test(
      'setupServiceLocator registers ProfileCubit, FriendsCubit, and RoomInviteCubit as LazySingleton instances',
      () {
        setupServiceLocator();
        expect(identical(sl<ProfileCubit>(), sl<ProfileCubit>()), isTrue);
        expect(identical(sl<FriendsCubit>(), sl<FriendsCubit>()), isTrue);
        expect(identical(sl<RoomInviteCubit>(), sl<RoomInviteCubit>()), isTrue);
      },
    );
  });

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

        hostInviteCubit.startWatchingRoomSentInvites(
          roomId: room!.roomId,
          senderUid: hostProfile.uid,
        );
        expect(inviteRepo.lastWatchedSentSenderUid, hostProfile.uid);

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
        expect(
          hostInviteCubit.state.actionMessage,
          'تم إرسال الدعوة إلى ${friendEntry.displayName}',
        );

        final bool duplicateSend = await hostInviteCubit.sendInvite(
          room: room,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(duplicateSend, isFalse);
        expect(
          hostInviteCubit.state.errorMessage,
          'تم إرسال دعوة معلقة لهذا اللاعب بالفعل',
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
          'اللاعب موجود في الغرفة بالفعل',
        );

        await hostInviteCubit.close();
        await hostRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );

    test(
      're-inviting a friend succeeds seamlessly after they join via invite and leave the room',
      () async {
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final FakeRoomRepository roomRepo = FakeRoomRepository(
          onParticipantLeft: (String roomId, String uid) =>
              inviteRepo.expireInvitesOnLeave(roomId: roomId, uid: uid),
        );
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final RoomCubit friendRoomCubit = RoomCubit(repository: roomRepo);
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);
        final RoomInviteCubit friendInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        expect(room, isNotNull);

        hostInviteCubit.startWatchingRoomSentInvites(
          roomId: room!.roomId,
          senderUid: hostProfile.uid,
        );
        expect(inviteRepo.lastWatchedSentSenderUid, hostProfile.uid);
        friendInviteCubit.startListening(friendProfile.uid);

        final bool initialSent = await hostInviteCubit.sendInvite(
          room: hostRoomCubit.state.room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(initialSent, isTrue);
        await Future<void>.delayed(Duration.zero);

        expect(friendInviteCubit.state.incomingInvites.length, 1);
        final RoomInvite firstInvite = friendInviteCubit.state.activeTopInvite!;

        final GameRoom? joinedRoom = await friendInviteCubit.acceptInvite(
          invite: firstInvite,
          currentProfile: friendProfile,
          roomCubit: friendRoomCubit,
        );
        expect(joinedRoom, isNotNull);
        await Future<void>.delayed(Duration.zero);

        expect(hostRoomCubit.state.room!.participants.length, 2);
        expect(
          hostInviteCubit.state.invitedFriendUids.contains(friendEntry.uid),
          isFalse,
        );

        final bool blockedWhileInRoom = await hostInviteCubit.sendInvite(
          room: hostRoomCubit.state.room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(blockedWhileInRoom, isFalse);
        expect(
          hostInviteCubit.state.errorMessage,
          'اللاعب موجود في الغرفة بالفعل',
        );

        await friendRoomCubit.leaveCurrentRoom(uid: friendProfile.uid);
        await Future<void>.delayed(Duration.zero);

        expect(hostRoomCubit.state.room!.participants.length, 1);
        expect(
          inviteRepo.allInvites.every(
            (RoomInvite inv) => inv.status == RoomInviteStatus.expired,
          ),
          isTrue,
        );
        expect(
          hostInviteCubit.state.invitedFriendUids.contains(friendEntry.uid),
          isFalse,
        );

        final bool reInviteSent = await hostInviteCubit.sendInvite(
          room: hostRoomCubit.state.room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(reInviteSent, isTrue);
        await Future<void>.delayed(Duration.zero);

        expect(
          hostInviteCubit.state.invitedFriendUids,
          contains(friendEntry.uid),
        );
        expect(friendInviteCubit.state.incomingInvites.length, 1);
        expect(
          friendInviteCubit.state.activeTopInvite!.inviteId,
          FirebaseRoomInviteRepository.buildInviteId(
            roomId: room.roomId,
            receiverUid: friendEntry.uid,
          ),
        );
        expect(
          friendInviteCubit.state.activeTopInvite!.status,
          RoomInviteStatus.pending,
        );
        expect(inviteRepo.allInvites.length, 1);

        final GameRoom? rejoinedRoom = await friendInviteCubit.acceptInvite(
          invite: friendInviteCubit.state.activeTopInvite!,
          currentProfile: friendProfile,
          roomCubit: friendRoomCubit,
        );
        expect(rejoinedRoom, isNotNull);
        expect(rejoinedRoom!.participants.length, 2);

        await hostInviteCubit.close();
        await friendInviteCubit.close();
        await hostRoomCubit.close();
        await friendRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );

    test(
      'leaving a room expires any lingering pending invite so invitedFriendUids drops the player immediately',
      () async {
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final FakeRoomRepository roomRepo = FakeRoomRepository(
          onParticipantLeft: (String roomId, String uid) =>
              inviteRepo.expireInvitesOnLeave(roomId: roomId, uid: uid),
        );
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final RoomCubit friendRoomCubit = RoomCubit(repository: roomRepo);
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        hostInviteCubit.startWatchingRoomSentInvites(
          roomId: room!.roomId,
          senderUid: hostProfile.uid,
        );
        expect(inviteRepo.lastWatchedSentSenderUid, hostProfile.uid);

        await hostInviteCubit.sendInvite(
          room: room,
          sender: hostProfile,
          friend: friendEntry,
        );
        await Future<void>.delayed(Duration.zero);
        expect(
          hostInviteCubit.state.invitedFriendUids,
          contains(friendEntry.uid),
        );

        await friendRoomCubit.joinByCode(
          roomCode: room.roomCode,
          player: friendProfile,
        );
        await Future<void>.delayed(Duration.zero);

        await friendRoomCubit.leaveCurrentRoom(uid: friendProfile.uid);
        await Future<void>.delayed(Duration.zero);

        expect(
          hostInviteCubit.state.invitedFriendUids.contains(friendEntry.uid),
          isFalse,
        );

        final bool freshInviteSent = await hostInviteCubit.sendInvite(
          room: hostRoomCubit.state.room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        expect(freshInviteSent, isTrue);

        await hostInviteCubit.close();
        await hostRoomCubit.close();
        await friendRoomCubit.close();
        await inviteRepo.dispose();
        await roomRepo.dispose();
      },
    );

    test(
      'startListening surfaces incoming stream errors in state.errorMessage instead of swallowing them',
      () async {
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final RoomInviteCubit inviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        inviteCubit.startListening(friendProfile.uid);
        inviteRepo.emitIncomingError(
          const RoomInviteException('تعذر الاتصال بخادم الدعوات حالياً'),
        );
        await Future<void>.delayed(Duration.zero);

        expect(
          inviteCubit.state.errorMessage,
          'تعذر الاتصال بخادم الدعوات حالياً',
        );

        await inviteCubit.close();
        await inviteRepo.dispose();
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
        friendInviteCubit.startListening(friendProfile.uid);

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
      'declineInvite marks invite declined and removes it from incomingInvites immediately without joining room',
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
        friendInviteCubit.startListening(friendProfile.uid);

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

  group('RoomLobbyScreen & RoomInviteListenerOverlay Widget Tests', () {
    testWidgets(
      'sending invite from RoomLobbyScreen starts FriendsCubit watch, respects button priority after leave, and surfaces errors',
      (WidgetTester tester) async {
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final FakeRoomRepository roomRepo = FakeRoomRepository(
          onParticipantLeft: (String roomId, String uid) =>
              inviteRepo.expireInvitesOnLeave(roomId: roomId, uid: uid),
        );
        final _StubFriendsRepository friendsRepo = _StubFriendsRepository(
          <FriendEntry>[friendEntry],
        );

        final ProfileCubit profileCubit = ProfileCubit(
          repository: _StubProfileRepository(hostProfile),
        );
        final FriendsCubit friendsCubit = FriendsCubit(repository: friendsRepo);
        final RoomCubit roomCubit = RoomCubit(repository: roomRepo);
        final RoomInviteCubit inviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        addTearDown(() async {
          await profileCubit.close();
          await friendsCubit.close();
          await roomCubit.close();
          await inviteCubit.close();
          await inviteRepo.dispose();
          await roomRepo.dispose();
        });

        await profileCubit.initializeProfile();
        final GameRoom? created = await roomCubit.createRoom(host: hostProfile);
        expect(created, isNotNull);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<ProfileCubit>.value(value: profileCubit),
              BlocProvider<FriendsCubit>.value(value: friendsCubit),
              BlocProvider<RoomCubit>.value(value: roomCubit),
              BlocProvider<RoomInviteCubit>.value(value: inviteCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const RoomLobbyScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('دعوة أصدقاء'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('دعوة أصدقاء'));
        await tester.pumpAndSettle();

        expect(friendsRepo.watchedUid, hostProfile.uid);
        expect(find.text(friendEntry.displayName), findsOneWidget);

        inviteRepo.failSendWith = 'لا يتوفر اتصال بالخادم حالياً';
        await tester.tap(find.text('دعوة'));
        await tester.pumpAndSettle();

        expect(find.text('لا يتوفر اتصال بالخادم حالياً'), findsWidgets);
        expect(find.text('تمت الدعوة'), findsNothing);

        inviteRepo.failSendWith = null;
        await tester.tap(find.text('دعوة'));
        await tester.pumpAndSettle();

        expect(find.text('تمت الدعوة'), findsOneWidget);
        expect(
          find.text('تم إرسال الدعوة إلى ${friendEntry.displayName}'),
          findsWidgets,
        );

        await roomRepo.joinRoomById(
          roomId: created!.roomId,
          player: friendProfile,
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('في الغرفة'), findsOneWidget);

        await roomRepo.leaveRoom(
          roomId: created.roomId,
          uid: friendProfile.uid,
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('دعوة'), findsOneWidget);
      },
    );

    testWidgets(
      'RoomInviteListenerOverlay shows incoming invite banner, joins via joinRoomById, and navigates to RoomLobbyScreen',
      (WidgetTester tester) async {
        final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
        final FakeRoomRepository roomRepo = FakeRoomRepository();
        final FakeRoomInviteRepository inviteRepo = FakeRoomInviteRepository();
        final _StubFriendsRepository friendsRepo = _StubFriendsRepository(
          const <FriendEntry>[],
        );

        final ProfileCubit friendProfileCubit = ProfileCubit(
          repository: _StubProfileRepository(friendProfile),
        );
        final FriendsCubit friendFriendsCubit =
            FriendsCubit(repository: friendsRepo);
        final RoomCubit hostRoomCubit = RoomCubit(repository: roomRepo);
        final RoomCubit friendRoomCubit = RoomCubit(repository: roomRepo);
        final RoomInviteCubit hostInviteCubit =
            RoomInviteCubit(repository: inviteRepo);
        final RoomInviteCubit friendInviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        addTearDown(() async {
          await friendProfileCubit.close();
          await friendFriendsCubit.close();
          await hostRoomCubit.close();
          await friendRoomCubit.close();
          await hostInviteCubit.close();
          await friendInviteCubit.close();
          await inviteRepo.dispose();
          await roomRepo.dispose();
        });

        await friendProfileCubit.initializeProfile();
        final GameRoom? room = await hostRoomCubit.createRoom(host: hostProfile);
        expect(room, isNotNull);

        friendInviteCubit.startListening(friendProfile.uid);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<ProfileCubit>.value(value: friendProfileCubit),
              BlocProvider<FriendsCubit>.value(value: friendFriendsCubit),
              BlocProvider<RoomCubit>.value(value: friendRoomCubit),
              BlocProvider<RoomInviteCubit>.value(value: friendInviteCubit),
            ],
            child: MaterialApp(
              navigatorKey: navKey,
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: RoomInviteListenerOverlay(
                    navigatorKey: navKey,
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
              home: const Scaffold(
                body: Center(child: Text('الشاشة الرئيسية')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await hostInviteCubit.sendInvite(
          room: room!,
          sender: hostProfile,
          friend: friendEntry,
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            '${hostProfile.displayName} يدعوك للانضمام لغرفة #${room.roomCode}',
          ),
          findsOneWidget,
        );
        expect(find.text('انضمام الآن'), findsOneWidget);
        expect(find.text('رفض'), findsOneWidget);

        await tester.tap(find.text('انضمام الآن'));
        await tester.pumpAndSettle();

        expect(friendRoomCubit.state.status, RoomStatus.inLobby);
        expect(friendRoomCubit.state.room?.roomId, room.roomId);
        expect(find.byType(RoomLobbyScreen), findsOneWidget);
        expect(find.text('صالة الغرفة الأونلاين'), findsOneWidget);
      },
    );
  });
}
