import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'core/di/service_locator.dart';
import 'core/theme/app_theme.dart';
import 'features/friends/presentation/cubit/friends_cubit.dart';
import 'features/game/presentation/cubit/game_cubit.dart';
import 'features/game/presentation/pages/home_screen.dart';
import 'features/profile/presentation/cubit/profile_cubit.dart';
import 'features/profile/presentation/cubit/profile_state.dart';
import 'features/room/presentation/cubit/room_cubit.dart';
import 'features/room_game/presentation/cubit/online_game_cubit.dart';
import 'features/room_invites/presentation/cubit/room_invite_cubit.dart';
import 'features/room_invites/presentation/widgets/room_invite_listener_overlay.dart';
import 'firebase_options.dart';

Future<void> main() async {
  final WidgetsBinding widgetsBinding =
      WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  setupServiceLocator();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUiOverlayStyle);
  runApp(const BarberSyncApp());
  FlutterNativeSplash.remove();
}

class BarberSyncApp extends StatefulWidget {
  const BarberSyncApp({
    super.key,
    this.profileCubit,
    this.friendsCubit,
    this.roomCubit,
    this.roomInviteCubit,
    this.onlineGameCubit,
  });

  final ProfileCubit? profileCubit;
  final FriendsCubit? friendsCubit;
  final RoomCubit? roomCubit;
  final RoomInviteCubit? roomInviteCubit;
  final OnlineGameCubit? onlineGameCubit;

  @override
  State<BarberSyncApp> createState() => _BarberSyncAppState();
}

class _BarberSyncAppState extends State<BarberSyncApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  ProfileCubit _createProfileCubit() {
    if (widget.profileCubit != null) {
      return widget.profileCubit!;
    }
    setupServiceLocator();
    return sl<ProfileCubit>()..initializeProfile();
  }

  FriendsCubit _createFriendsCubit() {
    if (widget.friendsCubit != null) {
      return widget.friendsCubit!;
    }
    setupServiceLocator();
    return sl<FriendsCubit>();
  }

  RoomCubit _createRoomCubit() {
    if (widget.roomCubit != null) {
      return widget.roomCubit!;
    }
    setupServiceLocator();
    return sl<RoomCubit>();
  }

  RoomInviteCubit _createRoomInviteCubit() {
    if (widget.roomInviteCubit != null) {
      return widget.roomInviteCubit!;
    }
    setupServiceLocator();
    return sl<RoomInviteCubit>();
  }

  OnlineGameCubit _createOnlineGameCubit() {
    if (widget.onlineGameCubit != null) {
      return widget.onlineGameCubit!;
    }
    setupServiceLocator();
    return sl<OnlineGameCubit>();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<GameCubit>(
          create: (_) => GameCubit()..loadSavedSettings(),
        ),
        BlocProvider<ProfileCubit>(
          create: (_) => _createProfileCubit(),
        ),
        BlocProvider<FriendsCubit>(
          create: (_) => _createFriendsCubit(),
        ),
        BlocProvider<RoomCubit>(
          create: (_) => _createRoomCubit(),
        ),
        BlocProvider<RoomInviteCubit>(
          create: (_) => _createRoomInviteCubit(),
        ),
        BlocProvider<OnlineGameCubit>(
          create: (_) => _createOnlineGameCubit(),
        ),
      ],
      child: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (ProfileState previous, ProfileState current) =>
            previous.profile?.uid != current.profile?.uid &&
            current.profile != null,
        listener: (BuildContext context, ProfileState state) {
          final String? uid = state.profile?.uid;
          if (uid != null && uid.isNotEmpty) {
            context.read<FriendsCubit>().startWatching(uid);
            context
                .read<RoomInviteCubit>()
                .startWatchingIncomingInvites(uid);
          }
        },
        child: MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'مافيا',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          locale: const Locale('ar'),
          supportedLocales: const [
            Locale('ar'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (BuildContext context, Widget? child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: RoomInviteListenerOverlay(
                navigatorKey: _navigatorKey,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
