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
import '../../features/room_game/data/repositories/firebase_online_game_repository.dart';
import '../../features/room_game/domain/repositories/online_game_repository.dart';
import '../../features/room_game/presentation/cubit/online_game_cubit.dart';
import '../../features/room_invites/data/repositories/firebase_room_invite_repository.dart';
import '../../features/room_invites/domain/repositories/room_invite_repository.dart';
import '../../features/room_invites/presentation/cubit/room_invite_cubit.dart';

final GetIt sl = GetIt.instance;

void setupServiceLocator() {
  if (!sl.isRegistered<ProfileRepository>()) {
    sl.registerLazySingleton<ProfileRepository>(
      () => FirebaseProfileRepository(),
    );
  }
  if (!sl.isRegistered<ProfileCubit>()) {
    sl.registerLazySingleton<ProfileCubit>(
      () => ProfileCubit(
        repository: sl<ProfileRepository>(),
        onBeforeAccountDelete: () async {
          await Future.wait(<Future<void>>[
            if (sl.isRegistered<FriendsCubit>()) sl<FriendsCubit>().reset(),
            if (sl.isRegistered<RoomInviteCubit>())
              sl<RoomInviteCubit>().reset(),
          ]);
        },
      ),
    );
  }
  if (!sl.isRegistered<FriendsRepository>()) {
    sl.registerLazySingleton<FriendsRepository>(
      () => FirebaseFriendsRepository(),
    );
  }
  if (!sl.isRegistered<FriendsCubit>()) {
    sl.registerLazySingleton<FriendsCubit>(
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
  if (!sl.isRegistered<RoomInviteRepository>()) {
    sl.registerLazySingleton<RoomInviteRepository>(
      () => FirebaseRoomInviteRepository(),
    );
  }
  if (!sl.isRegistered<RoomInviteCubit>()) {
    sl.registerLazySingleton<RoomInviteCubit>(
      () => RoomInviteCubit(repository: sl<RoomInviteRepository>()),
    );
  }
  if (!sl.isRegistered<OnlineGameRepository>()) {
    sl.registerLazySingleton<OnlineGameRepository>(
      () => FirebaseOnlineGameRepository(),
    );
  }
  if (!sl.isRegistered<OnlineGameCubit>()) {
    sl.registerFactory<OnlineGameCubit>(
      () => OnlineGameCubit(repository: sl<OnlineGameRepository>()),
    );
  }
}
