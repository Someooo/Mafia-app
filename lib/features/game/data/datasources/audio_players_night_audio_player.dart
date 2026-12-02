import 'package:audioplayers/audioplayers.dart';

import '../../domain/repositories/night_audio_repository.dart';

class AudioPlayersNightAudioPlayer implements NightAudioPlayer {
  AudioPlayersNightAudioPlayer([AudioPlayer? player]) : _player = player;

  AudioPlayer? _player;

  AudioPlayer _ensurePlayer() {
    return _player ??= AudioPlayer();
  }

  @override
  Future<void> playAsset(String assetSourcePath) async {
    try {
      final AudioPlayer player = _ensurePlayer();
      await player.stop();
      await player.play(AssetSource(assetSourcePath));
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    try {
      await _player?.stop();
      await _player?.dispose();
    } catch (_) {}
  }
}
