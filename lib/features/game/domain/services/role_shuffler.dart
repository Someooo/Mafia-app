import 'dart:math';

import '../entities/game_role.dart';
import '../entities/playable_card.dart';

/// Cryptographically secure role deck builder and shuffler.
abstract final class RoleShuffler {
  static const int minPlayers = 6;
  static const int maxPlayers = 18;

  /// Computes the base Mafia count for a given [playerCount]:
  /// - `6..11` players: strictly `2` Mafia (`mafia_leader` + `silencer_mafia`).
  /// - `12..18` players: `playerCount ~/ 4` (1-Mafia-per-3-Citizens ratio:
  ///   `12..15` -> `3` Mafia; `16..18` -> `4` Mafia).
  static int calculateBaseMafiaCount(int playerCount) {
    final int clamped = playerCount.clamp(minPlayers, maxPlayers);
    if (clamped < 12) {
      return 2;
    }
    return clamped ~/ 4;
  }

  /// Computes how many extra [GameRole.regularMafia] cards are automatically
  /// included in the base deck beyond the 2 mandatory Mafia roles
  /// (`mafia_leader` and `silencer_mafia`).
  static int calculateAutoRegularMafiaCount(int playerCount) {
    final int mandatoryMafiaCount = GameRole.mandatoryRoles
        .where((GameRole role) => role.team == RoleTeam.mafia)
        .length;
    return max(0, calculateBaseMafiaCount(playerCount) - mandatoryMafiaCount);
  }

  /// Builds and shuffles a deck of [PlayableCard]s of length [playerCount].
  ///
  /// Guarantees:
  /// 1. Exactly 4 mandatory roles (`citizens_leader`, `medic`, `mafia_leader`, `silencer_mafia`).
  /// 2. Extra base Mafia slots (`baseMafiaCount - 2`) automatically filled with
  ///    [GameRole.regularMafia] for `12..18` players before applying optional roles.
  /// 3. All active optional roles from [enabledOptionalRoleIds] (up to available slots).
  /// 4. Remaining slots filled with [GameRole.regularCitizen] so total count == [playerCount].
  /// 5. Shuffled using [Random.secure()] via Fisher-Yates algorithm.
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
