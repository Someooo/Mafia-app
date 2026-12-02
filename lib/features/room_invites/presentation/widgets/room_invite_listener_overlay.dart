import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../friends/presentation/cubit/friends_cubit.dart';
import '../../../friends/presentation/cubit/friends_state.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/presentation/cubit/room_cubit.dart';
import '../../../room/presentation/cubit/room_state.dart';
import '../../../room/presentation/screens/room_lobby_screen.dart';
import '../../domain/entities/room_invite.dart';
import '../cubit/room_invite_cubit.dart';
import '../cubit/room_invite_state.dart';

class RoomInviteListenerOverlay extends StatelessWidget {
  const RoomInviteListenerOverlay({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  Future<void> _handleAcceptInvite(
    BuildContext context,
    RoomInvite invite,
  ) async {
    final PlayerProfile? currentProfile =
        context.read<ProfileCubit>().state.profile;
    if (currentProfile == null) {
      return;
    }

    unawaited(HapticFeedback.mediumImpact());
    final RoomCubit roomCubit = context.read<RoomCubit>();
    final RoomInviteCubit inviteCubit = context.read<RoomInviteCubit>();
    final GameRoom? joinedRoom = await inviteCubit.acceptInvite(
      invite: invite,
      currentProfile: currentProfile,
      roomCubit: roomCubit,
    );

    if (joinedRoom == null) {
      final BuildContext? navContext = navigatorKey.currentContext;
      final String? error =
          inviteCubit.state.errorMessage ?? roomCubit.state.errorMessage;
      if (navContext != null && navContext.mounted && error != null) {
        ScaffoldMessenger.maybeOf(navContext)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.charcoalCardTier2,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.baseAll,
                side: const BorderSide(
                  color: AppColors.syndicateCrimson,
                  width: AppElevation.borderWidth,
                ),
              ),
              content: Text(
                error,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.pureWhite,
                ),
              ),
            ),
          );
      }
      return;
    }

    navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => const RoomLobbyScreen(),
      ),
    );
  }

  Future<void> _handleDeclineInvite(
    BuildContext context,
    String inviteId,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    await context.read<RoomInviteCubit>().declineInvite(inviteId);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        BlocSelector<FriendsCubit, FriendsState, Set<String>>(
          selector: (FriendsState state) => state.blockedUids,
          builder: (BuildContext context, Set<String> blockedUids) {
            return BlocSelector<RoomCubit, RoomState, String?>(
              selector: (RoomState state) => state.room?.roomId,
              builder: (BuildContext context, String? activeRoomId) {
                return BlocSelector<
                    RoomInviteCubit,
                    RoomInviteState,
                    ({
                      RoomInvite? topInvite,
                      bool isResponding,
                    })>(
                  selector: (RoomInviteState state) {
                    RoomInvite? visibleInvite;
                    for (final RoomInvite candidate in state.incomingInvites) {
                      if (!blockedUids.contains(candidate.senderUid) &&
                          activeRoomId != candidate.roomId) {
                        visibleInvite = candidate;
                        break;
                      }
                    }
                    return (
                      topInvite: visibleInvite,
                      isResponding: state.isResponding,
                    );
                  },
                  builder: (BuildContext context, data) {
                    final RoomInvite? invite = data.topInvite;
                    if (invite == null) {
                      return const SizedBox.shrink();
                    }

                return Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.margin,
                        AppSpacing.sm,
                        AppSpacing.margin,
                        0,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: RepaintBoundary(
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: AppElevation.tier3ActiveTarget(
                              radius: AppRadius.lg,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.crimsonOverlay,
                                        border: Border.all(
                                          color: AppColors.syndicateCrimson,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.mail_lock_outlined,
                                        color: AppColors.syndicateCrimson,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppSpacing.sm + AppSpacing.xs,
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${invite.senderName} يدعوك للانضمام لغرفة #${invite.roomCode}',
                                            style: AppTypography.labelLarge
                                                .copyWith(
                                              color: AppColors.pureWhite,
                                            ),
                                          ),
                                          Text(
                                            'دعوة فورية إلى طاولة اللعب الأونلاين',
                                            style: AppTypography.labelSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm + 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 42,
                                        child: ElevatedButton(
                                          onPressed: data.isResponding
                                              ? null
                                              : () => _handleAcceptInvite(
                                                    context,
                                                    invite,
                                                  ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppColors.syndicateCrimson,
                                            disabledBackgroundColor: AppColors
                                                .syndicateCrimson
                                                .withValues(alpha: 0.72),
                                            foregroundColor:
                                                AppColors.pureWhite,
                                            disabledForegroundColor:
                                                AppColors.pureWhite,
                                          ),
                                          child: data.isResponding
                                              ? const Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    SizedBox(
                                                      width: 16,
                                                      height: 16,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color:
                                                            AppColors.pureWhite,
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      width: AppSpacing.xs,
                                                    ),
                                                    Text('انضمام الآن'),
                                                  ],
                                                )
                                              : const Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.login_rounded,
                                                      size: 16,
                                                    ),
                                                    SizedBox(
                                                      width: AppSpacing.xs,
                                                    ),
                                                    Text('انضمام الآن'),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: SizedBox(
                                        height: 42,
                                        child: OutlinedButton(
                                          onPressed: data.isResponding
                                              ? null
                                              : () => _handleDeclineInvite(
                                                    context,
                                                    invite.inviteId,
                                                  ),
                                          child: const Text('رفض'),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
          },
        ),
      ],
    );
  }
}
