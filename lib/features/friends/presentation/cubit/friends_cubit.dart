import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../../domain/exceptions/friends_exception.dart';
import '../../domain/repositories/friends_repository.dart';
import 'friends_state.dart';

class FriendsCubit extends Cubit<FriendsState> {
  FriendsCubit({
    required FriendsRepository repository,
  })  : _repository = repository,
        super(const FriendsState());

  final FriendsRepository _repository;
  StreamSubscription<List<FriendEntry>>? _friendsSubscription;
  StreamSubscription<List<FriendRequest>>? _requestsSubscription;
  String? _watchedUid;

  void watchFriends(String currentUid) {
    startWatching(currentUid);
  }

  void startWatching(String currentUid) {
    final String trimmedUid = currentUid.trim();
    if (isClosed || trimmedUid.isEmpty || _watchedUid == trimmedUid) {
      return;
    }
    _watchedUid = trimmedUid;

    _friendsSubscription?.cancel();
    _friendsSubscription = _repository.watchFriends(trimmedUid).listen(
      (List<FriendEntry> updatedFriends) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            friends: List<FriendEntry>.unmodifiable(updatedFriends),
          ),
        );
      },
      onError: (_) {},
    );

    _requestsSubscription?.cancel();
    _requestsSubscription =
        _repository.watchIncomingRequests(trimmedUid).listen(
      (List<FriendRequest> updatedRequests) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            incomingRequests: List<FriendRequest>.unmodifiable(updatedRequests),
          ),
        );
      },
      onError: (_) {},
    );
  }

  void clearSearch() {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        searchStatus: FriendSearchStatus.idle,
        searchResults: const <PlayerProfile>[],
        errorMessage: null,
        actionMessage: null,
      ),
    );
  }

  Future<void> searchPlayers(
    String rawQuery, {
    String? currentUid,
  }) async {
    if (isClosed) {
      return;
    }

    final String trimmed;
    try {
      trimmed = PlayerTagValidator.validateSearchQuery(rawQuery);
    } on FriendsException catch (e) {
      emit(
        state.copyWith(
          searchStatus: FriendSearchStatus.error,
          searchResults: const <PlayerProfile>[],
          errorMessage: e.message,
          actionMessage: null,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        searchStatus: FriendSearchStatus.searching,
        searchResults: const <PlayerProfile>[],
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      final List<PlayerProfile> matches = await _repository.searchPlayers(
        trimmed,
        currentUid: currentUid ?? _watchedUid,
      );
      if (isClosed) {
        return;
      }
      if (matches.isEmpty) {
        emit(
          state.copyWith(
            searchStatus: FriendSearchStatus.notFound,
            searchResults: const <PlayerProfile>[],
            errorMessage: 'لم يتم العثور على لاعبين بهذا الاسم أو الكود',
            actionMessage: null,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          searchStatus: FriendSearchStatus.found,
          searchResults: List<PlayerProfile>.unmodifiable(matches),
          errorMessage: null,
          actionMessage: null,
        ),
      );
    } on FriendsException catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          searchStatus: FriendSearchStatus.error,
          searchResults: const <PlayerProfile>[],
          errorMessage: e.message,
          actionMessage: null,
        ),
      );
    } catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          searchStatus: FriendSearchStatus.error,
          searchResults: const <PlayerProfile>[],
          errorMessage: 'تعذر البحث عن اللاعبين حالياً',
          actionMessage: null,
        ),
      );
    }
  }

  Future<bool> sendFriendRequest({
    required PlayerProfile currentUser,
    required PlayerProfile targetPlayer,
  }) async {
    if (isClosed) {
      return false;
    }

    final Set<String> nextSending = Set<String>.from(state.sendingRequestUids)
      ..add(targetPlayer.uid);

    emit(
      state.copyWith(
        sendingRequestUids: Set<String>.unmodifiable(nextSending),
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      PlayerTagValidator.validateNotSelfRequest(
        currentUser: currentUser,
        targetPlayer: targetPlayer,
      );
      await _repository.sendFriendRequest(
        currentUser: currentUser,
        targetPlayer: targetPlayer,
      );
      if (isClosed) {
        return false;
      }

      final Set<String> remainingSending =
          Set<String>.from(state.sendingRequestUids)..remove(targetPlayer.uid);
      final Set<String> updatedSent = Set<String>.from(state.sentRequestUids)
        ..add(targetPlayer.uid);

      emit(
        state.copyWith(
          sendingRequestUids: Set<String>.unmodifiable(remainingSending),
          sentRequestUids: Set<String>.unmodifiable(updatedSent),
          actionMessage: 'تم إرسال طلب الصداقة إلى ${targetPlayer.displayName}',
          errorMessage: null,
        ),
      );
      return true;
    } on FriendsException catch (e) {
      if (isClosed) {
        return false;
      }
      final Set<String> remainingSending =
          Set<String>.from(state.sendingRequestUids)..remove(targetPlayer.uid);
      emit(
        state.copyWith(
          sendingRequestUids: Set<String>.unmodifiable(remainingSending),
          errorMessage: e.message,
          actionMessage: null,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      final Set<String> remainingSending =
          Set<String>.from(state.sendingRequestUids)..remove(targetPlayer.uid);
      emit(
        state.copyWith(
          sendingRequestUids: Set<String>.unmodifiable(remainingSending),
          errorMessage: 'تعذر إرسال طلب الصداقة',
          actionMessage: null,
        ),
      );
      return false;
    }
  }

  Future<bool> acceptFriendRequest(FriendRequest request) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessingAction: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.acceptFriendRequest(request);
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
          actionMessage: 'تم قبول طلب الصداقة من ${request.senderName}',
          errorMessage: null,
        ),
      );
      return true;
    } on FriendsException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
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
          isProcessingAction: false,
          errorMessage: 'تعذر قبول طلب الصداقة',
        ),
      );
      return false;
    }
  }

  Future<bool> declineFriendRequest(String requestId) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessingAction: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.declineFriendRequest(requestId);
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
          actionMessage: 'تم رفض طلب الصداقة',
          errorMessage: null,
        ),
      );
      return true;
    } on FriendsException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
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
          isProcessingAction: false,
          errorMessage: 'تعذر رفض طلب الصداقة',
        ),
      );
      return false;
    }
  }

  Future<bool> removeFriend({
    required String currentUid,
    required String friendUid,
  }) async {
    if (isClosed) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessingAction: true,
        errorMessage: null,
        actionMessage: null,
      ),
    );

    try {
      await _repository.removeFriend(
        currentUid: currentUid,
        friendUid: friendUid,
      );
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
          actionMessage: 'تمت إزالة الصديق من القائمة',
          errorMessage: null,
        ),
      );
      return true;
    } on FriendsException catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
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
          isProcessingAction: false,
          errorMessage: 'تعذر إزالة الصديق',
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _friendsSubscription?.cancel();
    await _requestsSubscription?.cancel();
    return super.close();
  }
}
