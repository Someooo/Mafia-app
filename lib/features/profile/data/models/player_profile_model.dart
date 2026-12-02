import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/player_profile.dart';

class PlayerProfileModel {
  const PlayerProfileModel({
    required this.uid,
    required this.displayName,
    required this.displayNameLower,
    required this.playerTag,
    required this.isOnline,
    required this.createdAt,
  });

  static const String defaultDisplayName = 'لاعب جديد';

  final String uid;
  final String displayName;
  final String displayNameLower;
  final String playerTag;
  final bool isOnline;
  final DateTime createdAt;

  factory PlayerProfileModel.fromEntity(PlayerProfile entity) {
    final String normalizedName = entity.displayName.trim();
    return PlayerProfileModel(
      uid: entity.uid,
      displayName: normalizedName,
      displayNameLower: PlayerProfile.normalizeDisplayNameLower(normalizedName),
      playerTag: entity.playerTag.trim().toUpperCase(),
      isOnline: entity.isOnline,
      createdAt: entity.createdAt,
    );
  }

  factory PlayerProfileModel.fromFirestore(
    String uid,
    Map<String, dynamic> data, {
    String fallbackTag = 'MAF000',
  }) {
    final String rawName =
        (data['displayName'] as String?)?.trim() ?? defaultDisplayName;
    final String resolvedName =
        PlayerProfile.isValidDisplayName(rawName) ? rawName : defaultDisplayName;
    final String rawLower = (data['displayNameLower'] as String?)?.trim() ?? '';
    final String resolvedLower = rawLower.isNotEmpty
        ? rawLower.toLowerCase()
        : (data['displayName'] as String? ?? resolvedName).trim().toLowerCase();
    final String rawTag =
        (data['playerTag'] as String?)?.trim().toUpperCase() ?? '';
    final String resolvedTag = rawTag.length == 6 ? rawTag : fallbackTag;
    final bool isOnline = (data['isOnline'] as bool?) ?? false;

    return PlayerProfileModel(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : uid,
      displayName: resolvedName,
      displayNameLower: resolvedLower.isNotEmpty
          ? resolvedLower
          : PlayerProfile.normalizeDisplayNameLower(resolvedName),
      playerTag: resolvedTag,
      isOnline: isOnline,
      createdAt: parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'displayName': displayName,
      'displayNameLower': displayNameLower,
      'playerTag': playerTag,
      'isOnline': isOnline,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Map<String, dynamic> toDisplayNameUpdateFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'displayName': displayName,
      'displayNameLower': displayNameLower,
      'playerTag': playerTag,
      'isOnline': isOnline,
    };
  }

  PlayerProfile toEntity() {
    return PlayerProfile(
      uid: uid,
      displayName: displayName,
      playerTag: playerTag,
      isOnline: isOnline,
      createdAt: createdAt,
    );
  }

  static DateTime parseTimestamp(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
