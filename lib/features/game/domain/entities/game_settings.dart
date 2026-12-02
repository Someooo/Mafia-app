import '../services/role_shuffler.dart';

class GameSettings {
  const GameSettings({
    this.playerCount = RoleShuffler.minPlayers,
    this.enabledOptionalRoleIds = const <String>{},
  });

  final int playerCount;
  final Set<String> enabledOptionalRoleIds;

  GameSettings copyWith({
    int? playerCount,
    Set<String>? enabledOptionalRoleIds,
  }) {
    return GameSettings(
      playerCount: playerCount ?? this.playerCount,
      enabledOptionalRoleIds:
          enabledOptionalRoleIds ?? this.enabledOptionalRoleIds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! GameSettings) {
      return false;
    }
    if (other.playerCount != playerCount ||
        other.enabledOptionalRoleIds.length != enabledOptionalRoleIds.length) {
      return false;
    }
    return other.enabledOptionalRoleIds.containsAll(enabledOptionalRoleIds);
  }

  @override
  int get hashCode => Object.hash(
        playerCount,
        Object.hashAllUnordered(enabledOptionalRoleIds),
      );
}
