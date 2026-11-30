import '../entities/player_profile.dart';

abstract class ProfileRepository {
  Future<PlayerProfile> ensureAuthenticatedProfile();

  Future<PlayerProfile> updateDisplayName(String newName);

  Stream<PlayerProfile> watchCurrentProfile();
}
