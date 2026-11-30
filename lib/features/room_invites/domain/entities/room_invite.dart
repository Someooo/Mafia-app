enum RoomInviteStatus {
  pending('pending'),
  accepted('accepted'),
  declined('declined'),
  expired('expired');

  const RoomInviteStatus(this.value);

  final String value;

  static RoomInviteStatus fromString(String raw) {
    for (final RoomInviteStatus item in RoomInviteStatus.values) {
      if (item.value == raw) {
        return item;
      }
    }
    return RoomInviteStatus.pending;
  }
}

class RoomInvite {
  const RoomInvite({
    required this.inviteId,
    required this.roomId,
    required this.roomCode,
    required this.senderUid,
    required this.senderName,
    required this.senderTag,
    required this.receiverUid,
    required this.status,
    required this.createdAt,
  });

  final String inviteId;
  final String roomId;
  final String roomCode;
  final String senderUid;
  final String senderName;
  final String senderTag;
  final String receiverUid;
  final RoomInviteStatus status;
  final DateTime createdAt;

  RoomInvite copyWith({
    String? inviteId,
    String? roomId,
    String? roomCode,
    String? senderUid,
    String? senderName,
    String? senderTag,
    String? receiverUid,
    RoomInviteStatus? status,
    DateTime? createdAt,
  }) {
    return RoomInvite(
      inviteId: inviteId ?? this.inviteId,
      roomId: roomId ?? this.roomId,
      roomCode: roomCode ?? this.roomCode,
      senderUid: senderUid ?? this.senderUid,
      senderName: senderName ?? this.senderName,
      senderTag: senderTag ?? this.senderTag,
      receiverUid: receiverUid ?? this.receiverUid,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RoomInvite &&
        other.inviteId == inviteId &&
        other.roomId == roomId &&
        other.roomCode == roomCode &&
        other.senderUid == senderUid &&
        other.senderName == senderName &&
        other.senderTag == senderTag &&
        other.receiverUid == receiverUid &&
        other.status == status &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        inviteId,
        roomId,
        roomCode,
        senderUid,
        senderName,
        senderTag,
        receiverUid,
        status,
        createdAt,
      );
}
