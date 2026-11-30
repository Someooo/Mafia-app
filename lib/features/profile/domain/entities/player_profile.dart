class PlayerProfile {
  const PlayerProfile({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.isOnline,
    required this.createdAt,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final bool isOnline;
  final DateTime createdAt;

  PlayerProfile copyWith({
    String? uid,
    String? displayName,
    String? playerTag,
    bool? isOnline,
    DateTime? createdAt,
  }) {
    return PlayerProfile(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      playerTag: playerTag ?? this.playerTag,
      isOnline: isOnline ?? this.isOnline,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerProfile &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.playerTag == playerTag &&
        other.isOnline == isOnline &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        displayName,
        playerTag,
        isOnline,
        createdAt,
      );
}
