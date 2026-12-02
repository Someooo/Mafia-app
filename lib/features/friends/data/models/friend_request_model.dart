import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/friend_request.dart';

class FriendRequestModel {
  const FriendRequestModel({
    required this.requestId,
    required this.senderUid,
    required this.senderName,
    required this.senderTag,
    required this.receiverUid,
    required this.status,
    required this.createdAt,
  });

  final String requestId;
  final String senderUid;
  final String senderName;
  final String senderTag;
  final String receiverUid;
  final FriendRequestStatus status;
  final DateTime createdAt;

  factory FriendRequestModel.fromEntity(FriendRequest entity) {
    return FriendRequestModel(
      requestId: entity.requestId,
      senderUid: entity.senderUid,
      senderName: entity.senderName,
      senderTag: entity.senderTag,
      receiverUid: entity.receiverUid,
      status: entity.status,
      createdAt: entity.createdAt,
    );
  }

  factory FriendRequestModel.fromFirestore(
    String docId,
    Map<String, dynamic> data, {
    String fallbackReceiverUid = '',
  }) {
    return FriendRequestModel(
      requestId: (data['requestId'] as String?) ?? docId,
      senderUid: (data['senderUid'] as String?) ?? '',
      senderName: (data['senderName'] as String?) ?? 'لاعب',
      senderTag: (data['senderTag'] as String?) ?? 'MAF000',
      receiverUid:
          (data['receiverUid'] as String?) ?? fallbackReceiverUid,
      status: FriendRequestStatus.fromString(
        (data['status'] as String?) ?? FriendRequestStatus.pending.value,
      ),
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'requestId': requestId,
      'senderUid': senderUid,
      'senderName': senderName,
      'senderTag': senderTag,
      'receiverUid': receiverUid,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  FriendRequest toEntity() {
    return FriendRequest(
      requestId: requestId,
      senderUid: senderUid,
      senderName: senderName,
      senderTag: senderTag,
      receiverUid: receiverUid,
      status: status,
      createdAt: createdAt,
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
