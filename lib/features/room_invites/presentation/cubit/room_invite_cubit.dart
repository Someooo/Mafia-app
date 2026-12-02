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
  String? _watchedSentKey;

  void startListening(String receiverUid) {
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
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            errorMessage: error is RoomInviteException
                ? error.message
                : 'تعذر استقبال دعوات الغرف حالياً',
          ),
        );
      },
    );
  }

  void startWatchingIncomingInvites(String receiverUid) {
    startListening(receiverUid);
  }

  void startWatchingRoomSentInvites({
    required String roomId,
    required String senderUid,
  }) {
    final String trimmedRoomId = roomId.trim();
    final String trimmedSenderUid = senderUid.trim();
    final String key = '${trimmedRoomId}_$trimmedSenderUid';
    if (isClosed ||
        trimmedRoomId.isEmpty ||
        trimmedSenderUid.isEmpty ||
        _watchedSentKey == key) {
      return;
    }
    _watchedSentKey = key;

    _sentSubscription?.cancel();
    _sentSubscription = _repository
        .watchSentPendingInviteUids(
      roomId: trimmedRoomId,
      senderUid: trimmedSenderUid,
    )
        .listen(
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
      onError: (Object error) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            errorMessage: error is RoomInviteException
                ? error.message
                : 'تعذر مزامنة الدعوات المرسلة',
          ),
        );
      },
    );
  }

  void stopWatchingRoomSentInvites() {
    _watchedSentKey = null;
    _sentSubscription?.cancel();
    _sentSubscription = null;
    if (!isClosed) {
      emit(
        state.copyWith(
          invitedFriendUids: const <String>{},
          sendingFriendUid: null,
          actionMessage: null,
          errorMessage: null,
        ),
      );
    }
  }

  Future<void> stopListening() async {
    _watchedReceiverUid = null;
    _watchedSentKey = null;
    final StreamSubscription<List<RoomInvite>>? incomingSub =
        _incomingSubscription;
    final StreamSubscription<Set<String>>? sentSub = _sentSubscription;
    _incomingSubscription = null;
    _sentSubscription = null;

    await Future.wait(<Future<void>>[
      if (incomingSub != null) incomingSub.cancel(),
      if (sentSub != null) sentSub.cancel(),
    ]);
  }

  Future<void> reset() async {
    await stopListening();
    if (!isClosed) {
      emit(const RoomInviteState());
    }
  }

  void clearFeedback() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        actionMessage: null,
        errorMessage: null,
      ),
    );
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
        sendingFriendUid: friend.uid,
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
          sendingFriendUid: null,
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
          sendingFriendUid: null,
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
          sendingFriendUid: null,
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

      final GameRoom? joinedRoom = await roomCubit.joinRoomById(
        roomId: invite.roomId,
        player: currentProfile,
      );

      if (isClosed) {
        return joinedRoom;
      }

      emit(
        state.copyWith(
          isResponding: false,
          incomingInvites: List<RoomInvite>.unmodifiable(remaining),
          errorMessage: joinedRoom == null
              ? (roomCubit.state.errorMessage ?? 'تعذر الانضمام إلى الغرفة')
              : null,
        ),
      );

      return joinedRoom;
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

    final List<RoomInvite> remaining = state.incomingInvites
        .where((RoomInvite item) => item.inviteId != inviteId)
        .toList(growable: false);

    emit(
      state.copyWith(
        isResponding: true,
        incomingInvites: List<RoomInvite>.unmodifiable(remaining),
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
      emit(
        state.copyWith(
          isResponding: false,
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
          errorMessage: 'تعذر رفض الدعوة',
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await stopListening();
    return super.close();
  }
}
