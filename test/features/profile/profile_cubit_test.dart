import 'dart:async';

import 'package:barber_sync/core/di/service_locator.dart';
import 'package:barber_sync/core/theme/app_theme.dart';
import 'package:barber_sync/features/friends/domain/entities/blocked_user.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_entry.dart';
import 'package:barber_sync/features/friends/domain/entities/friend_request.dart';
import 'package:barber_sync/features/friends/domain/entities/user_report_reason.dart';
import 'package:barber_sync/features/friends/domain/repositories/friends_repository.dart';
import 'package:barber_sync/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:barber_sync/features/profile/data/models/player_profile_model.dart';
import 'package:barber_sync/features/profile/data/repositories/firebase_profile_repository.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/profile/domain/repositories/profile_repository.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_state.dart';
import 'package:barber_sync/features/profile/presentation/widgets/edit_display_name_sheet.dart';
import 'package:barber_sync/features/profile/presentation/widgets/privacy_policy_sheet.dart';
import 'package:barber_sync/features/room/domain/entities/game_room.dart';
import 'package:barber_sync/features/room_invites/domain/entities/room_invite.dart';
import 'package:barber_sync/features/room_invites/domain/repositories/room_invite_repository.dart';
import 'package:barber_sync/features/room_invites/presentation/cubit/room_invite_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    PlayerProfile? initialProfile,
    this.shouldFail = false,
    this.shouldFailDelete = false,
    this.emitStreamOnUpdate = true,
  }) : _profile = initialProfile ??
            PlayerProfile(
              uid: 'uid_test_1',
              displayName: 'لاعب جديد',
              playerTag: 'MAF482',
              isOnline: true,
              createdAt: DateTime.utc(2026, 11, 30),
            );

  PlayerProfile _profile;
  bool shouldFail;
  bool shouldFailDelete;
  bool emitStreamOnUpdate;
  int deleteCallCount = 0;
  VoidCallback? onDeleteAccountAndDataCalled;
  Completer<void>? pendingUpdateCompleter;
  Completer<void>? pendingDeleteCompleter;
  final StreamController<PlayerProfile> _controller =
      StreamController<PlayerProfile>.broadcast();

  bool get hasProfileListener => _controller.hasListener;

  @override
  Future<PlayerProfile> ensureAuthenticatedProfile() async {
    if (shouldFail) {
      throw Exception('Failed to authenticate profile');
    }
    _controller.add(_profile);
    return _profile;
  }

  @override
  Future<PlayerProfile> updateDisplayName(String newName) async {
    if (pendingUpdateCompleter != null) {
      await pendingUpdateCompleter!.future;
    }
    if (shouldFail) {
      throw Exception('Failed to update display name');
    }
    final String validated =
        FirebaseProfileRepository.validateAndNormalizeName(newName);
    _profile = _profile.copyWith(displayName: validated);
    if (emitStreamOnUpdate) {
      _controller.add(_profile);
    }
    return _profile;
  }

  @override
  Future<void> deleteAccountAndData() async {
    onDeleteAccountAndDataCalled?.call();
    if (pendingDeleteCompleter != null) {
      await pendingDeleteCompleter!.future;
    }
    if (shouldFailDelete) {
      throw Exception('Failed to delete account');
    }
    deleteCallCount++;
    _profile = PlayerProfile(
      uid: 'uid_fresh_$deleteCallCount',
      displayName: 'لاعب جديد',
      playerTag: 'MAF90$deleteCallCount',
      isOnline: true,
      createdAt: DateTime.utc(2026, 12, 2),
    );
  }

  @override
  Stream<PlayerProfile> watchCurrentProfile() => _controller.stream;

  Future<void> dispose() async {
    await _controller.close();
  }
}

