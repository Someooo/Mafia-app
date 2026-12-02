import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/blocked_user.dart';

class BlockedUserModel {
  const BlockedUserModel({
    required this.uid,
    required this.displayName,
    required this.playerTag,
    required this.blockedAt,
  });

  final String uid;
  final String displayName;
  final String playerTag;
  final DateTime blockedAt;

  factory BlockedUserModel.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final String rawName = (data['displayName'] as String?)?.trim() ?? '';
    final String rawTag =
        (data['playerTag'] as String?)?.trim().toUpperCase() ?? '';
    return BlockedUserModel(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : docId,
      displayName: rawName.isNotEmpty ? rawName : 'لاعب',
      playerTag: rawTag.isNotEmpty ? rawTag : 'MAF000',
      blockedAt: _parseTimestamp(data['blockedAt']),
    );
  }

  static Map<String, dynamic> toCreateFirestore({
    required String uid,
    required String displayName,
    required String playerTag,
  }) {
    return <String, dynamic>{
      'uid': uid.trim(),
      'displayName': displayName.trim().isNotEmpty ? displayName.trim() : 'لاعب',
      'playerTag': playerTag.trim().toUpperCase(),
      'blockedAt': FieldValue.serverTimestamp(),
    };
  }

  BlockedUser toEntity() {
    return BlockedUser(
      uid: uid,
      displayName: displayName,
      playerTag: playerTag,
      blockedAt: blockedAt,
    );
  }

  static DateTime _parseTimestamp(Object? raw) {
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
