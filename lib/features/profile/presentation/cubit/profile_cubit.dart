import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/player_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required ProfileRepository repository,
    Future<void> Function()? onBeforeAccountDelete,
  })  : _repository = repository,
        _onBeforeAccountDelete = onBeforeAccountDelete,
        super(const ProfileState());

  static const int minDisplayNameLength = PlayerProfile.minDisplayNameLength;
  static const int maxDisplayNameLength = PlayerProfile.maxDisplayNameLength;

  final ProfileRepository _repository;
  final Future<void> Function()? _onBeforeAccountDelete;
  StreamSubscription<PlayerProfile>? _profileSubscription;

  Future<void> initializeProfile() async {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        status: ProfileStatus.loading,
        errorMessage: null,
      ),
    );

    try {
      final PlayerProfile profile =
          await _repository.ensureAuthenticatedProfile();
      if (isClosed) {
        return;
      }
      emit(ProfileLoaded(profile: profile));

      final StreamSubscription<PlayerProfile>? previousSubscription =
          _profileSubscription;
      _profileSubscription = null;
      if (previousSubscription != null) {
        unawaited(previousSubscription.cancel());
      }
      _profileSubscription = _repository.watchCurrentProfile().listen(
        (PlayerProfile updatedProfile) {
          if (isClosed || state.isUpdating || state.isDeleting) {
            return;
          }
          if (state is ProfileLoaded && state.profile == updatedProfile) {
            return;
          }
          emit(ProfileLoaded(profile: updatedProfile));
        },
        onError: (_) {},
      );
    } catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'تعذر تحميل ملف اللاعب',
        ),
      );
    }
  }

  Future<bool> updateDisplayName(String newName) async {
    if (isClosed) {
      return false;
    }

    final String? validationError =
        PlayerProfile.validateDisplayNameError(newName);
    if (validationError != null) {
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: validationError,
        ),
      );
      return false;
    }

    final String trimmed = newName.trim();

    emit(
      state.copyWith(
        status: ProfileStatus.updating,
        errorMessage: null,
      ),
    );

    try {
      final PlayerProfile updated =
          await _repository.updateDisplayName(trimmed);
      if (isClosed) {
        return false;
      }
      emit(ProfileLoaded(profile: updated));
      return true;
    } catch (_) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'تعذر تحديث اسم اللاعب',
        ),
      );
      return false;
    }
  }

  Future<void> deleteAccount() async {
    if (isClosed) {
      return;
    }

    emit(
      state.copyWith(
        status: ProfileStatus.deleting,
        errorMessage: null,
      ),
    );

    try {
      final StreamSubscription<PlayerProfile>? activeSubscription =
          _profileSubscription;
      _profileSubscription = null;
      if (activeSubscription != null) {
        unawaited(activeSubscription.cancel());
      }
      final Future<void> Function()? beforeDelete = _onBeforeAccountDelete;
      if (beforeDelete != null) {
        await beforeDelete();
      }
      await _repository.deleteAccountAndData();
      if (isClosed) {
        return;
      }
      await initializeProfile();
    } catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'تعذر حذف الحساب والبيانات حالياً',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _profileSubscription?.cancel();
    return super.close();
  }
}
