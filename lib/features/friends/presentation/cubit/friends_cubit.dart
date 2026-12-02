import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profile/domain/entities/player_profile.dart';
import '../../domain/entities/blocked_user.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../../domain/entities/user_report_reason.dart';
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
  StreamSubscription<List<BlockedUser>>? _blockedUsersSubscription;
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
        final List<FriendEntry> filtered = updatedFriends
            .where((FriendEntry f) => !state.blockedUids.contains(f.uid))
            .toList(growable: false);
        emit(
          state.copyWith(
            friends: List<FriendEntry>.unmodifiable(filtered),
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
        final List<FriendRequest> filtered = updatedRequests
            .where(
              (FriendRequest r) => !state.blockedUids.contains(r.senderUid),
            )
            .toList(growable: false);
        emit(
          state.copyWith(
            incomingRequests: List<FriendRequest>.unmodifiable(filtered),
          ),
        );
      },
      onError: (_) {},
    );

    _blockedUsersSubscription?.cancel();
    _blockedUsersSubscription =
        _repository.watchBlockedUsers(trimmedUid).listen(
      (List<BlockedUser> updatedBlocked) {
        if (isClosed) {
          return;
        }
        final Set<String> blockedUids = Set<String>.unmodifiable(
          updatedBlocked.map((BlockedUser u) => u.uid),
        );
        final List<PlayerProfile> filteredSearch = state.searchResults
            .where((PlayerProfile p) => !blockedUids.contains(p.uid))
            .toList(growable: false);
        final List<FriendRequest> filteredRequests = state.incomingRequests
            .where((FriendRequest r) => !blockedUids.contains(r.senderUid))
            .toList(growable: false);
        final List<FriendEntry> filteredFriends = state.friends
            .where((FriendEntry f) => !blockedUids.contains(f.uid))
            .toList(growable: false);
        emit(
          state.copyWith(
            blockedUsers: List<BlockedUser>.unmodifiable(updatedBlocked),
            blockedUids: blockedUids,
            searchResults: List<PlayerProfile>.unmodifiable(filteredSearch),
            incomingRequests:
                List<FriendRequest>.unmodifiable(filteredRequests),
            friends: List<FriendEntry>.unmodifiable(filteredFriends),
          ),
        );
      },
      onError: (_) {},
    );
  }

  Future<void> stopListening() async {
    _watchedUid = null;
    final StreamSubscription<List<FriendEntry>>? friendsSub =
        _friendsSubscription;
    final StreamSubscription<List<FriendRequest>>? requestsSub =
        _requestsSubscription;
    final StreamSubscription<List<BlockedUser>>? blockedSub =
        _blockedUsersSubscription;
    _friendsSubscription = null;
    _requestsSubscription = null;
    _blockedUsersSubscription = null;

    await Future.wait(<Future<void>>[
      if (friendsSub != null) friendsSub.cancel(),
      if (requestsSub != null) requestsSub.cancel(),
      if (blockedSub != null) blockedSub.cancel(),
    ]);
  }

  Future<void> reset() async {
    await stopListening();
    if (!isClosed) {
      emit(const FriendsState());
    }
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
      final List<PlayerProfile> rawMatches = await _repository.searchPlayers(
        trimmed,
        currentUid: currentUid ?? _watchedUid,
      );
      if (isClosed) {
        return;
      }
      final List<PlayerProfile> matches = rawMatches
          .where((PlayerProfile p) => !state.blockedUids.contains(p.uid))
          .toList(growable: false);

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

  Future<bool> blockUser({
    required String currentUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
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
      await _repository.blockUser(
        currentUid: currentUid,
        targetUid: targetUid,
        targetName: targetName,
        targetTag: targetTag,
      );
      if (isClosed) {
        return false;
      }

      final Set<String> nextBlockedUids = Set<String>.from(state.blockedUids)
        ..add(targetUid);
      final List<PlayerProfile> remainingSearch = state.searchResults
          .where((PlayerProfile p) => p.uid != targetUid)
          .toList(growable: false);
      final List<FriendEntry> remainingFriends = state.friends
          .where((FriendEntry f) => f.uid != targetUid)
          .toList(growable: false);
      final List<FriendRequest> remainingRequests = state.incomingRequests
          .where((FriendRequest r) => r.senderUid != targetUid)
          .toList(growable: false);

      emit(
        state.copyWith(
          isProcessingAction: false,
          blockedUids: Set<String>.unmodifiable(nextBlockedUids),
          searchResults: List<PlayerProfile>.unmodifiable(remainingSearch),
          friends: List<FriendEntry>.unmodifiable(remainingFriends),
          incomingRequests:
              List<FriendRequest>.unmodifiable(remainingRequests),
          actionMessage: 'تم حظر اللاعب',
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
          errorMessage: 'تعذر حظر اللاعب حالياً',
        ),
      );
      return false;
    }
  }

  Future<bool> unblockUser({
    required String currentUid,
    required String targetUid,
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
      await _repository.unblockUser(
        currentUid: currentUid,
        targetUid: targetUid,
      );
      if (isClosed) {
        return false;
      }

      final Set<String> nextBlockedUids = Set<String>.from(state.blockedUids)
        ..remove(targetUid);
      final List<BlockedUser> nextBlockedUsers = state.blockedUsers
          .where((BlockedUser u) => u.uid != targetUid)
          .toList(growable: false);

      emit(
        state.copyWith(
          isProcessingAction: false,
          blockedUids: Set<String>.unmodifiable(nextBlockedUids),
          blockedUsers: List<BlockedUser>.unmodifiable(nextBlockedUsers),
          actionMessage: 'تم إلغاء الحظر بنجاح',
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
          errorMessage: 'تعذر إلغاء الحظر حالياً',
        ),
      );
      return false;
    }
  }

  Future<bool> reportUser({
    required String reporterUid,
    required String targetUid,
    required String targetName,
    required String targetTag,
    required UserReportReason reason,
    String? details,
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
      await _repository.reportUser(
        reporterUid: reporterUid,
        targetUid: targetUid,
        targetName: targetName,
        targetTag: targetTag,
        reason: reason,
        details: details,
      );
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isProcessingAction: false,
          actionMessage: 'تم إرسال البلاغ بنجاح',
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
          errorMessage: 'تعذر إرسال البلاغ حالياً',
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
