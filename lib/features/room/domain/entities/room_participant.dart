class RoomParticipant {
  const RoomParticipant({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.seatNumber,
    required this.isHost,
    required this.isReady,
    required this.joinedAt,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final int seatNumber;
  final bool isHost;
  final bool isReady;
  final DateTime joinedAt;

  RoomParticipant copyWith({
    String? uid,
    String? displayName,
    String? playerTag,
    int? seatNumber,
    bool? isHost,
    bool? isReady,
    DateTime? joinedAt,
  }) {
    return RoomParticipant(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      playerTag: playerTag ?? this.playerTag,
      seatNumber: seatNumber ?? this.seatNumber,
      isHost: isHost ?? this.isHost,
      isReady: isReady ?? this.isReady,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RoomParticipant &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.playerTag == playerTag &&
        other.seatNumber == seatNumber &&
        other.isHost == isHost &&
        other.isReady == isReady &&
        other.joinedAt == joinedAt;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        displayName,
        playerTag,
        seatNumber,
        isHost,
        isReady,
        joinedAt,
      );
}
