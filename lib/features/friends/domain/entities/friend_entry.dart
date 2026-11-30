class FriendEntry {
  const FriendEntry({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.isOnline,
    required this.addedAt,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final bool isOnline;
  final DateTime addedAt;

  FriendEntry copyWith({
    String? uid,
    String? displayName,
    String? playerTag,
    bool? isOnline,
    DateTime? addedAt,
  }) {
    return FriendEntry(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      playerTag: playerTag ?? this.playerTag,
      isOnline: isOnline ?? this.isOnline,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FriendEntry &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.playerTag == playerTag &&
        other.isOnline == isOnline &&
        other.addedAt == addedAt;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        displayName,
        playerTag,
        isOnline,
        addedAt,
      );
}
