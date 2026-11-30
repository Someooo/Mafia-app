enum FriendRequestStatus {
  pending('pending'),
  accepted('accepted'),
  declined('declined');

  const FriendRequestStatus(this.value);

  final String value;

  static FriendRequestStatus fromString(String raw) {
    for (final FriendRequestStatus item in FriendRequestStatus.values) {
      if (item.value == raw) {
        return item;
      }
    }
    return FriendRequestStatus.pending;
  }
}

class FriendRequest {
  const FriendRequest({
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

  FriendRequest copyWith({
    String? requestId,
    String? senderUid,
    String? senderName,
    String? senderTag,
    String? receiverUid,
    FriendRequestStatus? status,
    DateTime? createdAt,
  }) {
    return FriendRequest(
      requestId: requestId ?? this.requestId,
      senderUid: senderUid ?? this.senderUid,
      senderName: senderName ?? this.senderName,
      senderTag: senderTag ?? this.senderTag,
      receiverUid: receiverUid ?? this.receiverUid,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FriendRequest &&
        other.requestId == requestId &&
        other.senderUid == senderUid &&
        other.senderName == senderName &&
        other.senderTag == senderTag &&
        other.receiverUid == receiverUid &&
        other.status == status &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        requestId,
        senderUid,
        senderName,
        senderTag,
        receiverUid,
        status,
        createdAt,
      );
}
