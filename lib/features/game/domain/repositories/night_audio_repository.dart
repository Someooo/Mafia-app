abstract class NightAudioPlayer {
  Future<void> playAsset(String assetSourcePath);

  Future<void> stop();

  Future<void> dispose();
}
