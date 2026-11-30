import 'package:get_it/get_it.dart';

import '../../features/friends/data/repositories/firebase_friends_repository.dart';
import '../../features/friends/domain/repositories/friends_repository.dart';
import '../../features/friends/presentation/cubit/friends_cubit.dart';
import '../../features/profile/data/repositories/firebase_profile_repository.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../features/room/data/repositories/firebase_room_repository.dart';
import '../../features/room/domain/repositories/room_repository.dart';
import '../../features/room/presentation/cubit/room_cubit.dart';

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
  if (!sl.isRegistered<FriendsRepository>()) {
    sl.registerLazySingleton<FriendsRepository>(
      () => FirebaseFriendsRepository(),
    );
  }
  if (!sl.isRegistered<FriendsCubit>()) {
    sl.registerFactory<FriendsCubit>(
      () => FriendsCubit(repository: sl<FriendsRepository>()),
    );
  }
  if (!sl.isRegistered<RoomRepository>()) {
    sl.registerLazySingleton<RoomRepository>(
      () => FirebaseRoomRepository(),
    );
  }
  if (!sl.isRegistered<RoomCubit>()) {
    sl.registerFactory<RoomCubit>(
      () => RoomCubit(repository: sl<RoomRepository>()),
    );
  }
}
