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

  static const int maxDisplayNameLength = 20;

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
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: profile,
          errorMessage: null,
        ),
      );

      await _profileSubscription?.cancel();
      _profileSubscription = _repository.watchCurrentProfile().listen(
        (PlayerProfile updatedProfile) {
          if (isClosed) {
            return;
          }
          emit(
            state.copyWith(
              status: ProfileStatus.loaded,
              profile: updatedProfile,
              errorMessage: null,
            ),
          );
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
    final String trimmed = newName.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'يرجى إدخال اسم اللاعب',
        ),
      );
      return false;
    }
    if (trimmed.runes.length > maxDisplayNameLength) {
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'الاسم يجب ألا يتجاوز 20 حرفاً',
        ),
      );
      return false;
    }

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
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: updated,
          errorMessage: null,
        ),
      );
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
