import 'room_participant.dart';

enum GameRoomStatus {
  waiting('waiting'),
  playing('playing'),
  finished('finished');

  const GameRoomStatus(this.value);

  final String value;

  static GameRoomStatus fromString(String raw) {
    for (final GameRoomStatus item in GameRoomStatus.values) {
      if (item.value == raw) {
        return item;
      }
    }
    return GameRoomStatus.waiting;
  }
}

class GameRoom {
  const GameRoom({
    required this.roomId,
    required this.roomCode,
    required this.hostUid,
    required this.status,
    this.maxPlayers = 18,
    this.participants = const <RoomParticipant>[],
    required this.createdAt,
  });

  static const String qrPayloadPrefix = 'mafia_room:';
  static const int minPlayersToStart = 6;

  final String roomId;
  final String roomCode;
  final String hostUid;
  final GameRoomStatus status;
  final int maxPlayers;
  final List<RoomParticipant> participants;
  final DateTime createdAt;

  String get qrPayload => '$qrPayloadPrefix$roomId';

  bool get isWaiting => status == GameRoomStatus.waiting;

  bool get canStartGame =>
      participants.length >= minPlayersToStart &&
      participants.length <= maxPlayers;

  static String? parseRoomIdFromQrPayload(String rawPayload) {
    final String trimmed = rawPayload.trim();
    if (!trimmed.startsWith(qrPayloadPrefix)) {
      return null;
    }
    final String extracted = trimmed.substring(qrPayloadPrefix.length).trim();
    if (extracted.isEmpty) {
      return null;
    }
    return extracted;
  }

  GameRoom copyWith({
    String? roomId,
    String? roomCode,
    String? hostUid,
    GameRoomStatus? status,
    int? maxPlayers,
    List<RoomParticipant>? participants,
    DateTime? createdAt,
  }) {
    return GameRoom(
      roomId: roomId ?? this.roomId,
      roomCode: roomCode ?? this.roomCode,
      hostUid: hostUid ?? this.hostUid,
      status: status ?? this.status,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      participants: participants ?? this.participants,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! GameRoom) {
      return false;
    }
    if (other.roomId != roomId ||
        other.roomCode != roomCode ||
        other.hostUid != hostUid ||
        other.status != status ||
        other.maxPlayers != maxPlayers ||
        other.createdAt != createdAt ||
        other.participants.length != participants.length) {
      return false;
    }
    for (int i = 0; i < participants.length; i++) {
      if (other.participants[i] != participants[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        roomId,
        roomCode,
        hostUid,
        status,
        maxPlayers,
        Object.hashAll(participants),
        createdAt,
      );
}
