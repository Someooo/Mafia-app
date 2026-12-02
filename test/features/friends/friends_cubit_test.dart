import 'dart:async';

import 'package:barber_sync/core/theme/app_theme.dart';
import 'package:barber_sync/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:barber_sync/features/friends/data/models/blocked_user_model.dart';
import 'package:barber_sync/features/friends/data/models/friend_entry_model.dart';
import 'package:barber_sync/features/friends/data/models/friend_request_model.dart';
import 'package:barber_sync/features/friends/data/repositories/firebase_friends_repository.dart';
import 'package:barber_sync/features/friends/domain/entities/blocked_user.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_entry.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_request.dart';
import 'package:barber_sync/features/friends/domain/entities/player_tag_validator.dart';
import 'package:barber_sync/features/friends/domain/entities/user_report_reason.dart';
import 'package:barber_sync/features/friends/domain/exceptions/friends_exception.dart';
import 'package:barber_sync/features/friends/domain/repositories/friends_repository.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_state.dart';
import 'package:barber_sync/features/friends/presentation/screens/friends_screen.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/profile/domain/repositories/profile_repository.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:barber_sync/features/room_invites/data/repositories/firebase_room_invite_repository.dart';
import 'package:barber_sync/features/room_invites/domain/entities/room_invite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeFriendsRemoteDataSource implements FriendsRemoteDataSource {
  FakeFriendsRemoteDataSource({
    List<PlayerProfile>? directory,
  }) : _directory =
            List<PlayerProfile>.from(directory ?? const <PlayerProfile>[]);

  final List<PlayerProfile> _directory;
  final Map<String, BlockedUserModel> _blockedByUid =
      <String, BlockedUserModel>{};
  final List<Map<String, dynamic>> createdReports = <Map<String, dynamic>>[];

  @override
  Future<List<PlayerProfile>> findPlayersByNormalizedTag(
    String normalizedTag, {
    int limit = PlayerTagValidator.maxSearchResults,
  }) async {
    return _directory
        .where(
          (PlayerProfile p) =>
              PlayerTagValidator.normalize(p.playerTag) == normalizedTag,
        )
        .take(limit)
        .toList(growable: false);
  }

  @override
  Future<List<PlayerProfile>> searchPlayersByNormalizedName(
    String normalizedName, {
    int limit = PlayerTagValidator.maxSearchResults,
  }) async {
    return _directory
        .where(
          (PlayerProfile p) => p.displayNameLower.startsWith(normalizedName),
        )
        .take(limit)
        .toList(growable: false);
  }

  @override
  Future<bool> isAlreadyFriend({
    required String currentUid,
    required String targetUid,
  }) async =>
      false;

  @override
  Future<bool> hasPendingRequest({
    required String senderUid,
    required String receiverUid,
  }) async =>
      false;

  @override
  Future<void> createFriendRequest(FriendRequestModel requestModel) async {}

  @override
  Future<void> acceptFriendRequestAtomically(
    FriendRequestModel requestModel,
  ) async {}

  @override
  Future<void> updateRequestStatus({
    required String requestId,
    required FriendRequestStatus status,
  }) async {}

  @override
  Future<void> removeFriendAtomically({
    required String currentUid,
    required String friendUid,
  }) async {}

  @override
  Stream<List<FriendEntryModel>> watchFriendModels(String currentUid) =>
      Stream<List<FriendEntryModel>>.value(const <FriendEntryModel>[]);

  @override
  Stream<List<FriendRequestModel>> watchIncomingRequestModels(
    String currentUid,
  ) =>
      Stream<List<FriendRequestModel>>.value(const <FriendRequestModel>[]);

  @override
  Future<Set<String>> getBlockedUids(String currentUid) async {
    return Set<String>.unmodifiable(_blockedByUid.keys);
  }

  @override
  Stream<List<BlockedUserModel>> watchBlockedUserModels(String currentUid) =>
      Stream<List<BlockedUserModel>>.value(
        List<BlockedUserModel>.unmodifiable(_blockedByUid.values),
      );

  @override
  Future<void> blockUserAtomically({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  }) async {
    _blockedByUid[targetUid] = BlockedUserModel(
      uid: targetUid,
      displayName: targetName,
      playerTag: targetTag,
      blockedAt: DateTime(2026, 12, 2),
    );
  }

  @override
  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    _blockedByUid.remove(targetUid);
  }

  @override
  Future<void> createUserReport({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  }) async {
    createdReports.add(<String, dynamic>{
      'reporterUid': reporterUid,
      'targetUid': targetUid,
      'targetName': targetName,
      'targetTag': targetTag,
      'reason': reason.value,
      'details': (details ?? '').trim(),
    });
  }
}

