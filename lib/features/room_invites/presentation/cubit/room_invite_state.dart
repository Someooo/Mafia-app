import '../../domain/entities/room_invite.dart';

class RoomInviteState {
  const RoomInviteState({
    this.incomingInvites = const <RoomInvite>[],
    this.invitedFriendUids = const <String>{},
    this.isSending = false,
    this.isResponding = false,
    this.actionMessage,
    this.errorMessage,
  });

  final List<RoomInvite> incomingInvites;
  final Set<String> invitedFriendUids;
  final bool isSending;
  final bool isResponding;
  final String? actionMessage;
  final String? errorMessage;

  RoomInvite? get activeTopInvite =>
      incomingInvites.isNotEmpty ? incomingInvites.first : null;

  static const Object _unset = Object();

  RoomInviteState copyWith({
    List<RoomInvite>? incomingInvites,
    Set<String>? invitedFriendUids,
    bool? isSending,
    bool? isResponding,
    Object? actionMessage = _unset,
    Object? errorMessage = _unset,
  }) {
    return RoomInviteState(
      incomingInvites: incomingInvites ?? this.incomingInvites,
      invitedFriendUids: invitedFriendUids ?? this.invitedFriendUids,
      isSending: isSending ?? this.isSending,
      isResponding: isResponding ?? this.isResponding,
      actionMessage: identical(actionMessage, _unset)
          ? this.actionMessage
          : actionMessage as String?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
