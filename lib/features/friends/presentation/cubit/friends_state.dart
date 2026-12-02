import '../../../profile/domain/entities/player_profile.dart';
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
    this.searchStatus = FriendSearchStatus.idle,
    this.searchedPlayer,
    this.actionMessage,
    this.errorMessage,
    this.isProcessingAction = false,
  });

  final List<FriendEntry> friends;
  final List<FriendRequest> incomingRequests;
  final FriendSearchStatus searchStatus;
  final PlayerProfile? searchedPlayer;
  final String? actionMessage;
  final String? errorMessage;
  final bool isProcessingAction;

  int get incomingRequestsCount => incomingRequests.length;
  int get friendsCount => friends.length;

  bool get isSearching => searchStatus == FriendSearchStatus.searching;
  bool get isSendingRequest =>
      searchStatus == FriendSearchStatus.sendingRequest;

  static const Object _unset = Object();

  FriendsState copyWith({
    List<FriendEntry>? friends,
    List<FriendRequest>? incomingRequests,
    FriendSearchStatus? searchStatus,
    Object? searchedPlayer = _unset,
    Object? actionMessage = _unset,
    Object? errorMessage = _unset,
    bool? isProcessingAction,
  }) {
    return FriendsState(
      friends: friends ?? this.friends,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      searchStatus: searchStatus ?? this.searchStatus,
      searchedPlayer: identical(searchedPlayer, _unset)
          ? this.searchedPlayer
          : searchedPlayer as PlayerProfile?,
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
        other.searchedPlayer != searchedPlayer ||
        other.actionMessage != actionMessage ||
        other.errorMessage != errorMessage ||
        other.isProcessingAction != isProcessingAction ||
        other.friends.length != friends.length ||
        other.incomingRequests.length != incomingRequests.length) {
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
    return true;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(friends),
        Object.hashAll(incomingRequests),
        searchStatus,
        searchedPlayer,
        actionMessage,
        errorMessage,
        isProcessingAction,
      );
}
