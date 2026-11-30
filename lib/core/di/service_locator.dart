import 'package:get_it/get_it.dart';

import '../../features/profile/data/repositories/firebase_profile_repository.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';

final GetIt sl = GetIt.instance;

void setupServiceLocator() {
  if (!sl.isRegistered<ProfileRepository>()) {
    sl.registerLazySingleton<ProfileRepository>(
      () => FirebaseProfileRepository(),
    );
  }
  if (!sl.isRegistered<ProfileCubit>()) {
    sl.registerFactory<ProfileCubit>(
      () => ProfileCubit(repository: sl<ProfileRepository>()),
    );
  }
}
