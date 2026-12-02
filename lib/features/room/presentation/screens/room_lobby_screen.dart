import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../friends/domain/entities/friend_entry.dart';
import '../../../friends/presentation/cubit/friends_cubit.dart';
import '../../../friends/presentation/cubit/friends_state.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../room_game/presentation/screens/online_game_screen.dart';
import '../../../room_game/presentation/screens/online_role_setup_screen.dart';
import '../../../room_invites/presentation/cubit/room_invite_cubit.dart';
import '../../../room_invites/presentation/cubit/room_invite_state.dart';
import '../../domain/entities/game_room.dart';
import '../../domain/entities/room_participant.dart';
import '../cubit/room_cubit.dart';
import '../cubit/room_state.dart';

class RoomLobbyScreen extends StatefulWidget {
  const RoomLobbyScreen({super.key});

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  @override
  void initState() {
    super.initState();
    final String? roomId = context.read<RoomCubit>().state.room?.roomId;
    final String? senderUid = context.read<ProfileCubit>().state.profile?.uid;
    if (roomId != null &&
        roomId.isNotEmpty &&
        senderUid != null &&
        senderUid.isNotEmpty) {
      context.read<RoomInviteCubit>().startWatchingRoomSentInvites(
            roomId: roomId,
            senderUid: senderUid,
          );
    }
  }

