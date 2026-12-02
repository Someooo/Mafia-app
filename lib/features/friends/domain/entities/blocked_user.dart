class BlockedUser {
  const BlockedUser({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.blockedAt,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final DateTime blockedAt;

  BlockedUser copyWith({
    String? uid,
    String? displayName,
    String? playerTag,
    DateTime? blockedAt,
  }) {
    return BlockedUser(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      playerTag: playerTag ?? this.playerTag,
      blockedAt: blockedAt ?? this.blockedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is BlockedUser &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.playerTag == playerTag &&
        other.blockedAt == blockedAt;
  }

  @override
  int get hashCode => Object.hash(uid, displayName, playerTag, blockedAt);
}