class _LifecycleTrackingFriendsRepository implements FriendsRepository {
  final List<String> watchedUids = <String>[];
  final StreamController<List<FriendEntry>> friendsController =
      StreamController<List<FriendEntry>>.broadcast();
  final StreamController<List<FriendRequest>> requestsController =
      StreamController<List<FriendRequest>>.broadcast();
  final StreamController<List<BlockedUser>> blockedController =
      StreamController<List<BlockedUser>>.broadcast();

  bool get hasAnyActiveListener =>
      friendsController.hasListener ||
      requestsController.hasListener ||
      blockedController.hasListener;

  @override
  Stream<List<FriendEntry>> watchFriends(String currentUid) {
    watchedUids.add(currentUid);
    return friendsController.stream;
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests(String currentUid) =>
      requestsController.stream;

  @override
  Stream<List<BlockedUser>> watchBlockedUsers(String currentUid) =>
      blockedController.stream;

  @override
  Stream<Set<String>> watchBlockedUids(String currentUid) =>
      blockedController.stream.map(
        (List<BlockedUser> users) =>
            users.map((BlockedUser u) => u.uid).toSet(),
      );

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

  Future<void> dispose() async {
    await Future.wait(<Future<void>>[
      friendsController.close(),
      requestsController.close(),
      blockedController.close(),
    ]);
  }
}

class _LifecycleTrackingRoomInviteRepository implements RoomInviteRepository {
  final List<String> watchedReceiverUids = <String>[];
  final StreamController<List<RoomInvite>> incomingController =
      StreamController<List<RoomInvite>>.broadcast();
  final StreamController<Set<String>> sentController =
      StreamController<Set<String>>.broadcast();

  bool get hasAnyActiveListener =>
      incomingController.hasListener || sentController.hasListener;

  @override
  Stream<List<RoomInvite>> watchIncomingRoomInvites(String receiverUid) {
    watchedReceiverUids.add(receiverUid);
    return incomingController.stream;
  }

  @override
  Stream<Set<String>> watchSentPendingInviteUids({
    required String roomId,
    required String senderUid,
  }) =>
      sentController.stream;

  @override
  Future<void> sendRoomInvite({
    required GameRoom room,
    required PlayerProfile sender,
    required FriendEntry friend,
  }) async {}

  @override
  Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {}

  Future<void> dispose() async {
    await Future.wait(<Future<void>>[
      incomingController.close(),
      sentController.close(),
    ]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await sl.reset();
  });

