import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/game_room.dart';
import '../../domain/entities/room_participant.dart';
import '../cubit/room_cubit.dart';
import '../cubit/room_state.dart';

class RoomLobbyScreen extends StatelessWidget {
  const RoomLobbyScreen({super.key});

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
    if (uid != null && uid.isNotEmpty) {
      await context.read<RoomCubit>().leaveCurrentRoom(uid: uid);
    }
    if (context.mounted) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RoomCubit, RoomState>(
      listenWhen: (RoomState previous, RoomState current) =>
          previous.isInLobby && !current.isInLobby,
      listener: (BuildContext context, RoomState state) {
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
                            onCopyCode: () =>
                                _copyRoomCode(context, room.roomCode),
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
    required this.onCopyCode,
  });

  final GameRoom room;
  final VoidCallback onCopyCode;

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
        ],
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
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.charcoalCardTier2,
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  'اكتمل نصاب الغرفة (${room.participants.length} لاعبين) — جاهز لإعداد وتوزيع الأدوار',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.pureWhite,
                                  ),
                                ),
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
