import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/game_settings.dart';
import '../domain/repositories/game_settings_repository.dart';
import 'models/game_settings_model.dart';

class GameSettingsStorage implements GameSettingsRepository {
  const GameSettingsStorage([this._prefs]);

  static const String _playerCountKey = 'obsidian_syndicate_player_count';
  static const String _optionalRolesKey = 'obsidian_syndicate_optional_roles';

  final SharedPreferences? _prefs;

  Future<SharedPreferences> _getInstance() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<GameSettings> loadGameSettings() async {
    final SharedPreferences prefs = await _getInstance();
    final GameSettingsModel model = GameSettingsModel.fromRawStorage(
      rawPlayerCount: prefs.getInt(_playerCountKey),
      rawOptionalRoleIds: prefs.getStringList(_optionalRolesKey),
    );
    return model.toEntity();
  }

  @override
  Future<void> saveGameSettings(GameSettings settings) async {
    final SharedPreferences prefs = await _getInstance();
    final GameSettingsModel model = GameSettingsModel.fromEntity(settings);
    await prefs.setInt(_playerCountKey, model.playerCount);
    await prefs.setStringList(_optionalRolesKey, model.enabledOptionalRoleIds);
  }

  Future<({int playerCount, Set<String> enabledOptionalRoleIds})>
      loadSettings() async {
    final GameSettings settings = await loadGameSettings();
    return (
      playerCount: settings.playerCount,
      enabledOptionalRoleIds: settings.enabledOptionalRoleIds,
    );
  }

  Future<void> saveSettings({
    required int playerCount,
    required Set<String> enabledOptionalRoleIds,
  }) async {
    await saveGameSettings(
      GameSettings(
        playerCount: playerCount,
        enabledOptionalRoleIds: enabledOptionalRoleIds,
      ),
    );
  }
}
