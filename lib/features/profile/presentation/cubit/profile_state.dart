import '../../domain/entities/player_profile.dart';

enum ProfileStatus {
  initial,
  loading,
  loaded,
  updating,
  deleting,
  error,
}

class ProfileState {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.errorMessage,
  });

  final ProfileStatus status;
  final PlayerProfile? profile;
  final String? errorMessage;

  bool get isInitial => status == ProfileStatus.initial;
  bool get isLoading => status == ProfileStatus.loading;
  bool get isLoaded => status == ProfileStatus.loaded;
  bool get isUpdating => status == ProfileStatus.updating;
  bool get isDeleting => status == ProfileStatus.deleting;
  bool get hasError => status == ProfileStatus.error;

  static const Object _unset = Object();

  ProfileState copyWith({
    ProfileStatus? status,
    Object? profile = _unset,
    Object? errorMessage = _unset,
  }) {
    final ProfileStatus resolvedStatus = status ?? this.status;
    final PlayerProfile? resolvedProfile = identical(profile, _unset)
        ? this.profile
        : profile as PlayerProfile?;
    final String? resolvedError = identical(errorMessage, _unset)
        ? this.errorMessage
        : errorMessage as String?;

    if (resolvedStatus == ProfileStatus.loaded &&
        resolvedProfile != null &&
        resolvedError == null) {
      return ProfileLoaded(profile: resolvedProfile);
    }

    return ProfileState(
      status: resolvedStatus,
      profile: resolvedProfile,
      errorMessage: resolvedError,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProfileState &&
        other.status == status &&
        other.profile == profile &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(status, profile, errorMessage);
}

class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    required PlayerProfile super.profile,
  }) : super(
          status: ProfileStatus.loaded,
          errorMessage: null,
        );
}
