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

class BarberSyncApp extends StatelessWidget {
  const BarberSyncApp({
    super.key,
    this.profileCubit,
    this.friendsCubit,
  });

  final ProfileCubit? profileCubit;
  final FriendsCubit? friendsCubit;

  ProfileCubit _createProfileCubit() {
    if (profileCubit != null) {
      return profileCubit!;
    }
    setupServiceLocator();
    return sl<ProfileCubit>()..initializeProfile();
  }

  FriendsCubit _createFriendsCubit() {
    if (friendsCubit != null) {
      return friendsCubit!;
    }
    setupServiceLocator();
    return sl<FriendsCubit>();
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
      ],
      child: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (ProfileState previous, ProfileState current) =>
            previous.profile?.uid != current.profile?.uid &&
            current.profile != null,
        listener: (BuildContext context, ProfileState state) {
          final String? uid = state.profile?.uid;
          if (uid != null && uid.isNotEmpty) {
            context.read<FriendsCubit>().startWatching(uid);
          }
        },
        child: MaterialApp(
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
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
