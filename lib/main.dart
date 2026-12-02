import 'dart:async';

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
  late final ProfileCubit _profileCubit;
  late final FriendsCubit _friendsCubit;
  late final RoomInviteCubit _roomInviteCubit;

  @override
  void initState() {
    super.initState();
    _profileCubit = _resolveProfileCubit();
    _friendsCubit = _resolveFriendsCubit();
    _roomInviteCubit = _resolveRoomInviteCubit();
    _bindListenersIfProfileLoaded(_profileCubit.state);
  }

  void _bindListenersIfProfileLoaded(ProfileState state) {
    if (state is! ProfileLoaded) {
      return;
    }
    final String? uid = state.profile?.uid;
    if (uid != null && uid.isNotEmpty) {
      _friendsCubit.watchFriends(uid);
      _roomInviteCubit.startListening(uid);
    }
  }

  ProfileCubit _resolveProfileCubit() {
    if (widget.profileCubit != null) {
      return widget.profileCubit!;
    }
    setupServiceLocator();
    final ProfileCubit sharedCubit = sl<ProfileCubit>();
    if (sharedCubit.state.isInitial) {
      unawaited(sharedCubit.initializeProfile());
    }
    return sharedCubit;
  }

  FriendsCubit _resolveFriendsCubit() {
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

  RoomInviteCubit _resolveRoomInviteCubit() {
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
        BlocProvider<ProfileCubit>.value(
          value: _profileCubit,
        ),
        BlocProvider<FriendsCubit>.value(
          value: _friendsCubit,
        ),
        BlocProvider<RoomCubit>(
          create: (_) => _createRoomCubit(),
        ),
        BlocProvider<RoomInviteCubit>.value(
          value: _roomInviteCubit,
        ),
        BlocProvider<OnlineGameCubit>(
          create: (_) => _createOnlineGameCubit(),
        ),
      ],
      child: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (ProfileState previous, ProfileState current) =>
            (current.isDeleting && !previous.isDeleting) ||
            (current is ProfileLoaded && current.profile != null),
        listener: (BuildContext context, ProfileState state) {
          if (state.isDeleting) {
            unawaited(_friendsCubit.reset());
            unawaited(_roomInviteCubit.reset());
            return;
          }
          _bindListenersIfProfileLoaded(state);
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