  group('PlayerProfile & ProfileCubit Unit Tests', () {
    test(
      'PlayerProfile validates 2..20 character Arabic and English names and rejects <2 or >20 characters',
      () {
        const String arabic20 = 'أحمد محمد علي الحربي';
        const String english20 = 'ABCDEFGHIJKLMNOPQRST';
        const String english21 = 'ABCDEFGHIJKLMNOPQRSTU';

        expect(arabic20.length, 20);
        expect(english20.length, 20);
        expect(english21.length, 21);

        expect(PlayerProfile.isValidDisplayName(arabic20), isTrue);
        expect(PlayerProfile.isValidDisplayName(english20), isTrue);
        expect(PlayerProfile.isValidDisplayName('  مي  '), isTrue);

        expect(PlayerProfile.isValidDisplayName(''), isFalse);
        expect(PlayerProfile.isValidDisplayName('   '), isFalse);
        expect(PlayerProfile.isValidDisplayName('أ'), isFalse);
        expect(PlayerProfile.isValidDisplayName('  A  '), isFalse);
        expect(PlayerProfile.isValidDisplayName(english21), isFalse);

        expect(
          () => PlayerProfile.validateAndNormalizeDisplayName('أ'),
          throwsArgumentError,
        );
        expect(
          () => PlayerProfile.validateAndNormalizeDisplayName(english21),
          throwsArgumentError,
        );
        expect(
          PlayerProfile.validateAndNormalizeDisplayName('  $arabic20  '),
          arabic20,
        );
      },
    );

    test(
      'PlayerProfileModel and FirebaseProfileRepository persist displayNameLower on create and rename and support legacy docs without displayNameLower',
      () {
        final PlayerProfile profile = PlayerProfile(
          uid: 'uid_sami',
          displayName: 'Sami Alharbi',
          playerTag: 'MAF482',
          isOnline: true,
          createdAt: DateTime(2026, 12, 2),
        );

        final Map<String, dynamic> createdDoc =
            FirebaseProfileRepository.buildProfileDocumentData(profile);
        expect(createdDoc['displayName'], 'Sami Alharbi');
        expect(createdDoc['displayNameLower'], 'sami alharbi');

        final PlayerProfile renamed =
            profile.copyWith(displayName: 'سامي القائد');
        final Map<String, dynamic> updatedDoc =
            FirebaseProfileRepository.buildDisplayNameUpdateData(renamed);
        expect(updatedDoc['displayName'], 'سامي القائد');
        expect(updatedDoc['displayNameLower'], 'سامي القائد');

        final PlayerProfileModel legacyModel = PlayerProfileModel.fromFirestore(
          'uid_legacy',
          <String, dynamic>{
            'uid': 'uid_legacy',
            'displayName': 'Sami Legacy',
            'playerTag': 'MAF901',
            'isOnline': false,
          },
        );
        expect(legacyModel.displayName, 'Sami Legacy');
        expect(legacyModel.displayNameLower, 'sami legacy');
        expect(legacyModel.toEntity().displayNameLower, 'sami legacy');
      },
    );

    test(
      'PlayerProfile value equality, copyWith, and 6-char uppercase tag generation work accurately',
      () {
        final DateTime created = DateTime.utc(2026, 11, 30);
        final PlayerProfile profileA = PlayerProfile(
          uid: 'user_123',
          displayName: 'لاعب جديد',
          playerTag: 'MAF482',
          isOnline: true,
          createdAt: created,
        );
        final PlayerProfile profileB = PlayerProfile(
          uid: 'user_123',
          displayName: 'لاعب جديد',
          playerTag: 'MAF482',
          isOnline: true,
          createdAt: created,
        );

        expect(profileA, equals(profileB));
        expect(profileA.hashCode, equals(profileB.hashCode));

        final PlayerProfile updated = profileA.copyWith(displayName: 'سامي');
        expect(updated.displayName, 'سامي');
        expect(updated.playerTag, 'MAF482');
        expect(updated.uid, 'user_123');

        final String candidateTag =
            FirebaseProfileRepository.generateCandidateTag();
        expect(candidateTag.length, 6);
        expect(candidateTag.startsWith('MAF'), isTrue);
        expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(candidateTag), isTrue);
      },
    );

    test(
      'setupServiceLocator registers ProfileCubit as a shared LazySingleton',
      () {
        setupServiceLocator();
        final ProfileCubit first = sl<ProfileCubit>();
        final ProfileCubit second = sl<ProfileCubit>();

        expect(identical(first, second), isTrue);
      },
    );

    test(
      'ProfileCubit initializes profile from repository and emits ProfileLoaded',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository();
        final ProfileCubit cubit = ProfileCubit(repository: repository);

        expect(cubit.state.status, ProfileStatus.initial);
        expect(cubit.state.profile, isNull);

        await cubit.initializeProfile();

        expect(cubit.state, isA<ProfileLoaded>());
        expect(cubit.state.status, ProfileStatus.loaded);
        expect(cubit.state.profile, isNotNull);
        expect(cubit.state.profile!.displayName, 'لاعب جديد');
        expect(cubit.state.profile!.playerTag, 'MAF482');
        expect(cubit.state.errorMessage, isNull);

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'ProfileCubit immediately emits ProfileLoaded with updated 20-char Arabic/English displayName without waiting for watchCurrentProfile stream',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository(
          emitStreamOnUpdate: false,
        );
        final ProfileCubit cubit = ProfileCubit(repository: repository);
        await cubit.initializeProfile();

        final bool emptyResult = await cubit.updateDisplayName('   ');
        expect(emptyResult, isFalse);
        expect(cubit.state.status, ProfileStatus.error);

        final bool tooShortResult = await cubit.updateDisplayName('أ');
        expect(tooShortResult, isFalse);
        expect(cubit.state.status, ProfileStatus.error);

        final bool tooLongResult = await cubit.updateDisplayName(
          'اسم طويل جدا يتجاوز الحد المسموح به في اللعبة',
        );
        expect(tooLongResult, isFalse);
        expect(cubit.state.status, ProfileStatus.error);

        const String arabic20 = 'أحمد محمد علي الحربي';
        final bool arabicResult = await cubit.updateDisplayName(' $arabic20 ');
        expect(arabicResult, isTrue);
        expect(cubit.state, isA<ProfileLoaded>());
        expect(cubit.state.status, ProfileStatus.loaded);
        expect(cubit.state.profile!.displayName, arabic20);

        const String english20 = 'SyndicateBoss_2026XX';
        expect(english20.length, 20);
        final bool englishResult = await cubit.updateDisplayName(english20);
        expect(englishResult, isTrue);
        expect(cubit.state, isA<ProfileLoaded>());
        expect(cubit.state.profile!.displayName, english20);

        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'ProfileCubit.deleteAccount emits deleting state, invokes deleteAccountAndData, and loads fresh guest identity',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository(
          initialProfile: PlayerProfile(
            uid: 'uid_old_user',
            displayName: 'سامي',
            playerTag: 'MAF123',
            isOnline: true,
            createdAt: DateTime.utc(2026, 11, 30),
          ),
        );
        final ProfileCubit cubit = ProfileCubit(repository: repository);
        await cubit.initializeProfile();

        final List<ProfileStatus> observedStatuses = <ProfileStatus>[];
        final StreamSubscription<ProfileState> sub = cubit.stream.listen(
          (ProfileState s) => observedStatuses.add(s.status),
        );

        await cubit.deleteAccount();
        await Future<void>.delayed(Duration.zero);

        expect(repository.deleteCallCount, 1);
        expect(observedStatuses, contains(ProfileStatus.deleting));
        expect(cubit.state, isA<ProfileLoaded>());
        expect(cubit.state.profile!.uid, 'uid_fresh_1');
        expect(cubit.state.profile!.displayName, 'لاعب جديد');
        expect(cubit.state.profile!.playerTag, 'MAF901');
        expect(cubit.state.errorMessage, isNull);

        await sub.cancel();
        await cubit.close();
        await repository.dispose();
      },
    );

