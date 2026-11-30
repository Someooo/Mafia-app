import '../../../game/domain/entities/game_role.dart';

class OnlinePlayerSlot {
  const OnlinePlayerSlot({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.seatNumber,
    required this.isHost,
    this.isEliminated = false,
    this.revealedRole,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final int seatNumber;
  final bool isHost;
  final bool isEliminated;
  final GameRole? revealedRole;

  static const Object _unset = Object();

  OnlinePlayerSlot copyWith({
    String? uid,
    String? displayName,
    String? playerTag,
    int? seatNumber,
    bool? isHost,
    bool? isEliminated,
    Object? revealedRole = _unset,
  }) {
    return OnlinePlayerSlot(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      playerTag: playerTag ?? this.playerTag,
      seatNumber: seatNumber ?? this.seatNumber,
      isHost: isHost ?? this.isHost,
      isEliminated: isEliminated ?? this.isEliminated,
      revealedRole: identical(revealedRole, _unset)
          ? this.revealedRole
          : revealedRole as GameRole?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OnlinePlayerSlot &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.playerTag == playerTag &&
        other.seatNumber == seatNumber &&
        other.isHost == isHost &&
        other.isEliminated == isEliminated &&
        other.revealedRole == revealedRole;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        displayName,
        playerTag,
        seatNumber,
        isHost,
        isEliminated,
        revealedRole,
      );
}
