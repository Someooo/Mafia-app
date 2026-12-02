import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/blocked_user.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';

enum FriendSearchStatus {
  idle,
  searching,
  found,
  notFound,
  sendingRequest,
  requestSent,
  error,
}

class FriendsState {
  const FriendsState({
    this.friends = const <FriendEntry>[],
    this.incomingRequests = const <FriendRequest>[],
    this.blockedUids = const <String>{},
    this.blockedUsers = const <BlockedUser>[],
    this.searchStatus = FriendSearchStatus.idle,
    this.searchResults = const <PlayerProfile>[],
    this.sendingRequestUids = const <String>{},
    this.sentRequestUids = const <String>{},
    this.actionMessage,
    this.errorMessage,
    this.isProcessingAction = false,
  });

  final List<FriendEntry> friends;
  final List<FriendRequest> incomingRequests;
  final Set<String> blockedUids;
  final List<BlockedUser> blockedUsers;
  final FriendSearchStatus searchStatus;
  final List<PlayerProfile> searchResults;
  final Set<String> sendingRequestUids;
  final Set<String> sentRequestUids;
  final String? actionMessage;
  final String? errorMessage;
  final bool isProcessingAction;

  int get incomingRequestsCount => incomingRequests.length;
  int get friendsCount => friends.length;
  int get blockedCount => blockedUsers.length;

  bool get isSearching => searchStatus == FriendSearchStatus.searching;
  bool get isSendingRequest => sendingRequestUids.isNotEmpty;

  bool isFriend(String uid) =>
      friends.any((FriendEntry entry) => entry.uid == uid);

  bool isBlocked(String uid) => blockedUids.contains(uid);

  bool isSendingRequestTo(String uid) => sendingRequestUids.contains(uid);

  bool hasSentRequestTo(String uid) => sentRequestUids.contains(uid);

  static const Object _unset = Object();

  FriendsState copyWith({
    List<FriendEntry>? friends,
    List<FriendRequest>? incomingRequests,
    Set<String>? blockedUids,
    List<BlockedUser>? blockedUsers,
    FriendSearchStatus? searchStatus,
    List<PlayerProfile>? searchResults,
    Set<String>? sendingRequestUids,
    Set<String>? sentRequestUids,
    Object? actionMessage = _unset,
    Object? errorMessage = _unset,
    bool? isProcessingAction,
  }) {
    return FriendsState(
      friends: friends ?? this.friends,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      blockedUids: blockedUids ?? this.blockedUids,
      blockedUsers: blockedUsers ?? this.blockedUsers,
      searchStatus: searchStatus ?? this.searchStatus,
      searchResults: searchResults ?? this.searchResults,
      sendingRequestUids: sendingRequestUids ?? this.sendingRequestUids,
      sentRequestUids: sentRequestUids ?? this.sentRequestUids,
      actionMessage: identical(actionMessage, _unset)
          ? this.actionMessage
          : actionMessage as String?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      isProcessingAction: isProcessingAction ?? this.isProcessingAction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! FriendsState) {
      return false;
    }
    if (other.searchStatus != searchStatus ||
        other.actionMessage != actionMessage ||
        other.errorMessage != errorMessage ||
        other.isProcessingAction != isProcessingAction ||
        other.friends.length != friends.length ||
        other.incomingRequests.length != incomingRequests.length ||
        other.blockedUids.length != blockedUids.length ||
        other.blockedUsers.length != blockedUsers.length ||
        other.searchResults.length != searchResults.length ||
        other.sendingRequestUids.length != sendingRequestUids.length ||
        other.sentRequestUids.length != sentRequestUids.length) {
      return false;
    }
    for (int i = 0; i < friends.length; i++) {
      if (other.friends[i] != friends[i]) {
        return false;
      }
    }
    for (int i = 0; i < incomingRequests.length; i++) {
      if (other.incomingRequests[i] != incomingRequests[i]) {
        return false;
      }
    }
    for (final String uid in blockedUids) {
      if (!other.blockedUids.contains(uid)) {
        return false;
      }
    }
    for (int i = 0; i < blockedUsers.length; i++) {
      if (other.blockedUsers[i] != blockedUsers[i]) {
        return false;
      }
    }
    for (int i = 0; i < searchResults.length; i++) {
      if (other.searchResults[i] != searchResults[i]) {
        return false;
      }
    }
    for (final String uid in sendingRequestUids) {
      if (!other.sendingRequestUids.contains(uid)) {
        return false;
      }
    }
    for (final String uid in sentRequestUids) {
      if (!other.sentRequestUids.contains(uid)) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(friends),
        Object.hashAll(incomingRequests),
        Object.hashAllUnordered(blockedUids),
        Object.hashAll(blockedUsers),
        searchStatus,
        Object.hashAll(searchResults),
        Object.hashAllUnordered(sendingRequestUids),
        Object.hashAllUnordered(sentRequestUids),
        actionMessage,
        errorMessage,
        isProcessingAction,
      );
}
