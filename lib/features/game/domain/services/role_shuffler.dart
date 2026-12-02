import 'dart:math';

import '../entities/game_role.dart';
import '../entities/playable_card.dart';

abstract final class RoleShuffler {
  static const int minPlayers = 6;
  static const int maxPlayers = 18;

  static int calculateBaseMafiaCount(int playerCount) {
    final int clamped = playerCount.clamp(minPlayers, maxPlayers);
    if (clamped < 12) {
      return 2;
    }
    return clamped ~/ 4;
  }

  static int calculateAutoRegularMafiaCount(int playerCount) {
    final int mandatoryMafiaCount = GameRole.mandatoryRoles
        .where((GameRole role) => role.team == RoleTeam.mafia)
        .length;
    return max(0, calculateBaseMafiaCount(playerCount) - mandatoryMafiaCount);
  }

  static List<PlayableCard> buildShuffledDeck({
    required int playerCount,
    required Set<String> enabledOptionalRoleIds,
  }) {
    final int clampedPlayerCount = playerCount.clamp(minPlayers, maxPlayers);

    final List<GameRole> pool = List<GameRole>.from(GameRole.mandatoryRoles);

    final int autoRegularMafiaCount =
        calculateAutoRegularMafiaCount(clampedPlayerCount);
    for (int i = 0;
        i < autoRegularMafiaCount && pool.length < clampedPlayerCount;
        i++) {
      pool.add(GameRole.regularMafia);
    }

    for (final GameRole optionalRole in GameRole.optionalRoles) {
      if (enabledOptionalRoleIds.contains(optionalRole.id) &&
          pool.length < clampedPlayerCount) {
        pool.add(optionalRole);
      }
    }

    while (pool.length < clampedPlayerCount) {
      pool.add(GameRole.regularCitizen);
    }

    final Random secureRandom = Random.secure();
    for (int i = pool.length - 1; i > 0; i--) {
      final int j = secureRandom.nextInt(i + 1);
      final GameRole temp = pool[i];
      pool[i] = pool[j];
      pool[j] = temp;
    }

    return List<PlayableCard>.generate(
      pool.length,
      (int index) => PlayableCard(
        id: 'card_${index}_${pool[index].id}',
        index: index,
        role: pool[index],
        status: CardRevealStatus.hidden,
      ),
      growable: false,
    );
  }
}
