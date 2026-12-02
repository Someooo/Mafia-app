import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/audio_players_night_audio_player.dart';
import '../../domain/repositories/night_audio_repository.dart';
import 'night_moderator_state.dart';

export '../../data/datasources/audio_players_night_audio_player.dart';
export '../../domain/repositories/night_audio_repository.dart';

class NightModeratorCubit extends Cubit<NightModeratorState> {
  NightModeratorCubit({
    NightAudioPlayer? audioPlayer,
    Duration tickInterval = const Duration(seconds: 1),
  })  : _audioPlayer = audioPlayer ?? AudioPlayersNightAudioPlayer(),
        _tickInterval = tickInterval,
        super(
          const NightModeratorState(
            phase: NightOnePhase.standby,
            remainingSeconds: 0,
            isRunning: false,
            isCompleted: false,
          ),
        );

  final NightAudioPlayer _audioPlayer;
  final Duration _tickInterval;
  Timer? _countdownTimer;

  void startNightSequence() {
    if (isClosed) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    _enterPhase(NightOnePhase.everyoneSleep);
  }

  Future<void> replayCurrentPhaseAudio() async {
    if (isClosed) {
      return;
    }
    final String? audioSource = state.phase.audioAssetSource;
    if (audioSource == null) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    emit(
      state.copyWith(
        audioPlaybackCount: state.audioPlaybackCount + 1,
      ),
    );
    await _audioPlayer.stop();
    await _audioPlayer.playAsset(audioSource);
  }

  Future<void> restartNightModerator() async {
    if (isClosed) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _audioPlayer.stop();
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        phase: NightOnePhase.standby,
        remainingSeconds: 0,
        isRunning: false,
        isCompleted: false,
      ),
    );
  }

  Future<void> skipNightModerator() async {
    if (isClosed) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _audioPlayer.stop();
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        phase: NightOnePhase.completed,
        isRunning: false,
        isCompleted: true,
        remainingSeconds: 0,
      ),
    );
  }

  void _enterPhase(NightOnePhase nextPhase) {
    if (isClosed) {
      return;
    }
    _countdownTimer?.cancel();

    if (nextPhase.isMafiaActive) {
      unawaited(HapticFeedback.heavyImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }

    emit(
      state.copyWith(
        phase: nextPhase,
        remainingSeconds: nextPhase.durationSeconds,
        isRunning: true,
        isCompleted: false,
        audioPlaybackCount: state.audioPlaybackCount + 1,
      ),
    );

    final String? audioSource = nextPhase.audioAssetSource;
    if (audioSource != null) {
      unawaited(_playPhaseCue(audioSource));
    }

    _countdownTimer = Timer.periodic(_tickInterval, (_) {
      _onTick();
    });
  }

  Future<void> _playPhaseCue(String assetSourcePath) async {
    await _audioPlayer.stop();
    await _audioPlayer.playAsset(assetSourcePath);
  }

  void _onTick() {
    if (isClosed || !state.isRunning) {
      return;
    }

    if (state.remainingSeconds > 1) {
      emit(state.copyWith(remainingSeconds: state.remainingSeconds - 1));
      return;
    }

    const List<NightOnePhase> activePhases = NightOnePhase.activePhases;
    final int currentIndex = activePhases.indexOf(state.phase);

    if (currentIndex >= 0 && currentIndex < activePhases.length - 1) {
      _enterPhase(activePhases[currentIndex + 1]);
    } else {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      unawaited(_audioPlayer.stop());
      unawaited(HapticFeedback.heavyImpact());
      emit(
        state.copyWith(
          phase: NightOnePhase.completed,
          remainingSeconds: 0,
          isRunning: false,
          isCompleted: true,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _audioPlayer.dispose();
    return super.close();
  }
}
