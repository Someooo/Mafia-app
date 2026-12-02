import '../../domain/entities/game_role.dart';
import '../../domain/entities/playable_card.dart';
import '../../domain/services/role_shuffler.dart';

class GameState {
  const GameState({
    this.playerCount = RoleShuffler.minPlayers,
    this.enabledOptionalRoleIds = const <String>{},
    this.cards = const <PlayableCard>[],
    this.revealedCardIndex,
    this.showPassPhoneOverlay = false,
    this.currentTurnPlayerNumber = 1,
    this.playerRoles = const <int, GameRole>{},
    this.revealedEliminatedPlayers = const <int>{},
  });

  final int playerCount;
  final Set<String> enabledOptionalRoleIds;
  final List<PlayableCard> cards;
  final int? revealedCardIndex;
  final bool showPassPhoneOverlay;
  final int currentTurnPlayerNumber;
  final Map<int, GameRole> playerRoles;
  final Set<int> revealedEliminatedPlayers;

  int get mandatoryCount => GameRole.mandatoryRoles.length;

  int get baseMafiaCount => RoleShuffler.calculateBaseMafiaCount(playerCount);

  int get autoRegularMafiaCount =>
      RoleShuffler.calculateAutoRegularMafiaCount(playerCount);

  int get selectedOptionalCount => enabledOptionalRoleIds.length;

  int get remainingCitizenCount =>
      playerCount -
      mandatoryCount -
      autoRegularMafiaCount -
      selectedOptionalCount;

  bool get canIncrementPlayers => playerCount < RoleShuffler.maxPlayers;

  bool get canDecrementPlayers => playerCount > RoleShuffler.minPlayers;

  bool canToggleOptionalRole(String roleId) {
    if (enabledOptionalRoleIds.contains(roleId)) {
      return true;
    }
    return remainingCitizenCount > 0;
  }

  int get totalMafiaCount {
    if (playerRoles.isNotEmpty) {
      return playerRoles.values
          .where((GameRole role) => role.team == RoleTeam.mafia)
          .length;
    }
    int count = baseMafiaCount;
    for (final GameRole role in GameRole.optionalRoles) {
      if (enabledOptionalRoleIds.contains(role.id) &&
          role.team == RoleTeam.mafia) {
        count++;
      }
    }
    return count;
  }

  int get totalCitizensCount {
    if (playerRoles.isNotEmpty) {
      return playerRoles.values
          .where((GameRole role) => role.team == RoleTeam.citizens)
          .length;
    }
    return playerCount - totalMafiaCount;
  }

  int get totalCitizensTeamCount => totalCitizensCount;

  int get eliminatedMafiaCount {
    int count = 0;
    for (final int playerNum in revealedEliminatedPlayers) {
      final GameRole? role = playerRoles[playerNum];
      if (role != null && role.team == RoleTeam.mafia) {
        count++;
      }
    }
    return count;
  }

  int get eliminatedCitizensCount {
    int count = 0;
    for (final int playerNum in revealedEliminatedPlayers) {
      final GameRole? role = playerRoles[playerNum];
      if (role != null && role.team == RoleTeam.citizens) {
        count++;
      }
    }
    return count;
  }

  int get aliveMafiaCount => totalMafiaCount - eliminatedMafiaCount;

  int get aliveCitizensCount => totalCitizensCount - eliminatedCitizensCount;

  bool get isCitizensVictory =>
      revealedEliminatedPlayers.isNotEmpty && aliveMafiaCount == 0;

  bool get isMafiaVictory =>
      revealedEliminatedPlayers.isNotEmpty &&
      aliveMafiaCount > 0 &&
      aliveMafiaCount >= aliveCitizensCount;

  int get totalCards => cards.length;

  int get claimedCardsCount =>
      cards.where((PlayableCard card) => card.isClaimed).length;

  int get remainingCardsCount =>
      cards.where((PlayableCard card) => !card.isClaimed).length;

  bool get hasRevealedCard => revealedCardIndex != null;

  PlayableCard? get revealedCard {
    final int? index = revealedCardIndex;
    if (index == null || index < 0 || index >= cards.length) {
      return null;
    }
    return cards[index];
  }

  int get nextPlayerNumber => currentTurnPlayerNumber;

  bool get isAllCardsClaimed =>
      cards.isNotEmpty && cards.every((PlayableCard card) => card.isClaimed);

  GameRole? getRoleForPlayer(int playerNumber) => playerRoles[playerNumber];

  static const Object _unset = Object();

  GameState copyWith({
    int? playerCount,
    Set<String>? enabledOptionalRoleIds,
    List<PlayableCard>? cards,
    Object? revealedCardIndex = _unset,
    bool? showPassPhoneOverlay,
    int? currentTurnPlayerNumber,
    Map<int, GameRole>? playerRoles,
    Set<int>? revealedEliminatedPlayers,
  }) {
    return GameState(
      playerCount: playerCount ?? this.playerCount,
      enabledOptionalRoleIds:
          enabledOptionalRoleIds ?? this.enabledOptionalRoleIds,
      cards: cards ?? this.cards,
      revealedCardIndex: identical(revealedCardIndex, _unset)
          ? this.revealedCardIndex
          : revealedCardIndex as int?,
      showPassPhoneOverlay: showPassPhoneOverlay ?? this.showPassPhoneOverlay,
      currentTurnPlayerNumber:
          currentTurnPlayerNumber ?? this.currentTurnPlayerNumber,
      playerRoles: playerRoles ?? this.playerRoles,
      revealedEliminatedPlayers:
          revealedEliminatedPlayers ?? this.revealedEliminatedPlayers,
    );
  }
}
