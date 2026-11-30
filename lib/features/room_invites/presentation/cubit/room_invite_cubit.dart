import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../friends/domain/entities/friend_entry.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/presentation/cubit/room_cubit.dart';
import '../../domain/entities/room_invite.dart';
import '../../domain/exceptions/room_invite_exception.dart';
import '../../domain/repositories/room_invite_repository.dart';
import 'room_invite_state.dart';

class RoomInviteCubit extends Cubit<RoomInviteState> {
  RoomInviteCubit({
    required RoomInviteRepository repository,
  })  : _repository = repository,
        super(const RoomInviteState());

  final RoomInviteRepository _repository;
  StreamSubscription<List<RoomInvite>>? _incomingSubscription;
  StreamSubscription<Set<String>>? _sentSubscription;
  String? _watchedReceiverUid;
  String? _watchedRoomId;

  void startWatchingIncomingInvites(String receiverUid) {
    final String trimmed = receiverUid.trim();
    if (isClosed || trimmed.isEmpty || _watchedReceiverUid == trimmed) {
      return;
    }
    _watchedReceiverUid = trimmed;

    _incomingSubscription?.cancel();
    _incomingSubscription =
        _repository.watchIncomingRoomInvites(trimmed).listen(
      (List<RoomInvite> invites) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            incomingInvites: List<RoomInvite>.unmodifiable(invites),
          ),
        );
      },
      onError: (_) {},
    );
  }

  void startWatchingRoomSentInvites(String roomId) {
    final String trimmed = roomId.trim();
    if (isClosed || trimmed.isEmpty || _watchedRoomId == trimmed) {
      return;
    }
    _watchedRoomId = trimmed;

    _sentSubscription?.cancel();
    _sentSubscription = _repository.watchSentPendingInviteUids(trimmed).listen(
      (Set<String> uids) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            invitedFriendUids: Set<String>.unmodifiable(uids),
          ),
        );
      },
      onError: (_) {},
    );
  }

  void stopWatchingRoomSentInvites() {
    _watchedRoomId = null;
    _sentSubscription?.cancel();
    _sentSubscription = null;
    if (!isClosed) {
      emit(state.copyWith(invitedFriendUids: const <String>{}));
    }
  }

  Future<bool> sendInvite({
    required GameRoom room,
    required PlayerProfile sender,
    required FriendEntry friend,
  }) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isSending: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.sendRoomInvite(
        room: room,
        sender: sender,
        friend: friend,
      );
      if (isClosed) {
        return false;
      }
      final Set<String> updatedSent = Set<String>.from(state.invitedFriendUids)
        ..add(friend.uid);
      emit(
        state.copyWith(
          isSending: false,
          invitedFriendUids: Set<String>.unmodifiable(updatedSent),
          actionMessage: 'تم إرسال الدعوة إلى ${friend.displayName}',
          errorMessage: null,
        ),
      );
      return true;
    } on RoomInviteException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isSending: false,
          errorMessage: e.message,
          actionMessage: null,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isSending: false,
          errorMessage: 'تعذر إرسال دعوة الغرفة',
          actionMessage: null,
        ),
      );
      return false;
    }
  }

  Future<GameRoom?> acceptInvite({
    required RoomInvite invite,
    required PlayerProfile currentProfile,
    required RoomCubit roomCubit,
  }) async {
    if (isClosed) {
      return null;
    }
    emit(
      state.copyWith(
        isResponding: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.respondToInvite(
        inviteId: invite.inviteId,
        accept: true,
      );
      if (isClosed) {
        return null;
      }
      final List<RoomInvite> remaining = state.incomingInvites
          .where((RoomInvite item) => item.inviteId != invite.inviteId)
          .toList(growable: false);

      emit(
        state.copyWith(
          isResponding: false,
          incomingInvites: List<RoomInvite>.unmodifiable(remaining),
        ),
      );

      return await roomCubit.joinRoomById(
        roomId: invite.roomId,
        player: currentProfile,
      );
    } on RoomInviteException catch (e) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          isResponding: false,
          errorMessage: e.message,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) {
        return null;
      }
      emit(
        state.copyWith(
          isResponding: false,
          errorMessage: 'تعذر قبول الدعوة والانضمام للغرفة',
        ),
      );
      return null;
    }
  }

  Future<bool> declineInvite(String inviteId) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isResponding: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.respondToInvite(
        inviteId: inviteId,
        accept: false,
      );
      if (isClosed) {
        return false;
      }
      final List<RoomInvite> remaining = state.incomingInvites
          .where((RoomInvite item) => item.inviteId != inviteId)
          .toList(growable: false);

      emit(
        state.copyWith(
          isResponding: false,
          incomingInvites: List<RoomInvite>.unmodifiable(remaining),
        ),
      );
      return true;
    } on RoomInviteException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isResponding: false,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isResponding: false,
          errorMessage: 'تعذر تجاهل الدعوة',
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _incomingSubscription?.cancel();
    await _sentSubscription?.cancel();
    return super.close();
  }
}