    test(
      'ProfileCubit.deleteAccount cancels profile, FriendsCubit, and RoomInviteCubit streams before deleteAccountAndData and restarts cleanly on new uid',
      () async {
        final List<String> lifecycleEvents = <String>[];
        final _LifecycleTrackingFriendsRepository friendsRepo =
            _LifecycleTrackingFriendsRepository();
        final _LifecycleTrackingRoomInviteRepository inviteRepo =
            _LifecycleTrackingRoomInviteRepository();
        final FriendsCubit friendsCubit = FriendsCubit(repository: friendsRepo);
        final RoomInviteCubit inviteCubit =
            RoomInviteCubit(repository: inviteRepo);

        final FakeProfileRepository profileRepo = FakeProfileRepository(
          initialProfile: PlayerProfile(
            uid: 'uid_old_user',
            displayName: 'سامي',
            playerTag: 'MAF123',
            isOnline: true,
            createdAt: DateTime.utc(2026, 11, 30),
          ),
        );

        bool hadProfileListenerAtDelete = true;
        bool hadFriendsListenerAtDelete = true;
        bool hadInviteListenerAtDelete = true;

        profileRepo.onDeleteAccountAndDataCalled = () {
          lifecycleEvents.add('delete_account_and_data');
          hadProfileListenerAtDelete = profileRepo.hasProfileListener;
          hadFriendsListenerAtDelete = friendsRepo.hasAnyActiveListener;
          hadInviteListenerAtDelete = inviteRepo.hasAnyActiveListener;
        };

        final ProfileCubit profileCubit = ProfileCubit(
          repository: profileRepo,
          onBeforeAccountDelete: () async {
            lifecycleEvents.add('stop_listeners');
            await Future.wait(<Future<void>>[
              friendsCubit.reset(),
              inviteCubit.reset(),
            ]);
          },
        );

        await profileCubit.initializeProfile();
        final String oldUid = profileCubit.state.profile!.uid;
        friendsCubit.watchFriends(oldUid);
        inviteCubit.startListening(oldUid);
        inviteCubit.startWatchingRoomSentInvites(
          roomId: 'room_1',
          senderUid: oldUid,
        );

        friendsRepo.friendsController.add(<FriendEntry>[
          FriendEntry(
            uid: 'friend_1',
            displayName: 'خالد',
            playerTag: 'MAF555',
            isOnline: true,
            addedAt: DateTime.utc(2026, 12, 1),
          ),
        ]);
        inviteRepo.incomingController.add(<RoomInvite>[
          RoomInvite(
            inviteId: 'room_1_uid_old_user',
            roomId: 'room_1',
            roomCode: '123456',
            senderUid: 'friend_1',
            senderName: 'خالد',
            senderTag: 'MAF555',
            receiverUid: oldUid,
            status: RoomInviteStatus.pending,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ]);
        await Future<void>.delayed(Duration.zero);

        expect(profileRepo.hasProfileListener, isTrue);
        expect(friendsRepo.hasAnyActiveListener, isTrue);
        expect(inviteRepo.hasAnyActiveListener, isTrue);
        expect(friendsCubit.state.friends, hasLength(1));
        expect(inviteCubit.state.incomingInvites, hasLength(1));

        await profileCubit.deleteAccount();

        expect(
          lifecycleEvents,
          equals(<String>['stop_listeners', 'delete_account_and_data']),
        );
        expect(hadProfileListenerAtDelete, isFalse);
        expect(hadFriendsListenerAtDelete, isFalse);
        expect(hadInviteListenerAtDelete, isFalse);
        expect(friendsCubit.state.friends, isEmpty);
        expect(friendsCubit.state.incomingRequests, isEmpty);
        expect(friendsCubit.state.blockedUsers, isEmpty);
        expect(inviteCubit.state.incomingInvites, isEmpty);
        expect(inviteCubit.state.invitedFriendUids, isEmpty);

        final String newUid = profileCubit.state.profile!.uid;
        expect(newUid, 'uid_fresh_1');

        friendsCubit.watchFriends(newUid);
        inviteCubit.startListening(newUid);
        expect(friendsRepo.hasAnyActiveListener, isTrue);
        expect(inviteRepo.hasAnyActiveListener, isTrue);
        expect(friendsRepo.watchedUids, equals(<String>[oldUid, newUid]));
        expect(
          inviteRepo.watchedReceiverUids,
          equals(<String>[oldUid, newUid]),
        );

        await profileCubit.close();
        await friendsCubit.close();
        await inviteCubit.close();
        await profileRepo.dispose();
        await friendsRepo.dispose();
        await inviteRepo.dispose();
      },
    );

    test(
      'FirebaseProfileRepository falls back gracefully to local SharedPreferences cache and wipes data on deleteAccountAndData',
      () async {
        final FirebaseProfileRepository offlineRepo =
            FirebaseProfileRepository();
        final PlayerProfile initial =
            await offlineRepo.ensureAuthenticatedProfile();

        expect(initial.displayName, 'لاعب جديد');
        expect(initial.playerTag.length, 6);
        expect(initial.isOnline, isFalse);

        final PlayerProfile renamed =
            await offlineRepo.updateDisplayName('زعيم الطاولة');
        expect(renamed.displayName, 'زعيم الطاولة');
        expect(renamed.playerTag, initial.playerTag);

        expect(
          () => offlineRepo.updateDisplayName('م'),
          throwsArgumentError,
        );

        await offlineRepo.deleteAccountAndData();
        final PlayerProfile freshProfile =
            await offlineRepo.ensureAuthenticatedProfile();
        expect(freshProfile.displayName, 'لاعب جديد');
        expect(freshProfile.uid, isNot(equals(initial.uid)));
      },
    );
  });

