import '../../domain/entities/game_role.dart';
import '../../domain/entities/playable_card.dart';
import '../../domain/services/role_shuffler.dart';

/// Unified state for lobby setup configuration, sequential player-to-card dealing,
/// post-deal player role verification vault, live faction counters, and win detection.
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

  /// Tracks which player number (1..N) is currently drawing a card.
  final int currentTurnPlayerNumber;

  /// Maps each player number (1..N) to the [GameRole] they claimed.
  final Map<int, GameRole> playerRoles;

  /// Set of player numbers whose roles have been verified in the post-deal vault.
  final Set<int> revealedEliminatedPlayers;

  int get mandatoryCount => GameRole.mandatoryRoles.length;

  /// Base Mafia count according to the Phase 1 V2 scaling rule:
  /// - `6..11` players -> `2` Mafia
  /// - `12..18` players -> `playerCount ~/ 4` (`3` for `12..15`, `4` for `16..18`)
  int get baseMafiaCount => RoleShuffler.calculateBaseMafiaCount(playerCount);

  /// Extra [GameRole.regularMafia] slots automatically added beyond the 2 mandatory Mafia roles.
  int get autoRegularMafiaCount =>
      RoleShuffler.calculateAutoRegularMafiaCount(playerCount);

  int get selectedOptionalCount => enabledOptionalRoleIds.length;

  /// Dynamic count of regular citizens filling the remaining player slots.
  int get remainingCitizenCount =>
      playerCount -
      mandatoryCount -
      autoRegularMafiaCount -
      selectedOptionalCount;

  bool get canIncrementPlayers => playerCount < RoleShuffler.maxPlayers;

  bool get canDecrementPlayers => playerCount > RoleShuffler.minPlayers;

  /// Returns whether an optional role can be toggled on without dropping
  /// [remainingCitizenCount] below 0.
  bool canToggleOptionalRole(String roleId) {
    if (enabledOptionalRoleIds.contains(roleId)) {
      return true;
    }
    return remainingCitizenCount > 0;
  }

  // --- Live Faction Counters ---

  /// Total Mafia cards in `playerRoles` (or configured setup count before cards are claimed).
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

  /// Total Citizens cards in `playerRoles` (or configured setup count before cards are claimed).
  int get totalCitizensCount {
    if (playerRoles.isNotEmpty) {
      return playerRoles.values
          .where((GameRole role) => role.team == RoleTeam.citizens)
          .length;
    }
    return playerCount - totalMafiaCount;
  }

  /// Alias used by SetupScreen for expected citizen faction count.
  int get totalCitizensTeamCount => totalCitizensCount;

  /// Count of player numbers in [revealedEliminatedPlayers] whose role is [RoleTeam.mafia].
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

  /// Count of player numbers in [revealedEliminatedPlayers] whose role is [RoleTeam.citizens].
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

  /// Remaining surviving Mafia players.
  int get aliveMafiaCount => totalMafiaCount - eliminatedMafiaCount;

  /// Remaining surviving Citizen players.
  int get aliveCitizensCount => totalCitizensCount - eliminatedCitizensCount;

  // --- Automatic Win-Condition Detection ---

  /// Returns `true` when all Mafia members have been eliminated.
  bool get isCitizensVictory =>
      revealedEliminatedPlayers.isNotEmpty && aliveMafiaCount == 0;

  /// Returns `true` when surviving Mafia reaches parity with or outnumbers surviving Citizens.
  bool get isMafiaVictory =>
      revealedEliminatedPlayers.isNotEmpty &&
      aliveMafiaCount > 0 &&
      aliveMafiaCount >= aliveCitizensCount;

  // --- Card Grid Progress ---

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

  /// Alias for [currentTurnPlayerNumber] for handoff display.
  int get nextPlayerNumber => currentTurnPlayerNumber;

  bool get isAllCardsClaimed =>
      cards.isNotEmpty && cards.every((PlayableCard card) => card.isClaimed);

  /// Looks up the bound [GameRole] for a 1-based [playerNumber].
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
