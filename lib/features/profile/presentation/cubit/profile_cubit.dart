import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/player_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required ProfileRepository repository,
  })  : _repository = repository,
        super(const ProfileState());

  static const int minDisplayNameLength = PlayerProfile.minDisplayNameLength;
  static const int maxDisplayNameLength = PlayerProfile.maxDisplayNameLength;

  final ProfileRepository _repository;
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

      await _profileSubscription?.cancel();
      _profileSubscription = _repository.watchCurrentProfile().listen(
        (PlayerProfile updatedProfile) {
          if (isClosed || state.isUpdating) {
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

  @override
  Future<void> close() async {
    await _profileSubscription?.cancel();
    return super.close();
  }
}