class FakeFriendsRepository implements FriendsRepository {
  FakeFriendsRepository({
    List<PlayerProfile>? directory,
    List<FriendEntry>? initialFriends,
    List<FriendRequest>? initialRequests,
    List<BlockedUser>? initialBlockedUsers,
  })  : _directory =
            List<PlayerProfile>.from(directory ?? const <PlayerProfile>[]),
        _friends =
            List<FriendEntry>.from(initialFriends ?? const <FriendEntry>[]),
        _requests = List<FriendRequest>.from(
          initialRequests ?? const <FriendRequest>[],
        ),
        _blockedUsers = List<BlockedUser>.from(
          initialBlockedUsers ?? const <BlockedUser>[],
        );

  final List<PlayerProfile> _directory;
  final List<FriendEntry> _friends;
  final List<FriendRequest> _requests;
  final List<BlockedUser> _blockedUsers;
  final List<Map<String, dynamic>> submittedReports = <Map<String, dynamic>>[];

  final StreamController<List<FriendEntry>> _friendsController =
      StreamController<List<FriendEntry>>.broadcast();
  final StreamController<List<FriendRequest>> _requestsController =
      StreamController<List<FriendRequest>>.broadcast();
  final StreamController<List<BlockedUser>> _blockedController =
      StreamController<List<BlockedUser>>.broadcast();

  Set<String> get _blockedUidSet =>
      _blockedUsers.map((BlockedUser u) => u.uid).toSet();

  void _emitFriends() {
    if (!_friendsController.isClosed) {
      _friendsController.add(List<FriendEntry>.unmodifiable(_friends));
    }
  }

  void _emitRequests() {
    if (!_requestsController.isClosed) {
      final Set<String> blocked = _blockedUidSet;
      _requestsController.add(
        List<FriendRequest>.unmodifiable(
          _requests.where(
            (FriendRequest r) =>
                r.status == FriendRequestStatus.pending &&
                !blocked.contains(r.senderUid),
          ),
        ),
      );
    }
  }

  void _emitBlocked() {
    if (!_blockedController.isClosed) {
      _blockedController.add(List<BlockedUser>.unmodifiable(_blockedUsers));
    }
  }

  @override
  Future<List<PlayerProfile>> searchPlayers(
    String query, {
    String? currentUid,
  }) async {
    final String trimmed = PlayerTagValidator.validateSearchQuery(query);
    final bool isTag = PlayerTagValidator.isTagQuery(trimmed);
    final String normalizedTag = PlayerTagValidator.normalize(trimmed);
    final String normalizedName = PlayerTagValidator.normalizeNameQuery(trimmed);

    final Iterable<PlayerProfile> tagMatches = isTag
        ? _directory.where(
            (PlayerProfile p) =>
                PlayerTagValidator.normalize(p.playerTag) == normalizedTag,
          )
        : const <PlayerProfile>[];

    final Iterable<PlayerProfile> nameMatches = _directory.where(
      (PlayerProfile p) => p.displayNameLower.startsWith(normalizedName),
    );

    return PlayerTagValidator.mergeAndDeduplicateResults(
      tagMatches: tagMatches,
      nameMatches: nameMatches,
      excludeUid: currentUid,
      blockedUids: _blockedUidSet,
      limit: PlayerTagValidator.maxSearchResults,
    );
  }

