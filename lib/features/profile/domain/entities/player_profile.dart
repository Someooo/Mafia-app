class PlayerProfile {
  const PlayerProfile({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.isOnline,
    required this.createdAt,
  });

  static const int minDisplayNameLength = 2;
  static const int maxDisplayNameLength = 20;

  final String uid;
  final String displayName;
  final String playerTag;
  final bool isOnline;
  final DateTime createdAt;

  String get displayNameLower => normalizeDisplayNameLower(displayName);

  static String normalizeDisplayNameLower(String rawName) {
    return rawName.trim().toLowerCase();
  }

  static String? validateDisplayNameError(String rawName) {
    final String trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'يرجى إدخال اسم اللاعب';
    }
    if (trimmed.length < minDisplayNameLength) {
      return 'الاسم يجب أن لا يقل عن حرفين';
    }
    if (trimmed.length > maxDisplayNameLength) {
      return 'الاسم يجب ألا يتجاوز 20 حرفاً';
    }
    return null;
  }

  static bool isValidDisplayName(String rawName) {
    return validateDisplayNameError(rawName) == null;
  }

  static String validateAndNormalizeDisplayName(String rawName) {
    final String trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Display name cannot be empty.');
    }
    if (trimmed.length < minDisplayNameLength) {
      throw ArgumentError(
        'Display name must be at least $minDisplayNameLength characters.',
      );
    }
    if (trimmed.length > maxDisplayNameLength) {
      throw ArgumentError(
        'Display name cannot exceed $maxDisplayNameLength characters.',
      );
    }
    return trimmed;
  }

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
