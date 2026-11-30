import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../data/repositories/firebase_room_repository.dart';
import '../../domain/entities/game_room.dart';
import '../../domain/exceptions/room_exception.dart';
import '../../domain/repositories/room_repository.dart';
import 'room_state.dart';

class RoomCubit extends Cubit<RoomState> {
  RoomCubit({
    required RoomRepository repository,
  })  : _repository = repository,
        super(const RoomState());

  final RoomRepository _repository;
  StreamSubscription<GameRoom?>? _roomSubscription;

  void _listenToRoom(String roomId) {
    _roomSubscription?.cancel();
    _roomSubscription = _repository.watchRoom(roomId).listen(
      (GameRoom? updatedRoom) {
        if (isClosed) {
          return;
        }
        if (updatedRoom == null) {
          emit(
            const RoomState(
              status: RoomStatus.initial,
              actionMessage: 'تم إغلاق الغرفة من قِبل الهوست',
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: RoomStatus.inLobby,
            room: updatedRoom,
            errorMessage: null,
          ),
        );
      },
      onError: (_) {},
    );
  }

  Future<GameRoom?> createRoom({
    required PlayerProfile host,
  }) async {
    if (isClosed) {
      return null;
    }
    emit(
      state.copyWith(
        status: RoomStatus.creating,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      final GameRoom created = await _repository.createRoom(host: host);
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.inLobby,
          room: created,
          errorMessage: null,
        ),
      );
      _listenToRoom(created.roomId);
      return created;
    } on RoomException catch (e) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: e.message,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'تعذر إنشاء الغرفة حالياً',
        ),
      );
      return null;
    }
  }

  Future<GameRoom?> joinByCode({
    required String roomCode,
    required PlayerProfile player,
  }) async {
    if (isClosed) {
      return null;
    }
    final String normalized = FirebaseRoomRepository.normalizeCode(roomCode);
    if (normalized.isEmpty) {
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'يرجى إدخال كود الغرفة المكون من 6 أحرف',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        status: RoomStatus.joining,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      final GameRoom joined = await _repository.joinRoomByCode(
        roomCode: normalized,
        player: player,
      );
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.inLobby,
          room: joined,
          errorMessage: null,
        ),
      );
      _listenToRoom(joined.roomId);
      return joined;
    } on RoomException catch (e) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: e.message,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'تعذر الانضمام إلى الغرفة',
        ),
      );
      return null;
    }
  }

  Future<GameRoom?> joinByQrPayload({
    required String qrPayload,
    required PlayerProfile player,
  }) async {
    if (isClosed) {
      return null;
    }
    final String? parsedRoomId = GameRoom.parseRoomIdFromQrPayload(qrPayload);
    if (parsedRoomId == null) {
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'رمز QR غير صالح لغرفة مافيا',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        status: RoomStatus.joining,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    return joinRoomById(
      roomId: parsedRoomId,
      player: player,
    );
  }

  Future<GameRoom?> joinRoomById({
    required String roomId,
    required PlayerProfile player,
  }) async {
    if (isClosed) {
      return null;
    }
    final String trimmedId = roomId.trim();
    if (trimmedId.isEmpty) {
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'معرف الغرفة غير صالح',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        status: RoomStatus.joining,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      final GameRoom joined = await _repository.joinRoomById(
        roomId: trimmedId,
        player: player,
      );
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.inLobby,
          room: joined,
          errorMessage: null,
        ),
      );
      _listenToRoom(joined.roomId);
      return joined;
    } on RoomException catch (e) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: e.message,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          status: RoomStatus.error,
          errorMessage: 'تعذر الانضمام إلى الغرفة',
        ),
      );
      return null;
    }
  }

  Future<void> leaveCurrentRoom({
    required String uid,
  }) async {
    final String? activeRoomId = state.room?.roomId;
    await _roomSubscription?.cancel();
    _roomSubscription = null;

    if (activeRoomId != null && activeRoomId.isNotEmpty) {
      try {
        await _repository.leaveRoom(
          roomId: activeRoomId,
          uid: uid,
        );
      } catch (_) {}
    }

    if (!isClosed) {
      emit(const RoomState());
    }
  }

  @override
  Future<void> close() async {
    await _roomSubscription?.cancel();
    return super.close();
  }
}