  @override
  Future<void> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {
    PlayerTagValidator.validateNotSelfRequest(
      currentUser: currentUser,
      targetPlayer: targetPlayer,
    );

    if (_blockedUidSet.contains(targetPlayer.uid)) {
      throw const FriendsException(
        'لا يمكنك إرسال طلب صداقة للاعب قمت بحظره',
      );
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
      senderTag: PlayerTagValidator.normalize(currentUser.playerTag),
      receiverUid: targetPlayer.uid,
      status: FriendRequestStatus.pending,
      createdAt: DateTime(2026, 11, 30),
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
        addedAt: DateTime(2026, 11, 30),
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
  Stream<List<FriendEntry>> watchFriends(String currentUid) {
    Future<void>.microtask(_emitFriends);
    return _friendsController.stream;
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) {
    Future<void>.microtask(_emitRequests);
    return _requestsController.stream;
  }

  @override
  Stream<Set<String>> watchBlockedUids(String currentUid) {
    return watchBlockedUsers(currentUid).map(
      (List<BlockedUser> users) => Set<String>.unmodifiable(
        users.map((BlockedUser u) => u.uid),
      ),
    );
  }

  @override
  Stream<List<BlockedUser>> watchBlockedUsers(String currentUid) {
    Future<void>.microtask(_emitBlocked);
    return _blockedController.stream;
  }

  @override
  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
  }) async {
    _blockedUsers.removeWhere((BlockedUser u) => u.uid == targetUid);
    _blockedUsers.add(
      BlockedUser(
        uid: targetUid,
        displayName: targetName,
        playerTag: targetTag,
        blockedAt: DateTime(2026, 12, 2),
      ),
    );
    _friends.removeWhere((FriendEntry f) => f.uid == targetUid);
    for (int i = 0; i < _requests.length; i++) {
      final FriendRequest r = _requests[i];
      if ((r.senderUid == currentUid && r.receiverUid == targetUid) ||
          (r.senderUid == targetUid && r.receiverUid == currentUid)) {
        _requests[i] = r.copyWith(status: FriendRequestStatus.declined);
      }
    }
    _emitBlocked();
    _emitFriends();
    _emitRequests();
  }

