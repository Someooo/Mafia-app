import '../../../profile/domain/entities/player_profile.dart';
import '../exceptions/friends_exception.dart';

abstract final class PlayerTagValidator {
  static String normalize(String rawTag) {
    String cleaned = rawTag.trim().toUpperCase();
    while (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1).trim();
    }
    return cleaned;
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
