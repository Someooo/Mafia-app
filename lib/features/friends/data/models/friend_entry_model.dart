import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/friend_entry.dart';

class FriendEntryModel {
  const FriendEntryModel({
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

  factory FriendEntryModel.fromEntity(FriendEntry entity) {
    return FriendEntryModel(
      uid: entity.uid,
      displayName: entity.displayName,
      playerTag: entity.playerTag,
      isOnline: entity.isOnline,
      addedAt: entity.addedAt,
    );
  }

  factory FriendEntryModel.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    return FriendEntryModel(
      uid: (data['uid'] as String?) ?? docId,
      displayName: (data['displayName'] as String?) ?? 'لاعب',
      playerTag: (data['playerTag'] as String?) ?? 'MAF000',
      isOnline: (data['isOnline'] as bool?) ?? false,
      addedAt: _parseTimestamp(data['addedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'displayName': displayName,
      'playerTag': playerTag,
      'isOnline': isOnline,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }

  FriendEntry toEntity() {
    return FriendEntry(
      uid: uid,
      displayName: displayName,
      playerTag: playerTag,
      isOnline: isOnline,
      addedAt: addedAt,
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