  Future<void> _copyRoomCode(BuildContext context, String roomCode) async {
    unawaited(HapticFeedback.lightImpact());
    await Clipboard.setData(ClipboardData(text: roomCode));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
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
            'تم نسخ كود الغرفة',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
        ),
      );
  }

  Future<void> _handleLeaveRoom(BuildContext context) async {
    final String? uid = context.read<ProfileCubit>().state.profile?.uid;
    unawaited(HapticFeedback.lightImpact());
    context.read<RoomInviteCubit>().stopWatchingRoomSentInvites();
    if (uid != null && uid.isNotEmpty) {
      await context.read<RoomCubit>().leaveCurrentRoom(uid: uid);
    }
    if (context.mounted) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    }
  }

  Future<void> _showInviteFriendsSheet(
    BuildContext context,
    GameRoom room,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    final RoomInviteCubit inviteCubit = context.read<RoomInviteCubit>();
    final FriendsCubit friendsCubit = context.read<FriendsCubit>();
    final ProfileCubit profileCubit = context.read<ProfileCubit>();
    final RoomCubit roomCubit = context.read<RoomCubit>();
    final ScaffoldMessengerState? messenger =
        ScaffoldMessenger.maybeOf(context);

    inviteCubit.clearFeedback();
    final String? hostUid = profileCubit.state.profile?.uid;
    if (hostUid != null && hostUid.isNotEmpty) {
      inviteCubit.startWatchingRoomSentInvites(
        roomId: room.roomId,
        senderUid: hostUid,
      );
      friendsCubit.watchFriends(hostUid);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.charcoalCardTier2,
      barrierColor: AppColors.backdropScrim,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<RoomInviteCubit>.value(value: inviteCubit),
          BlocProvider<FriendsCubit>.value(value: friendsCubit),
          BlocProvider<ProfileCubit>.value(value: profileCubit),
          BlocProvider<RoomCubit>.value(value: roomCubit),
        ],
        child: _HostInviteFriendsSheet(
          initialRoom: room,
          parentMessenger: messenger,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RoomCubit, RoomState>(
      listenWhen: (RoomState previous, RoomState current) =>
          (previous.isInLobby && !current.isInLobby) ||
          (previous.room?.status != GameRoomStatus.playing &&
              current.room?.status == GameRoomStatus.playing),
      listener: (BuildContext context, RoomState state) {
        final GameRoom? activeRoom = state.room;
        if (activeRoom != null &&
            activeRoom.status == GameRoomStatus.playing) {
          final String? currentUid =
              context.read<ProfileCubit>().state.profile?.uid;
          if (currentUid != activeRoom.hostUid) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => OnlineGameScreen(roomId: activeRoom.roomId),
              ),
            );
          }
          return;
        }
        if (state.actionMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                backgroundColor: AppColors.charcoalCardTier2,
                behavior: SnackBarBehavior.floating,
                content: Text(
                  state.actionMessage!,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.pureWhite,
                  ),
                ),
              ),
            );
        }
        Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (didPop) {
            return;
          }
          unawaited(_handleLeaveRoom(context));
        },
        child: Scaffold(
          backgroundColor: AppColors.obsidianCanvas,
          appBar: AppBar(
            title: const Text('صالة الغرفة الأونلاين'),
            leading: IconButton(
              onPressed: () => _handleLeaveRoom(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              tooltip: 'مغادرة الغرفة',
            ),
          ),
          body: SafeArea(
            child: BlocSelector<RoomCubit, RoomState, GameRoom?>(
              selector: (RoomState state) => state.room,
              builder: (BuildContext context, GameRoom? room) {
                if (room == null) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.syndicateCrimson,
                    ),
                  );
                }

                final String? currentUid =
                    context.read<ProfileCubit>().state.profile?.uid;
                final bool isHost =
                    currentUid != null && currentUid == room.hostUid;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.margin,
                          AppSpacing.md,
                          AppSpacing.margin,
                          AppSpacing.xl,
                        ),
                        children: [
                          _RoomCodeAndQrCard(
                            room: room,
                            isHost: isHost,
                            onCopyCode: () =>
                                _copyRoomCode(context, room.roomCode),
                            onInviteFriends: () =>
                                _showInviteFriendsSheet(context, room),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _ParticipantsHeader(
                            count: room.participants.length,
                            maxPlayers: room.maxPlayers,
                          ),
                          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                          ...room.participants.map(
                            (RoomParticipant participant) => Padding(
                              key: ValueKey<String>(participant.uid),
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: _ParticipantSeatTile(
                                participant: participant,
                                isCurrentUser: participant.uid == currentUid,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RoomLobbyFooter(
                      room: room,
                      isHost: isHost,
                      onLeaveRoom: () => _handleLeaveRoom(context),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RoomCodeAndQrCard extends StatelessWidget {
  const _RoomCodeAndQrCard({
    required this.room,
    required this.isHost,
    required this.onCopyCode,
    required this.onInviteFriends,
  });

  final GameRoom room;
  final bool isHost;
  final VoidCallback onCopyCode;
  final VoidCallback onInviteFriends;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppElevation.tier1RestingCard(radius: AppRadius.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'كود الغرفة السري',
            textAlign: TextAlign.center,
            style: AppTypography.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: onCopyCode,
                icon: const Icon(
                  Icons.copy_rounded,
                  color: AppColors.pureWhite,
                  size: 22,
                ),
                tooltip: 'نسخ كود الغرفة',
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                room.roomCode,
                style: AppTypography.displayLarge.copyWith(
                  color: AppColors.syndicateCrimson,
                  letterSpacing: 3.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.obsidianCanvas,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: AppColors.syndicateCrimson,
                  width: 1.5,
                ),
                boxShadow: const [AppElevation.activeCardGlow],
              ),
              child: QrImageView(
                data: room.qrPayload,
                version: QrVersions.auto,
                size: 184,
                backgroundColor: AppColors.obsidianCanvas,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: AppColors.syndicateCrimson,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: AppColors.pureWhite,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'امسح رمز QR من كاميرا التطبيق أو شارك الكود أعلاه للانضمام الفوري',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
          if (isHost) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onInviteFriends,
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 20,
                  color: AppColors.syndicateCrimson,
                ),
                label: const Text('دعوة أصدقاء'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HostInviteFriendsSheet extends StatefulWidget {
  const _HostInviteFriendsSheet({
    required this.initialRoom,
    this.parentMessenger,
  });

  final GameRoom initialRoom;
  final ScaffoldMessengerState? parentMessenger;

  @override
  State<_HostInviteFriendsSheet> createState() =>
      _HostInviteFriendsSheetState();
}

class _HostInviteFriendsSheetState extends State<_HostInviteFriendsSheet> {
  static const Color _onlineEmerald = Color(0xFF2EC4B6);
  static const Color _offlineSlate = Color(0xFF666666);

  String? _bannerMessage;
  bool _bannerIsError = false;

  Future<void> _handleSendInvite({
    required GameRoom room,
    required FriendEntry friend,
  }) async {
    final PlayerProfile? sender = context.read<ProfileCubit>().state.profile;
    if (sender == null) {
      setState(() {
        _bannerMessage = 'تعذر التحقق من ملفك الشخصي حالياً';
        _bannerIsError = true;
      });
      return;
    }

    unawaited(HapticFeedback.lightImpact());
    final RoomInviteCubit inviteCubit = context.read<RoomInviteCubit>();
    final bool sent = await inviteCubit.sendInvite(
      room: room,
      sender: sender,
      friend: friend,
    );

    if (!mounted) {
      return;
    }

    final String feedback = sent
        ? (inviteCubit.state.actionMessage ??
            'تم إرسال الدعوة إلى ${friend.displayName}')
        : (inviteCubit.state.errorMessage ?? 'تعذر إرسال دعوة الغرفة');

    setState(() {
      _bannerMessage = feedback;
      _bannerIsError = !sent;
    });

    final ScaffoldMessengerState? messenger =
        widget.parentMessenger ?? ScaffoldMessenger.maybeOf(context);
    if (messenger != null && messenger.mounted) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoalCardTier2,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.baseAll,
              side: BorderSide(
                color: sent ? _onlineEmerald : AppColors.syndicateCrimson,
                width: AppElevation.borderWidth,
              ),
            ),
            content: Text(
              feedback,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.pureWhite,
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.md,
          AppSpacing.margin,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderRaised,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دعوة أصدقاء إلى الغرفة',
                        style: AppTypography.headlineMedium,
                      ),
                      Text(
                        'أرسل دعوة فورية لأصدقائك للانضمام بضغطة واحدة',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.mutedSlateSilver,
                  ),
                ),
              ],
            ),
            if (_bannerMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: _bannerIsError
                      ? AppColors.crimsonOverlay
                      : AppColors.charcoalCardTier1,
                  borderRadius: AppRadius.baseAll,
                  border: Border.all(
                    color: _bannerIsError
                        ? AppColors.syndicateCrimson
                        : _onlineEmerald,
                    width: AppElevation.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _bannerIsError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                      color: _bannerIsError
                          ? AppColors.syndicateCrimson
                          : _onlineEmerald,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _bannerMessage!,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.pureWhite,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            const Divider(color: AppColors.rosterDivider),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: BlocSelector<FriendsCubit, FriendsState, List<FriendEntry>>(
                selector: (FriendsState state) => state.friends,
                builder: (BuildContext context, List<FriendEntry> friends) {
                  if (friends.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Text(
                        'قائمة الأصدقاء فارغة حالياً. أضف أصدقاءك من شاشة إدارة الأصدقاء لدعوتهم.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                    );
                  }

                  return BlocSelector<RoomCubit, RoomState, GameRoom?>(
                    selector: (RoomState state) => state.room,
                    builder: (BuildContext context, GameRoom? liveRoom) {
                      final GameRoom activeRoom =
                          liveRoom ?? widget.initialRoom;
                      final Set<String> participantUids = activeRoom
                          .participants
                          .map((RoomParticipant p) => p.uid)
                          .toSet();

                      return BlocSelector<
                          RoomInviteCubit,
                          RoomInviteState,
                          ({
                            Set<String> invitedUids,
                            String? sendingFriendUid,
                          })>(
                        selector: (RoomInviteState state) => (
                          invitedUids: state.invitedFriendUids,
                          sendingFriendUid: state.sendingFriendUid,
                        ),
                        builder: (BuildContext context, inviteData) {
                          return ListView.separated(
                            shrinkWrap: true,
                            itemCount: friends.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (BuildContext context, int index) {
                              final FriendEntry friend = friends[index];
                              final bool isInRoom =
                                  participantUids.contains(friend.uid);
                              final bool isInvited =
                                  inviteData.invitedUids.contains(friend.uid);
                              final bool isSendingToThisFriend =
                                  inviteData.sendingFriendUid == friend.uid;

                              return RepaintBoundary(
                                key: ValueKey<String>('invite_friend_${friend.uid}'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm + 4,
                                  ),
                                  decoration: AppElevation.tier1RestingCard(
                                    radius: AppRadius.lg,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: friend.isOnline
                                              ? _onlineEmerald
                                              : _offlineSlate,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              friend.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  AppTypography.headlineSmall,
                                            ),
                                            Text(
                                              '#${friend.playerTag}',
                                              style: AppTypography.labelSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isInRoom)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm + 2,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.charcoalCardTier2,
                                            borderRadius: AppRadius.baseAll,
                                            border: Border.all(
                                              color: _onlineEmerald,
                                            ),
                                          ),
                                          child: Text(
                                            'في الغرفة',
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                              color: _onlineEmerald,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      else if (isInvited)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm + 2,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.charcoalCardTier2,
                                            borderRadius: AppRadius.baseAll,
                                            border: Border.all(
                                              color: AppColors.borderRaised,
                                            ),
                                          ),
                                          child: Text(
                                            'تمت الدعوة',
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                              color: AppColors.mutedSlateSilver,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      else
                                        SizedBox(
                                          height: 38,
                                          child: ElevatedButton(
                                            onPressed: isSendingToThisFriend
                                                ? null
                                                : () => _handleSendInvite(
                                                      room: activeRoom,
                                                      friend: friend,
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
                                            child: isSendingToThisFriend
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color:
                                                          AppColors.pureWhite,
                                                    ),
                                                  )
                                                : const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.send_rounded,
                                                        size: 15,
                                                      ),
                                                      SizedBox(
                                                        width: AppSpacing.xs,
                                                      ),
                                                      Text('دعوة'),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantsHeader extends StatelessWidget {
  const _ParticipantsHeader({
    required this.count,
    required this.maxPlayers,
  });

  final int count;
  final int maxPlayers;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اللاعبون المنضمون',
              style: AppTypography.headlineSmall,
            ),
            Text(
              'الحد الأدنى لبدء الجولة: 6 لاعبين',
              style: AppTypography.bodySmall,
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: count >= GameRoom.minPlayersToStart
                ? AppColors.syndicateCrimson
                : AppColors.charcoalCardTier2,
            borderRadius: AppRadius.baseAll,
            border: Border.all(
              color: count >= GameRoom.minPlayersToStart
                  ? AppColors.syndicateCrimson
                  : AppColors.borderRaised,
            ),
          ),
          child: Text(
            '$count / $maxPlayers',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
        ),
      ],
    );
  }
}

class _ParticipantSeatTile extends StatelessWidget {
  const _ParticipantSeatTile({
    required this.participant,
    required this.isCurrentUser,
  });

  final RoomParticipant participant;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.charcoalCardTier1,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: participant.isHost
              ? AppColors.syndicateCrimson
              : (isCurrentUser
                  ? AppColors.borderRaised
                  : AppColors.borderResting),
          width: AppElevation.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: participant.isHost
                  ? AppColors.crimsonOverlay
                  : AppColors.obsidianCanvas,
              border: Border.all(
                color: participant.isHost
                    ? AppColors.syndicateCrimson
                    : AppColors.borderRaised,
                width: 1.4,
              ),
            ),
            child: Text(
              '#${participant.seatNumber}',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.pureWhite,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        participant.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineSmall,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '(أنت)',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.syndicateCrimson,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '#${participant.playerTag}',
                  style: AppTypography.labelSmall,
                ),
              ],
            ),
          ),
          if (participant.isHost)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.syndicateCrimson,
                borderRadius: AppRadius.baseAll,
              ),
              child: Text(
                'الهوست',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.pureWhite,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoomLobbyFooter extends StatelessWidget {
  const _RoomLobbyFooter({
    required this.room,
    required this.isHost,
    required this.onLeaveRoom,
  });

  final GameRoom room;
  final bool isHost;
  final VoidCallback onLeaveRoom;

  @override
  Widget build(BuildContext context) {
    final bool canStart = room.canStartGame;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.md,
        AppSpacing.margin,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.charcoalCardTier2,
        border: Border(
          top: BorderSide(
            color: AppColors.borderRaised,
            width: AppElevation.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isHost) ...[
              if (!canStart)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'بانتظار اكتمال 6 لاعبين على الأقل لبدء إعداد الأدوار (${room.participants.length}/6)',
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall,
                  ),
                ),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: canStart
                      ? () {
                          unawaited(HapticFeedback.mediumImpact());
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => OnlineRoleSetupScreen(room: room),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.tune_rounded, size: 20),
                  label: const Text('متابعة لإعداد الأدوار'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ] else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'بانتظار الهوست لبدء إعداد وتوزيع الأدوار...',
                  textAlign: TextAlign.center,
                  style: AppTypography.labelMedium,
                ),
              ),
            ],
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onLeaveRoom,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('مغادرة الغرفة'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
