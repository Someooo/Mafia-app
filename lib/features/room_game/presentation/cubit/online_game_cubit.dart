import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../game/domain/entities/game_role.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../domain/entities/online_game_session.dart';
import '../../domain/exceptions/online_game_exception.dart';
import '../../domain/repositories/online_game_repository.dart';
import 'online_game_state.dart';

class OnlineGameCubit extends Cubit<OnlineGameState> {
  OnlineGameCubit({
    required OnlineGameRepository repository,
  })  : _repository = repository,
        super(const OnlineGameState());

  final OnlineGameRepository _repository;
  StreamSubscription<OnlineGameSession?>? _sessionSubscription;
  StreamSubscription<GameRole?>? _secretRoleSubscription;
  String? _watchedRoomId;
  String? _watchedUid;

  void toggleOptionalRole(String roleId, int playerCount) {
    if (isClosed) {
      return;
    }
    final Set<String> updated =
        Set<String>.from(state.selectedOptionalRoleIds);
    if (updated.contains(roleId)) {
      unawaited(HapticFeedback.lightImpact());
      updated.remove(roleId);
      emit(
        state.copyWith(
          selectedOptionalRoleIds: Set<String>.unmodifiable(updated),
        ),
      );
      return;
    }

    if (state.remainingCitizenCount(playerCount) <= 0) {
      return;
    }

    unawaited(HapticFeedback.lightImpact());
    updated.add(roleId);
    emit(
      state.copyWith(
        selectedOptionalRoleIds: Set<String>.unmodifiable(updated),
      ),
    );
  }

  void toggleSecretCardVisibility() {
    if (isClosed) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    emit(
      state.copyWith(
        isSecretCardRevealed: !state.isSecretCardRevealed,
      ),
    );
  }

  void hideSecretCard() {
    if (isClosed || !state.isSecretCardRevealed) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    emit(state.copyWith(isSecretCardRevealed: false));
  }

  void startWatchingGame({
    required String roomId,
    required String currentUid,
  }) {
    final String trimmedRoomId = roomId.trim();
    final String trimmedUid = currentUid.trim();
    if (isClosed || trimmedRoomId.isEmpty || trimmedUid.isEmpty) {
      return;
    }
    if (_watchedRoomId == trimmedRoomId && _watchedUid == trimmedUid) {
      return;
    }

    _watchedRoomId = trimmedRoomId;
    _watchedUid = trimmedUid;

    _sessionSubscription?.cancel();
    _sessionSubscription = _repository.watchSession(trimmedRoomId).listen(
      (OnlineGameSession? updatedSession) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            session: updatedSession,
            errorMessage: null,
          ),
        );
      },
      onError: (_) {},
    );

    _secretRoleSubscription?.cancel();
    _secretRoleSubscription = _repository
        .watchMySecretRole(
          roomId: trimmedRoomId,
          uid: trimmedUid,
        )
        .listen(
      (GameRole? secretRole) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            mySecretRole: secretRole,
          ),
        );
      },
      onError: (_) {},
    );
  }

  void stopWatchingGame() {
    _watchedRoomId = null;
    _watchedUid = null;
    _sessionSubscription?.cancel();
    _sessionSubscription = null;
    _secretRoleSubscription?.cancel();
    _secretRoleSubscription = null;
    if (!isClosed) {
      emit(
        state.copyWith(
          session: null,
          mySecretRole: null,
          isSecretCardRevealed: false,
          errorMessage: null,
          actionMessage: null,
        ),
      );
    }
  }

  Future<bool> startOnlineRound({
    required GameRoom room,
    List<GameRole>? optionalRolesOverride,
  }) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessing: true,
        isSecretCardRevealed: false,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      final List<GameRole> optionalRoles =
          optionalRolesOverride ?? state.selectedOptionalRoles;
      await _repository.startOnlineRound(
        room: room,
        optionalRoles: optionalRoles,
      );
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: null,
        ),
      );
      return true;
    } on OnlineGameException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: 'تعذر بدء الجولة وتوزيع البطاقات',
        ),
      );
      return false;
    }
  }

  Future<bool> advancePhase({
    required String roomId,
    required OnlineGamePhase nextPhase,
  }) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessing: true,
        isSecretCardRevealed: false,
        errorMessage: null,
      ),
    );

    try {
      await _repository.advancePhase(
        roomId: roomId,
        nextPhase: nextPhase.value,
      );
      if (isClosed) {
        return false;
      }
      emit(state.copyWith(isProcessing: false));
      return true;
    } on OnlineGameException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: 'تعذر الانتقال إلى المرحلة التالية',
        ),
      );
      return false;
    }
  }

  Future<bool> eliminateAndRevealPlayer({
    required String roomId,
    required String targetUid,
  }) async {
    if (isClosed) {
      return false;
    }
    unawaited(HapticFeedback.heavyImpact());
    emit(
      state.copyWith(
        isProcessing: true,
        errorMessage: null,
      ),
    );

    try {
      await _repository.eliminateAndRevealPlayer(
        roomId: roomId,
        targetUid: targetUid,
      );
      if (isClosed) {
        return false;
      }
      emit(state.copyWith(isProcessing: false));
      return true;
    } on OnlineGameException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: 'تعذر كشف هوية اللاعب',
        ),
      );
      return false;
    }
  }

  Future<bool> resetRoomForNewRound(String roomId) async {
    if (isClosed) {
      return false;
    }
    unawaited(HapticFeedback.heavyImpact());
    emit(
      state.copyWith(
        isProcessing: true,
        errorMessage: null,
      ),
    );

    try {
      await _repository.resetRoomForNewRound(roomId);
      if (isClosed) {
        return false;
      }
      stopWatchingGame();
      emit(
        state.copyWith(
          isProcessing: false,
          session: null,
          mySecretRole: null,
          isSecretCardRevealed: false,
        ),
      );
      return true;
    } on OnlineGameException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessing: false,
          errorMessage: 'تعذر إعادة تهيئة الغرفة لجولة جديدة',
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _sessionSubscription?.cancel();
    await _secretRoleSubscription?.cancel();
    return super.close();
  }
}
