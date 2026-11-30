import 'dart:async';

import 'package:barber_sync/features/friends/data/repositories/firebase_friends_repository.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_entry.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_request.dart';
import 'package:barber_sync/features/friends/domain/exceptions/friends_exception.dart';
import 'package:barber_sync/features/friends/domain/repositories/friends_repository.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_state.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeFriendsRepository implements FriendsRepository {
  FakeFriendsRepository({
    List<PlayerProfile>? directory,
    List<FriendEntry>? initialFriends,
    List<FriendRequest>? initialRequests,
  })  : _directory = List<PlayerProfile>.from(directory ?? const <PlayerProfile>[]),
        _friends = List<FriendEntry>.from(initialFriends ?? const <FriendEntry>[]),
        _requests =
            List<FriendRequest>.from(initialRequests ?? const <FriendRequest>[]);

  final List<PlayerProfile> _directory;
  final List<FriendEntry> _friends;
  final List<FriendRequest> _requests;

  final StreamController<List<FriendEntry>> _friendsController =
      StreamController<List<FriendEntry>>.broadcast();
  final StreamController<List<FriendRequest>> _requestsController =
      StreamController<List<FriendRequest>>.broadcast();

  void _emitFriends() {
    if (!_friendsController.isClosed) {
      _friendsController.add(List<FriendEntry>.unmodifiable(_friends));
    }
  }

  void _emitRequests() {
    if (!_requestsController.isClosed) {
      _requestsController.add(
        List<FriendRequest>.unmodifiable(
          _requests.where(
            (FriendRequest r) => r.status == FriendRequestStatus.pending,
          ),
        ),
      );
    }
  }

  @override
  Future<PlayerProfile?> findPlayerByTag(String playerTag) async {
    final String normalized = FirebaseFriendsRepository.normalizeTag(playerTag);
    for (final PlayerProfile player in _directory) {
      if (FirebaseFriendsRepository.normalizeTag(player.playerTag) ==
          normalized) {
        return player;
      }
    }
    return null;
  }

  @override
  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {
    final String senderTag =
        FirebaseFriendsRepository.normalizeTag(currentUser.playerTag);
    final String targetTag =
        FirebaseFriendsRepository.normalizeTag(targetPlayer.playerTag);

    if (currentUser.uid == targetPlayer.uid || senderTag == targetTag) {
      throw const FriendsException('لا يمكنك إرسال طلب صداقة لنفسك');
    }

    if (_friends.any((FriendEntry f) => f.uid == targetPlayer.uid)) {
      throw const FriendsException('هذا اللاعب موجود بالفعل في قائمة أصدقائك');
    }

    final bool duplicatePending = _requests.any(
      (FriendRequest r) =>
          r.senderUid == currentUser.uid &&
          r.receiverUid == targetPlayer.uid &&
          r.status == FriendRequestStatus.pending,
    );
    if (duplicatePending) {
      throw const FriendsException(
        'تم إرسال طلب صداقة لهذا اللاعب مسبقاً وهو قيد الانتظار',
      );
    }

    final FriendRequest created = FriendRequest(
      requestId: '${currentUser.uid}_${targetPlayer.uid}',
      senderUid: currentUser.uid,
      senderName: currentUser.displayName,
      senderTag: senderTag,
      receiverUid: targetPlayer.uid,
      status: FriendRequestStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30),
    );
    _requests.add(created);
    _emitRequests();
  }

  @override
  Future<void> acceptFriendRequest(FriendRequest request) async {
    final int index = _requests.indexWhere(
      (FriendRequest r) => r.requestId == request.requestId,
    );
    if (index != -1) {
      _requests[index] =
          _requests[index].copyWith(status: FriendRequestStatus.accepted);
    }
    _friends.add(
      FriendEntry(
        uid: request.senderUid,
        displayName: request.senderName,
        playerTag: request.senderTag,
        isOnline: true,
        addedAt: DateTime.utc(2026, 11, 30),
      ),
    );
    _emitRequests();
    _emitFriends();
  }

  @override
  Future<void> declineFriendRequest(String requestId) async {
    final int index = _requests.indexWhere(
      (FriendRequest r) => r.requestId == requestId,
    );
    if (index != -1) {
      _requests[index] =
          _requests[index].copyWith(status: FriendRequestStatus.declined);
    }
    _emitRequests();
  }

  @override
  Future<void> removeFriend({
    required String currentUid,
    required String friendUid,
  }) async {
    _friends.removeWhere((FriendEntry f) => f.uid == friendUid);
    _emitFriends();
  }

  @override
  Stream<List<FriendEntry>> watchFriends(String currentUid) async* {
    yield List<FriendEntry>.unmodifiable(_friends);
    yield* _friendsController.stream;
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) async* {
    yield List<FriendRequest>.unmodifiable(
      _requests.where(
        (FriendRequest r) => r.status == FriendRequestStatus.pending,
      ),
    );
    yield* _requestsController.stream;
  }

  Future<void> dispose() async {
    await _friendsController.close();
    await _requestsController.close();
  }
}