  group('EditDisplayNameSheet & Delete Account Widget Tests', () {
    testWidgets(
      'pre-fills current name, caps at 20 chars, shows spinner while saving, closes modal, displays confirmation SnackBar, and updates UI immediately',
      (WidgetTester tester) async {
        final FakeProfileRepository repository = FakeProfileRepository(
          emitStreamOnUpdate: false,
        );
        final ProfileCubit profileCubit = ProfileCubit(repository: repository);
        addTearDown(() async {
          await profileCubit.close();
          await repository.dispose();
        });
        await profileCubit.initializeProfile();

        await tester.pumpWidget(
          BlocProvider<ProfileCubit>.value(
            value: profileCubit,
            child: MaterialApp(
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) {
                    return BlocSelector<ProfileCubit, ProfileState, String>(
                      selector: (ProfileState state) =>
                          state.profile?.displayName ?? 'لاعب جديد',
                      builder: (BuildContext context, String displayName) {
                        return Column(
                          children: [
                            Text(displayName),
                            IconButton(
                              onPressed: () => EditDisplayNameSheet.show(
                                context,
                                initialName: displayName,
                              ),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('لاعب جديد'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();

        final TextField nameField =
            tester.widget<TextField>(find.byType(TextField));
        expect(nameField.maxLength, 20);
        expect(nameField.controller?.text, 'لاعب جديد');

        await tester.enterText(find.byType(TextField), 'أ');
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        expect(find.text('الاسم يجب أن لا يقل عن حرفين'), findsOneWidget);

        final Completer<void> saveCompleter = Completer<void>();
        repository.pendingUpdateCompleter = saveCompleter;

        const String valid25Input = 'أحمد محمد علي الحربي الزعيم';
        final String expectedCapped20 = valid25Input.substring(0, 20);
        await tester.enterText(find.byType(TextField), valid25Input);
        await tester.pump();
        expect(nameField.controller?.text, expectedCapped20);

        await tester.tap(find.text('حفظ'));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(EditDisplayNameSheet), findsOneWidget);

        saveCompleter.complete();
        await tester.pumpAndSettle();

        expect(find.byType(EditDisplayNameSheet), findsNothing);
        expect(find.text('تم تحديث الاسم بنجاح'), findsOneWidget);
        expect(find.text(expectedCapped20), findsOneWidget);
        expect(profileCubit.state, isA<ProfileLoaded>());
        expect(profileCubit.state.profile!.displayName, expectedCapped20);
      },
    );

    testWidgets(
      'delete account button shows Arabic confirmation dialog, respects cancel, wipes data on confirm, closes modal, and shows confirmation SnackBar',
      (WidgetTester tester) async {
        final FakeProfileRepository repository = FakeProfileRepository(
          initialProfile: PlayerProfile(
            uid: 'uid_existing',
            displayName: 'أبو صقر',
            playerTag: 'MAF482',
            isOnline: true,
            createdAt: DateTime.utc(2026, 11, 30),
          ),
        );
        final ProfileCubit profileCubit = ProfileCubit(repository: repository);
        addTearDown(() async {
          await profileCubit.close();
          await repository.dispose();
        });
        await profileCubit.initializeProfile();

        await tester.pumpWidget(
          BlocProvider<ProfileCubit>.value(
            value: profileCubit,
            child: MaterialApp(
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) {
                    return BlocSelector<ProfileCubit, ProfileState,
                        PlayerProfile?>(
                      selector: (ProfileState state) => state.profile,
                      builder: (BuildContext context, PlayerProfile? profile) {
                        final String displayName =
                            profile?.displayName ?? 'لاعب جديد';
                        final String playerTag = profile?.playerTag ?? 'MAF000';
                        return Column(
                          children: [
                            Text(displayName),
                            Text('#$playerTag'),
                            IconButton(
                              onPressed: () => EditDisplayNameSheet.show(
                                context,
                                initialName: displayName,
                              ),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('أبو صقر'), findsOneWidget);
        expect(find.text('#MAF482'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('حذف حسابي وبياناتي نهائياً'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف حسابي وبياناتي نهائياً'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'هل أنت متأكد من حذف حسابك وجميع بياناتك نهائياً؟ لا يمكن التراجع عن هذا الإجراء',
          ),
          findsOneWidget,
        );
        expect(find.text('تأكيد الحذف'), findsOneWidget);

        await tester.tap(find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('إلغاء'),
        ));
        await tester.pumpAndSettle();

        expect(repository.deleteCallCount, 0);
        expect(find.byType(EditDisplayNameSheet), findsOneWidget);

        await tester.tap(find.text('حذف حسابي وبياناتي نهائياً'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('تأكيد الحذف'));
        await tester.pumpAndSettle();

        expect(repository.deleteCallCount, 1);
        expect(find.byType(EditDisplayNameSheet), findsNothing);
        expect(find.text('تم حذف حسابك وبياناتك بنجاح'), findsOneWidget);
        expect(find.text('لاعب جديد'), findsOneWidget);
        expect(find.text('#MAF901'), findsOneWidget);
        expect(profileCubit.state, isA<ProfileLoaded>());
        expect(profileCubit.state.profile!.uid, 'uid_fresh_1');
      },
    );

    testWidgets(
      'privacy policy button opens PrivacyPolicySheet displaying Arabic disclosures and version 2.0.0+2',
      (WidgetTester tester) async {
        final FakeProfileRepository repository = FakeProfileRepository();
        final ProfileCubit profileCubit = ProfileCubit(repository: repository);
        addTearDown(() async {
          await profileCubit.close();
          await repository.dispose();
        });
        await profileCubit.initializeProfile();

        await tester.pumpWidget(
          BlocProvider<ProfileCubit>.value(
            value: profileCubit,
            child: MaterialApp(
              theme: AppTheme.theme,
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) {
                    return IconButton(
                      onPressed: () => EditDisplayNameSheet.show(
                        context,
                        initialName: 'لاعب جديد',
                      ),
                      icon: const Icon(Icons.edit_outlined),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();

        final Finder privacyButton =
            find.text('سياسة الخصوصية وشروط الاستخدام');
        await tester.ensureVisible(privacyButton);
        await tester.pumpAndSettle();
        expect(privacyButton, findsOneWidget);

        await tester.tap(privacyButton);
        await tester.pumpAndSettle();

        expect(find.byType(PrivacyPolicySheet), findsOneWidget);
        expect(find.text('v2.0.0+2'), findsOneWidget);
        expect(find.text('البيانات التي نجمعها'), findsOneWidget);
        expect(find.text('إذن الكاميرا (مسح رمز QR)'), findsOneWidget);
        expect(find.text('إذن الميكروفون (صوت الليدر المحلي)'), findsOneWidget);
        expect(find.text('الخدمات الخارجية وعدم التتبع'), findsOneWidget);

        final Finder closeButton = find.text('فهمت، إغلاق');
        await tester.ensureVisible(closeButton);
        await tester.pumpAndSettle();
        await tester.tap(closeButton);
        await tester.pumpAndSettle();

        expect(find.byType(PrivacyPolicySheet), findsNothing);
        expect(find.byType(EditDisplayNameSheet), findsOneWidget);
      },
    );
  });
}
