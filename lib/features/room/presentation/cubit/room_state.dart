import '../../domain/entities/game_room.dart';

enum RoomStatus {
  initial,
  creating,
  joining,
  inLobby,
  error,
}

class RoomState {
  const RoomState({
    this.status = RoomStatus.initial,
    this.room,
    this.errorMessage,
    this.actionMessage,
  });

  final RoomStatus status;
  final GameRoom? room;
  final String? errorMessage;
  final String? actionMessage;

  bool get isInitial => status == RoomStatus.initial;
  bool get isCreating => status == RoomStatus.creating;
  bool get isJoining => status == RoomStatus.joining;
  bool get isInLobby => status == RoomStatus.inLobby && room != null;
  bool get hasError => status == RoomStatus.error;

  static const Object _unset = Object();

  RoomState copyWith({
    RoomStatus? status,
    Object? room = _unset,
    Object? errorMessage = _unset,
    Object? actionMessage = _unset,
  }) {
    return RoomState(
      status: status ?? this.status,
      room: identical(room, _unset) ? this.room : room as GameRoom?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      actionMessage: identical(actionMessage, _unset)
          ? this.actionMessage
          : actionMessage as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RoomState &&
        other.status == status &&
        other.room == room &&
        other.errorMessage == errorMessage &&
        other.actionMessage == actionMessage;
  }

  @override
  int get hashCode => Object.hash(
        status,
        room,
        errorMessage,
        actionMessage,
      );
}
