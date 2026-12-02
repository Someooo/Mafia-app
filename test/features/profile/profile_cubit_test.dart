import 'dart:async';

import 'package:barber_sync/core/di/service_locator.dart';
import 'package:barber_sync/core/theme/app_theme.dart';
import 'package:barber_sync/features/profile/data/models/player_profile_model.dart';
import 'package:barber_sync/features/profile/data/repositories/firebase_profile_repository.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/profile/domain/repositories/profile_repository.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_state.dart';
import 'package:barber_sync/features/profile/presentation/widgets/edit_display_name_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    PlayerProfile? initialProfile,
    this.shouldFail = false,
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
  bool emitStreamOnUpdate;
  Completer<void>? pendingUpdateCompleter;
  final StreamController<PlayerProfile> _controller =
      StreamController<PlayerProfile>.broadcast();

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
  Stream<PlayerProfile> watchCurrentProfile() => _controller.stream;

  Future<void> dispose() async {
    await _controller.close();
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

        final PlayerProfile renamed = profile.copyWith(displayName: 'سامي القائد');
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
      'FirebaseProfileRepository falls back gracefully to local SharedPreferences cache when offline',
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
      },
    );
  });

  group('EditDisplayNameSheet Widget Tests', () {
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
  });
}
