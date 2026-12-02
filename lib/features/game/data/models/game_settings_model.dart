import '../../domain/entities/game_role.dart';
import '../../domain/entities/game_settings.dart';
import '../../domain/services/role_shuffler.dart';

class GameSettingsModel {
  const GameSettingsModel({
    required this.playerCount,
    required this.enabledOptionalRoleIds,
  });

  final int playerCount;
  final List<String> enabledOptionalRoleIds;

  factory GameSettingsModel.fromEntity(GameSettings entity) {
    return GameSettingsModel(
      playerCount: entity.playerCount,
      enabledOptionalRoleIds:
          entity.enabledOptionalRoleIds.toList(growable: false),
    );
  }

  factory GameSettingsModel.fromRawStorage({
    required int? rawPlayerCount,
    required List<String>? rawOptionalRoleIds,
  }) {
    final int clampedCount = (rawPlayerCount ?? RoleShuffler.minPlayers)
        .clamp(RoleShuffler.minPlayers, RoleShuffler.maxPlayers);
    final List<String> savedIds = rawOptionalRoleIds ?? const <String>[];
    final Set<String> validOptionalIds =
        GameRole.optionalRoles.map((GameRole role) => role.id).toSet();
    final int maxOptionalAllowed = clampedCount -
        GameRole.mandatoryRoles.length -
        RoleShuffler.calculateAutoRegularMafiaCount(clampedCount);

    final List<String> sanitizedIds = <String>[];
    for (final String id in savedIds) {
      if (validOptionalIds.contains(id) &&
          !sanitizedIds.contains(id) &&
          sanitizedIds.length < maxOptionalAllowed) {
        sanitizedIds.add(id);
      }
    }

    return GameSettingsModel(
      playerCount: clampedCount,
      enabledOptionalRoleIds: List<String>.unmodifiable(sanitizedIds),
    );
  }

  GameSettings toEntity() {
    return GameSettings(
      playerCount: playerCount,
      enabledOptionalRoleIds: Set<String>.unmodifiable(enabledOptionalRoleIds),
    );
  }
}
