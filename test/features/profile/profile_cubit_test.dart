import 'dart:async';

import 'package:barber_sync/features/profile/data/repositories/firebase_profile_repository.dart';
import 'package:barber_sync/features/profile/domain/entities/player_profile.dart';
import 'package:barber_sync/features/profile/domain/repositories/profile_repository.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:barber_sync/features/profile/presentation/cubit/profile_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    PlayerProfile? initialProfile,
    this.shouldFail = false,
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
    if (shouldFail) {
      throw Exception('Failed to update display name');
    }
    final String validated =
        FirebaseProfileRepository.validateAndNormalizeName(newName);
    _profile = _profile.copyWith(displayName: validated);
    _controller.add(_profile);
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

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('PlayerProfile & ProfileCubit Unit Tests', () {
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
      'ProfileCubit initializes profile from repository and transitions through loading to loaded',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository();
        final ProfileCubit cubit = ProfileCubit(repository: repository);

        expect(cubit.state.status, ProfileStatus.initial);
        expect(cubit.state.profile, isNull);

        await cubit.initializeProfile();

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
      'ProfileCubit updates displayName and rejects empty or >20 character names',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository();
        final ProfileCubit cubit = ProfileCubit(repository: repository);
        await cubit.initializeProfile();

        final bool emptyResult = await cubit.updateDisplayName('   ');
        expect(emptyResult, isFalse);
        expect(cubit.state.status, ProfileStatus.error);

        final bool tooLongResult = await cubit.updateDisplayName(
          'اسم طويل جدا يتجاوز الحد المسموح به في اللعبة',
        );
        expect(tooLongResult, isFalse);
        expect(cubit.state.status, ProfileStatus.error);

        final bool validResult = await cubit.updateDisplayName('  أبو صقر  ');
        expect(validResult, isTrue);
        expect(cubit.state.status, ProfileStatus.loaded);
        expect(cubit.state.profile!.displayName, 'أبو صقر');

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
      },
    );
  });
}