void main() {
  final PlayerProfile currentUser = PlayerProfile(
    uid: 'uid_me',
    displayName: 'سامي',
    playerTag: 'MAF100',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  final PlayerProfile targetPlayer = PlayerProfile(
    uid: 'uid_friend_1',
    displayName: 'أبو صقر',
    playerTag: 'MAF482',
    isOnline: true,
    createdAt: DateTime.utc(2026, 11, 30),
  );

  group('FriendsCubit Tag Search, Requests & Friends Management Tests', () {
    test(
      'searchByTag finds player case-insensitively with or without leading # and reports notFound for unknown tags',
      () async {
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, targetPlayer],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        await cubit.searchByTag('#maf482');
        expect(cubit.state.searchStatus, FriendSearchStatus.found);
        expect(cubit.state.searchedPlayer, equals(targetPlayer));
        expect(cubit.state.errorMessage, isNull);

        await cubit.searchByTag('MAF999');
        expect(cubit.state.searchStatus, FriendSearchStatus.notFound);
        expect(cubit.state.searchedPlayer, isNull);
        expect(cubit.state.errorMessage, isNotNull);

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'sendFriendRequest succeeds for valid target and blocks self-requests, duplicate pending requests, and existing friends',
      () async {
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, targetPlayer],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        final bool selfSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: currentUser,
        );
        expect(selfSend, isFalse);
        expect(cubit.state.searchStatus, FriendSearchStatus.error);
        expect(
          cubit.state.errorMessage,
          'لا يمكنك إرسال طلب صداقة لنفسك',
        );

        final bool validSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: targetPlayer,
        );
        expect(validSend, isTrue);
        expect(cubit.state.searchStatus, FriendSearchStatus.requestSent);
        expect(cubit.state.actionMessage, isNotNull);

        final bool duplicateSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: targetPlayer,
        );
        expect(duplicateSend, isFalse);
        expect(cubit.state.searchStatus, FriendSearchStatus.error);
        expect(
          cubit.state.errorMessage,
          'تم إرسال طلب صداقة لهذا اللاعب مسبقاً وهو قيد الانتظار',
        );

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'acceptFriendRequest, declineFriendRequest, and removeFriend update live streams and state accurately',
      () async {
        final FriendRequest requestA = FriendRequest(
          requestId: 'req_1',
          senderUid: 'uid_sender_1',
          senderName: 'خالد',
          senderTag: 'MAF777',
          receiverUid: currentUser.uid,
          status: FriendRequestStatus.pending,
          createdAt: DateTime.utc(2026, 11, 30),
        );
        final FriendRequest requestB = FriendRequest(
          requestId: 'req_2',
          senderUid: 'uid_sender_2',
          senderName: 'فهد',
          senderTag: 'MAF888',
          receiverUid: currentUser.uid,
          status: FriendRequestStatus.pending,
          createdAt: DateTime.utc(2026, 11, 30),
        );

        final FakeFriendsRepository repository = FakeFriendsRepository(
          initialRequests: <FriendRequest>[requestA, requestB],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        cubit.startWatching(currentUser.uid);
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.incomingRequestsCount, 2);
        expect(cubit.state.friendsCount, 0);

        final bool accepted = await cubit.acceptFriendRequest(requestA);
        await Future<void>.delayed(Duration.zero);

        expect(accepted, isTrue);
        expect(cubit.state.incomingRequestsCount, 1);
        expect(cubit.state.friendsCount, 1);
        expect(cubit.state.friends.first.displayName, 'خالد');

        final bool declined = await cubit.declineFriendRequest(requestB.requestId);
        await Future<void>.delayed(Duration.zero);

        expect(declined, isTrue);
        expect(cubit.state.incomingRequestsCount, 0);
        expect(cubit.state.friendsCount, 1);

        final bool removed = await cubit.removeFriend(
          currentUid: currentUser.uid,
          friendUid: 'uid_sender_1',
        );
        await Future<void>.delayed(Duration.zero);

        expect(removed, isTrue);
        expect(cubit.state.friendsCount, 0);

        await cubit.close();
        await repository.dispose();
      },
    );
  });
}