  @override
  Future<void> unblockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    _blockedUsers.removeWhere((BlockedUser u) => u.uid == targetUid);
    _emitBlocked();
  }

  @override
  Future<void> reportUser({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
  }) async {
    submittedReports.add(<String, dynamic>{
      'reporterUid': reporterUid,
      'targetUid': targetUid,
      'targetName': targetName,
      'targetTag': targetTag,
      'reason': reason.value,
      'details': (details ?? '').trim(),
    });
  }

  Future<void> dispose() async {
    await _friendsController.close();
    await _requestsController.close();
    await _blockedController.close();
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

void main() {
  final PlayerProfile currentUser = PlayerProfile(
    uid: 'uid_me',
    displayName: 'Sami Host',
    playerTag: 'MAF100',
    isOnline: true,
    createdAt: DateTime(2026, 11, 30),
  );

  final PlayerProfile samiPlayer = PlayerProfile(
    uid: 'uid_sami_2',
    displayName: 'Sami Alharbi',
    playerTag: 'MAF482',
    isOnline: true,
    createdAt: DateTime(2026, 11, 30),
  );

  final PlayerProfile arabicPlayer = PlayerProfile(
    uid: 'uid_arabic_1',
    displayName: 'سامي البطل',
    playerTag: 'MAF777',
    isOnline: false,
    createdAt: DateTime(2026, 11, 30),
  );

  final PlayerProfile tagNamedPlayer = PlayerProfile(
    uid: 'uid_tag_named',
    displayName: 'MAF123',
    playerTag: 'MAF123',
    isOnline: true,
    createdAt: DateTime(2026, 11, 30),
  );

  group('Friends Domain, Models, Dual Search & Moderation Tests', () {
    test(
      'FriendEntryModel and FriendRequestModel serialize and map cleanly to domain entities',
      () {
        final DateTime now = DateTime(2026, 11, 30);
        final FriendEntry entity = FriendEntry(
          uid: 'uid_1',
          displayName: 'خالد',
          playerTag: 'MAF777',
          isOnline: true,
          addedAt: now,
        );
        final FriendEntryModel model = FriendEntryModel.fromEntity(entity);
        final FriendEntry roundTrip = FriendEntryModel.fromFirestore(
          'uid_1',
          model.toFirestore(),
        ).toEntity();
        expect(roundTrip, equals(entity));

        final FriendRequest reqEntity = FriendRequest(
          requestId: 'req_1',
          senderUid: 'uid_1',
          senderName: 'خالد',
          senderTag: 'MAF777',
          receiverUid: 'uid_me',
          status: FriendRequestStatus.pending,
          createdAt: now,
        );
        final FriendRequestModel reqModel =
            FriendRequestModel.fromEntity(reqEntity);
        final FriendRequest reqRoundTrip = FriendRequestModel.fromFirestore(
          'req_1',
          reqModel.toFirestore(),
        ).toEntity();
        expect(reqRoundTrip, equals(reqEntity));
      },
    );

    test(
      'FirebaseFriendsRepository.searchPlayers supports lowercase/mixed-case name, Arabic name, #playerTag, deduplication, excludes self, and excludes blocked users until unblocked',
      () async {
        final FakeFriendsRemoteDataSource remote = FakeFriendsRemoteDataSource(
          directory: <PlayerProfile>[
            currentUser,
            samiPlayer,
            arabicPlayer,
            tagNamedPlayer,
          ],
        );
        final FirebaseFriendsRepository repository = FirebaseFriendsRepository(
          remoteDataSource: remote,
        );

        await expectLater(
          () => repository.searchPlayers('a', currentUid: currentUser.uid),
          throwsA(
            isA<FriendsException>().having(
              (FriendsException e) => e.message,
              'message',
              'أدخل حرفين على الأقل للبحث',
            ),
          ),
        );

        final List<PlayerProfile> englishMatches =
            await repository.searchPlayers(
          'sami',
          currentUid: currentUser.uid,
        );
        expect(englishMatches, equals(<PlayerProfile>[samiPlayer]));

        await repository.blockUser(
          currentUid: currentUser.uid,
          targetUid: samiPlayer.uid,
          targetName: samiPlayer.displayName,
          targetTag: samiPlayer.playerTag,
        );
        final List<PlayerProfile> afterBlock = await repository.searchPlayers(
          'sami',
          currentUid: currentUser.uid,
        );
        expect(afterBlock, isEmpty);

        await repository.unblockUser(
          currentUid: currentUser.uid,
          targetUid: samiPlayer.uid,
        );
        final List<PlayerProfile> afterUnblock = await repository.searchPlayers(
          'SaMi',
          currentUid: currentUser.uid,
        );
        expect(afterUnblock, equals(<PlayerProfile>[samiPlayer]));

        final List<PlayerProfile> arabicMatches =
            await repository.searchPlayers(
          'سامي',
          currentUid: currentUser.uid,
        );
        expect(arabicMatches, equals(<PlayerProfile>[arabicPlayer]));

        final List<PlayerProfile> tagMatches = await repository.searchPlayers(
          '#maf482',
          currentUid: currentUser.uid,
        );
        expect(tagMatches, equals(<PlayerProfile>[samiPlayer]));

        final List<PlayerProfile> deduplicated = await repository.searchPlayers(
          'MAF123',
          currentUid: currentUser.uid,
        );
        expect(deduplicated.length, 1);
        expect(deduplicated.first, equals(tagNamedPlayer));

        await repository.reportUser(
          reporterUid: currentUser.uid,
          targetUid: samiPlayer.uid,
          targetName: samiPlayer.displayName,
          targetTag: samiPlayer.playerTag,
          reason: UserReportReason.harassment,
          details: 'إساءة متكررة',
        );
        expect(remote.createdReports.length, 1);
        expect(remote.createdReports.first['reporterUid'], currentUser.uid);
        expect(remote.createdReports.first['targetUid'], samiPlayer.uid);
        expect(
          remote.createdReports.first['reason'],
          UserReportReason.harassment.value,
        );
        expect(remote.createdReports.first['details'], 'إساءة متكررة');
      },
    );

    test(
      'blocking a user removes active friendship, hides from search and incoming invites, and unblocking restores visibility',
      () async {
        final FriendEntry activeFriend = FriendEntry(
          uid: samiPlayer.uid,
          displayName: samiPlayer.displayName,
          playerTag: samiPlayer.playerTag,
          isOnline: true,
          addedAt: DateTime(2026, 11, 30),
        );
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, samiPlayer, arabicPlayer],
          initialFriends: <FriendEntry>[activeFriend],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        cubit.startWatching(currentUser.uid);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.friendsCount, 1);

        final bool blocked = await cubit.blockUser(
          currentUid: currentUser.uid,
          targetUid: samiPlayer.uid,
          targetName: samiPlayer.displayName,
          targetTag: samiPlayer.playerTag,
        );
        await Future<void>.delayed(Duration.zero);

        expect(blocked, isTrue);
        expect(cubit.state.actionMessage, 'تم حظر اللاعب');
        expect(cubit.state.friendsCount, 0);
        expect(cubit.state.isBlocked(samiPlayer.uid), isTrue);
        expect(cubit.state.blockedUsers.length, 1);

        await cubit.searchPlayers('sami', currentUid: currentUser.uid);
        expect(cubit.state.searchStatus, FriendSearchStatus.notFound);
        expect(cubit.state.searchResults, isEmpty);

        final List<RoomInvite> filteredInvites =
            FirebaseRoomInviteRepository.filterAndSortPendingInvites(
          <RoomInvite>[
            RoomInvite(
              inviteId: 'room_1_uid_me',
              roomId: 'room_1',
              roomCode: 'MAF999',
              senderUid: samiPlayer.uid,
              senderName: samiPlayer.displayName,
              senderTag: samiPlayer.playerTag,
              receiverUid: currentUser.uid,
              status: RoomInviteStatus.pending,
              createdAt: DateTime(2026, 12, 2),
            ),
          ],
          blockedUids: cubit.state.blockedUids,
        );
        expect(filteredInvites, isEmpty);

        final bool unblocked = await cubit.unblockUser(
          currentUid: currentUser.uid,
          targetUid: samiPlayer.uid,
        );
        await Future<void>.delayed(Duration.zero);

        expect(unblocked, isTrue);
        expect(cubit.state.isBlocked(samiPlayer.uid), isFalse);
        expect(cubit.state.blockedUsers, isEmpty);

        await cubit.searchPlayers('sami', currentUid: currentUser.uid);
        expect(cubit.state.searchStatus, FriendSearchStatus.found);
        expect(cubit.state.searchResults, equals(<PlayerProfile>[samiPlayer]));

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'FriendsCubit.reportUser submits valid report and emits Arabic confirmation message',
      () async {
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, samiPlayer],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        final bool reported = await cubit.reportUser(
          reporterUid: currentUser.uid,
          targetUid: samiPlayer.uid,
          targetName: samiPlayer.displayName,
          targetTag: samiPlayer.playerTag,
          reason: UserReportReason.spam,
          details: 'دعوات مزعجة',
        );

        expect(reported, isTrue);
        expect(cubit.state.actionMessage, 'تم إرسال البلاغ بنجاح');
        expect(repository.submittedReports.length, 1);
        expect(
          repository.submittedReports.first['reason'],
          UserReportReason.spam.value,
        );

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'FriendsCubit.searchPlayers updates searchResults and handles empty or <2 char queries',
      () async {
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, samiPlayer, arabicPlayer],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        await cubit.searchPlayers('s', currentUid: currentUser.uid);
        expect(cubit.state.searchStatus, FriendSearchStatus.error);
        expect(cubit.state.errorMessage, 'أدخل حرفين على الأقل للبحث');

        await cubit.searchPlayers('sami', currentUid: currentUser.uid);
        expect(cubit.state.searchStatus, FriendSearchStatus.found);
        expect(cubit.state.searchResults, equals(<PlayerProfile>[samiPlayer]));
        expect(cubit.state.errorMessage, isNull);

        await cubit.searchPlayers('MAF999', currentUid: currentUser.uid);
        expect(cubit.state.searchStatus, FriendSearchStatus.notFound);
        expect(cubit.state.searchResults, isEmpty);
        expect(
          cubit.state.errorMessage,
          'لم يتم العثور على لاعبين بهذا الاسم أو الكود',
        );

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'sendFriendRequest succeeds for valid target, tracks sentRequestUids, and blocks self-requests and duplicates',
      () async {
        final FakeFriendsRepository repository = FakeFriendsRepository(
          directory: <PlayerProfile>[currentUser, samiPlayer],
        );
        final FriendsCubit cubit = FriendsCubit(repository: repository);

        final bool selfSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: currentUser,
        );
        expect(selfSend, isFalse);
        expect(cubit.state.errorMessage, 'لا يمكنك إرسال طلب صداقة لنفسك');

        final bool validSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: samiPlayer,
        );
        expect(validSend, isTrue);
        expect(cubit.state.hasSentRequestTo(samiPlayer.uid), isTrue);
        expect(cubit.state.actionMessage, isNotNull);

        final bool duplicateSend = await cubit.sendFriendRequest(
          currentUser: currentUser,
          targetPlayer: samiPlayer,
        );
        expect(duplicateSend, isFalse);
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
          createdAt: DateTime(2026, 11, 30),
        );
        final FriendRequest requestB = FriendRequest(
          requestId: 'req_2',
          senderUid: 'uid_sender_2',
          senderName: 'فهد',
          senderTag: 'MAF888',
          receiverUid: currentUser.uid,
          status: FriendRequestStatus.pending,
          createdAt: DateTime(2026, 11, 30),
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

        final bool declined =
            await cubit.declineFriendRequest(requestB.requestId);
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

    testWidgets(
      'FriendsScreen supports dual-mode search, reporting, blocking, and unblocking from المحظورون sheet',
      (WidgetTester tester) async {
        final FriendRequest incomingReq = FriendRequest(
          requestId: 'req_ui_1',
          senderUid: 'uid_sender_ui',
          senderName: 'راشد',
          senderTag: 'MAF555',
          receiverUid: currentUser.uid,
          status: FriendRequestStatus.pending,
          createdAt: DateTime(2026, 11, 30),
        );
        final FriendEntry existingFriend = FriendEntry(
          uid: 'uid_friend_ui',
          displayName: 'سعود',
          playerTag: 'MAF333',
          isOnline: true,
          addedAt: DateTime(2026, 11, 30),
        );
        final PlayerProfile existingFriendProfile = PlayerProfile(
          uid: existingFriend.uid,
          displayName: 'Sami Friend',
          playerTag: existingFriend.playerTag,
          isOnline: true,
          createdAt: DateTime(2026, 11, 30),
        );

        final FakeFriendsRepository friendsRepo = FakeFriendsRepository(
          directory: <PlayerProfile>[
            currentUser,
            samiPlayer,
            existingFriendProfile,
            arabicPlayer,
          ],
          initialFriends: <FriendEntry>[existingFriend],
          initialRequests: <FriendRequest>[incomingReq],
        );
        final FriendsCubit friendsCubit =
            FriendsCubit(repository: friendsRepo);
        final ProfileCubit profileCubit =
            ProfileCubit(repository: _StubProfileRepository(currentUser));

        addTearDown(() async {
          await friendsCubit.close();
          await profileCubit.close();
          await friendsRepo.dispose();
        });

        await profileCubit.initializeProfile();

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<ProfileCubit>.value(value: profileCubit),
              BlocProvider<FriendsCubit>.value(value: friendsCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const FriendsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('إدارة الأصدقاء'), findsOneWidget);
        expect(find.text('البحث عن أصدقاء'), findsOneWidget);
        expect(find.text('راشد'), findsOneWidget);
        expect(find.text('سعود'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'sami');
        await tester.tap(find.text('بحث'));
        await tester.pumpAndSettle();

        expect(find.text('Sami Alharbi'), findsOneWidget);
        expect(find.text('#MAF482'), findsOneWidget);
        expect(find.text('Sami Friend'), findsOneWidget);
        expect(find.text('صديق بالفعل'), findsOneWidget);
        expect(find.text('إرسال طلب'), findsOneWidget);

        await tester.tap(find.byKey(ValueKey<String>('search_menu_${samiPlayer.uid}')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('إبلاغ عن اللاعب'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إساءة أو مضايقة'));
        await tester.pump();
        await tester.tap(find.text('إرسال البلاغ'));
        await tester.pumpAndSettle();

        expect(friendsRepo.submittedReports.length, 1);
        expect(find.text('تم إرسال البلاغ بنجاح'), findsOneWidget);

        await tester.tap(find.byKey(ValueKey<String>('search_menu_${samiPlayer.uid}')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حظر اللاعب'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'هل تريد حظر ${samiPlayer.displayName}؟ لن يتمكن من إرسال طلبات صداقة أو دعوات لك',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('تأكيد الحظر'));
        await tester.pumpAndSettle();

        expect(find.text('تم حظر اللاعب'), findsOneWidget);
        expect(find.text('Sami Alharbi'), findsNothing);
        expect(find.text('المحظورون (1)'), findsOneWidget);

        await tester.tap(find.text('المحظورون (1)'));
        await tester.pumpAndSettle();

        expect(find.text('Sami Alharbi'), findsOneWidget);
        await tester.tap(find.text('إلغاء الحظر'));
        await tester.pumpAndSettle();

        expect(find.text('لا يوجد أي لاعبين محظورين حالياً'), findsOneWidget);
      },
    );
  });
}
