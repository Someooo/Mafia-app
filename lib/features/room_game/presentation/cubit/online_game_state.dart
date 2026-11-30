import '../../../game/domain/entities/game_role.dart';
import '../../../game/domain/services/role_shuffler.dart';
import '../../domain/entities/online_game_session.dart';

class OnlineGameState {
  const OnlineGameState({
    this.session,
    this.mySecretRole,
    this.selectedOptionalRoleIds = const <String>{},
    this.isSecretCardRevealed = false,
    this.isProcessing = false,
    this.errorMessage,
    this.actionMessage,
  });

  final OnlineGameSession? session;
  final GameRole? mySecretRole;
  final Set<String> selectedOptionalRoleIds;
  final bool isSecretCardRevealed;
  final bool isProcessing;
  final String? errorMessage;
  final String? actionMessage;

  int get mandatoryCount => GameRole.mandatoryRoles.length;

  int get selectedOptionalCount => selectedOptionalRoleIds.length;

  int baseMafiaCount(int playerCount) =>
      RoleShuffler.calculateBaseMafiaCount(playerCount);

  int autoRegularMafiaCount(int playerCount) =>
      RoleShuffler.calculateAutoRegularMafiaCount(playerCount);

  int remainingCitizenCount(int playerCount) =>
      playerCount -
      mandatoryCount -
      autoRegularMafiaCount(playerCount) -
      selectedOptionalCount;

  int totalMafiaCount(int playerCount) {
    int count = baseMafiaCount(playerCount);
    for (final GameRole role in GameRole.optionalRoles) {
      if (selectedOptionalRoleIds.contains(role.id) &&
          role.team == RoleTeam.mafia) {
        count++;
      }
    }
    return count;
  }

  int totalCitizensCount(int playerCount) =>
      playerCount - totalMafiaCount(playerCount);

  bool canToggleOptionalRole(String roleId, int playerCount) {
    if (selectedOptionalRoleIds.contains(roleId)) {
      return true;
    }
    return remainingCitizenCount(playerCount) > 0;
  }

  List<GameRole> get selectedOptionalRoles {
    final List<GameRole> roles = <GameRole>[];
    for (final GameRole role in GameRole.optionalRoles) {
      if (selectedOptionalRoleIds.contains(role.id)) {
        roles.add(role);
      }
    }
    return List<GameRole>.unmodifiable(roles);
  }

  static const Object _unset = Object();

  OnlineGameState copyWith({
    Object? session = _unset,
    Object? mySecretRole = _unset,
    Set<String>? selectedOptionalRoleIds,
    bool? isSecretCardRevealed,
    bool? isProcessing,
    Object? errorMessage = _unset,
    Object? actionMessage = _unset,
  }) {
    return OnlineGameState(
      session: identical(session, _unset)
          ? this.session
          : session as OnlineGameSession?,
      mySecretRole: identical(mySecretRole, _unset)
          ? this.mySecretRole
          : mySecretRole as GameRole?,
      selectedOptionalRoleIds:
          selectedOptionalRoleIds ?? this.selectedOptionalRoleIds,
      isSecretCardRevealed:
          isSecretCardRevealed ?? this.isSecretCardRevealed,
      isProcessing: isProcessing ?? this.isProcessing,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      actionMessage: identical(actionMessage, _unset)
          ? this.actionMessage
          : actionMessage as String?,
    );
  }
}
