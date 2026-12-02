import '../../../profile/domain/entities/player_profile.dart';
import '../exceptions/friends_exception.dart';

abstract final class PlayerTagValidator {
  static const int minSearchQueryLength = 2;
  static const int maxSearchQueryLength = 20;
  static const int maxSearchResults = 15;

  static final RegExp _tagPattern = RegExp(r'^#?[A-Za-z0-9]{6}$');

  static String normalize(String rawTag) {
    String cleaned = rawTag.trim().toUpperCase();
    while (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1).trim();
    }
    return cleaned;
  }

  static String validateSearchQuery(String rawQuery) {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty || trimmed.length < minSearchQueryLength) {
      throw const FriendsException('أدخل حرفين على الأقل للبحث');
    }
    return trimmed;
  }

  static bool isTagQuery(String trimmedQuery) {
    return trimmedQuery.startsWith('#') || _tagPattern.hasMatch(trimmedQuery);
  }

  static String normalizeNameQuery(String trimmedQuery) {
    return trimmedQuery.trim().toLowerCase();
  }

  static List<PlayerProfile> mergeAndDeduplicateResults({
    required Iterable<PlayerProfile> tagMatches,
    required Iterable<PlayerProfile> nameMatches,
    String? excludeUid,
    Set<String> blockedUids = const <String>{},
    int limit = maxSearchResults,
  }) {
    final String normalizedExclude = excludeUid?.trim() ?? '';
    final Map<String, PlayerProfile> uniqueByUid = <String, PlayerProfile>{};

    void addCandidate(PlayerProfile candidate) {
      if (uniqueByUid.length >= limit) {
        return;
      }
      if (candidate.uid.isEmpty ||
          (normalizedExclude.isNotEmpty &&
              candidate.uid == normalizedExclude) ||
          blockedUids.contains(candidate.uid)) {
        return;
      }
      uniqueByUid.putIfAbsent(candidate.uid, () => candidate);
    }

    for (final PlayerProfile match in tagMatches) {
      addCandidate(match);
    }
    for (final PlayerProfile match in nameMatches) {
      addCandidate(match);
    }

    return List<PlayerProfile>.unmodifiable(uniqueByUid.values);
  }

  static void validateNotSelfRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) {
    final String senderTag = normalize(currentUser.playerTag);
    final String targetTag = normalize(targetPlayer.playerTag);
    if (currentUser.uid == targetPlayer.uid || senderTag == targetTag) {
      throw const FriendsException('لا يمكنك إرسال طلب صداقة لنفسك');
    }
  }
}
