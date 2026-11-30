import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../game/domain/entities/game_role.dart';
import '../../../game/domain/entities/playable_card.dart';
import '../../../game/presentation/pages/night_moderator_screen.dart';
import '../../../game/presentation/widgets/flip_card_widget.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/presentation/cubit/room_cubit.dart';
import '../../../room/presentation/cubit/room_state.dart';
import '../../domain/entities/online_game_session.dart';
import '../../domain/entities/online_player_slot.dart';
import '../cubit/online_game_cubit.dart';
import '../cubit/online_game_state.dart';

class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    required this.roomId,
  });

  final String roomId;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  @override
  void initState() {
    super.initState();
    final String? currentUid =
        context.read<ProfileCubit>().state.profile?.uid;
    if (currentUid != null && currentUid.isNotEmpty) {
      context.read<OnlineGameCubit>().startWatchingGame(
            roomId: widget.roomId,
            currentUid: currentUid,
          );
    }
  }

  Future<void> _showMySecretRolePeekModal(
    BuildContext context,
    GameRole? myRole,
    int? mySeatNumber,
  ) async {
    if (myRole == null) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    await showDialog<void>(
      context: context,
      barrierColor: AppColors.backdropScrim,
      builder: (BuildContext dialogContext) {
        final Size screenSize = MediaQuery.sizeOf(dialogContext);
        final double maxCardHeight = screenSize.height * 0.62;
        final double dialogWidth =
            (screenSize.width * 0.82).clamp(260.0, 380.0);

        return Dialog(
          backgroundColor: AppColors.charcoalCardTier2,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.xlAll,
            side: const BorderSide(
              color: AppColors.syndicateCrimson,
              width: 1.5,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SizedBox(
              width: dialogWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    mySeatNumber != null
                        ? 'بطاقتك السرية (مقعد #$mySeatNumber)'
                        : 'بطاقتك السرية',
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxCardHeight),
                      child: RoleCardFace(role: myRole, cacheWidth: 720),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.visibility_off_outlined, size: 18),
                      label: const Text('إخفاء البطاقة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RoomCubit, RoomState>(
      listenWhen: (RoomState previous, RoomState current) =>
          previous.room?.status != current.room?.status &&
          current.room?.status == GameRoomStatus.waiting,
      listener: (BuildContext context, RoomState state) {
        context.read<OnlineGameCubit>().stopWatchingGame();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.obsidianCanvas,
        body: SafeArea(
          child: BlocBuilder<OnlineGameCubit, OnlineGameState>(
            builder: (BuildContext context, OnlineGameState state) {
              final OnlineGameSession? session = state.session;
              if (session == null) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.syndicateCrimson,
                  ),
                );
              }

              final String? currentUid =
                  context.read<ProfileCubit>().state.profile?.uid;
              final bool isHost =
                  currentUid != null && currentUid == session.hostUid;
              final OnlinePlayerSlot? mySlot = currentUid != null
                  ? session.findSlotForUid(currentUid)
                  : null;

              switch (session.phase) {
                case OnlineGamePhase.setup:
                case OnlineGamePhase.cardReveal:
                  return _OnlineCardRevealPhaseView(
                    session: session,
                    mySlot: mySlot,
                    mySecretRole: state.mySecretRole,
                    isSecretCardRevealed: state.isSecretCardRevealed,
                    isHost: isHost,
                    isProcessing: state.isProcessing,
                  );
                case OnlineGamePhase.nightModerator:
                  return _OnlineNightModeratorPhaseView(
                    session: session,
                    mySlot: mySlot,
                    mySecretRole: state.mySecretRole,
                    isHost: isHost,
                    isProcessing: state.isProcessing,
                    onPeekMyCard: () => _showMySecretRolePeekModal(
                      context,
                      state.mySecretRole,
                      mySlot?.seatNumber,
                    ),
                  );
                case OnlineGamePhase.verificationVault:
                case OnlineGamePhase.finished:
                  return _OnlineVerificationVaultPhaseView(
                    session: session,
                    mySlot: mySlot,
                    mySecretRole: state.mySecretRole,
                    isHost: isHost,
                    isProcessing: state.isProcessing,
                    onPeekMyCard: () => _showMySecretRolePeekModal(
                      context,
                      state.mySecretRole,
                      mySlot?.seatNumber,
                    ),
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}

class _OnlineCardRevealPhaseView extends StatelessWidget {
  const _OnlineCardRevealPhaseView({
    required this.session,
    required this.mySlot,
    required this.mySecretRole,
    required this.isSecretCardRevealed,
    required this.isHost,
    required this.isProcessing,
  });

  final OnlineGameSession session;
  final OnlinePlayerSlot? mySlot;
  final GameRole? mySecretRole;
  final bool isSecretCardRevealed;
  final bool isHost;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final OnlineGameCubit cubit = context.read<OnlineGameCubit>();
    final int seatNumber = mySlot?.seatNumber ?? 1;
    final GameRole role = mySecretRole ?? GameRole.regularCitizen;
    final PlayableCard previewCard = PlayableCard(
      id: 'online_my_card_${mySlot?.uid ?? 'me'}',
      index: 0,
      role: role,
      status: isSecretCardRevealed
          ? CardRevealStatus.revealed
          : CardRevealStatus.hidden,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: AppSpacing.md,
          ),
          color: AppColors.charcoalCardTier1,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بطاقتك السرية في الجولة',
                    style: AppTypography.headlineSmall,
                  ),
                  Text(
                    'احذر من كشف شاشتك للاعبين المجاورين',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.syndicateCrimson,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.syndicateCrimson,
                  borderRadius: AppRadius.baseAll,
                ),
                child: Text(
                  'مقعد #$seatNumber',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.pureWhite,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FlipCardWidget(
                      card: previewCard,
                      isLockedByAnotherReveal: false,
                      onTapHidden: cubit.toggleSecretCardVisibility,
                      onTapRevealed: cubit.toggleSecretCardVisibility,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: cubit.toggleSecretCardVisibility,
                        icon: Icon(
                          isSecretCardRevealed
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                        ),
                        label: Text(
                          isSecretCardRevealed
                              ? 'إخفاء بطاقتي السرية'
                              : 'رؤية بطاقتي السرية',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.margin),
          decoration: const BoxDecoration(
            color: AppColors.charcoalCardTier2,
            border: Border(
              top: BorderSide(color: AppColors.borderRaised),
            ),
          ),
          child: isHost
              ? SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: isProcessing
                        ? null
                        : () => cubit.advancePhase(
                              roomId: session.roomId,
                              nextPhase: OnlineGamePhase.nightModerator,
                            ),
                    icon: const Icon(Icons.nights_stay_outlined, size: 20),
                    label: const Text('الانتقال لليلة الأولى'),
                  ),
                )
              : Text(
                  'احفظ دورك وأخفِ بطاقتك... بانتظار الهوست لبدء الليلة الأولى',
                  textAlign: TextAlign.center,
                  style: AppTypography.labelMedium,
                ),
        ),
      ],
    );
  }
}

class _OnlineNightModeratorPhaseView extends StatelessWidget {
  const _OnlineNightModeratorPhaseView({
    required this.session,
    required this.mySlot,
    required this.mySecretRole,
    required this.isHost,
    required this.isProcessing,
    required this.onPeekMyCard,
  });

  final OnlineGameSession session;
  final OnlinePlayerSlot? mySlot;
  final GameRole? mySecretRole;
  final bool isHost;
  final bool isProcessing;
  final VoidCallback onPeekMyCard;

  @override
  Widget build(BuildContext context) {
    final OnlineGameCubit cubit = context.read<OnlineGameCubit>();

    if (isHost) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: NightModeratorScreen(
              onCompleted: () {
                cubit.advancePhase(
                  roomId: session.roomId,
                  nextPhase: OnlineGamePhase.verificationVault,
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.sm,
              AppSpacing.margin,
              AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: AppColors.charcoalCardTier2,
              border: Border(
                top: BorderSide(color: AppColors.borderRaised),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: onPeekMyCard,
                      icon: const Icon(Icons.style_outlined, size: 18),
                      label: const Text('رؤية بطاقتي السرية'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () => cubit.advancePhase(
                                roomId: session.roomId,
                                nextPhase: OnlineGamePhase.verificationVault,
                              ),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('فتح خزنة التحقق'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.margin),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: AppElevation.tier1RestingCard(radius: AppRadius.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.crimsonOverlay,
                      border: Border.all(
                        color: AppColors.syndicateCrimson,
                        width: 1.5,
                      ),
                      boxShadow: const [AppElevation.activeCardGlow],
                    ),
                    child: const Icon(
                      Icons.nights_stay_outlined,
                      size: 40,
                      color: AppColors.syndicateCrimson,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'المدينة نائمة... استمع لتوجيهات الليدر',
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'يعمل الليدر الصوتي الآلي الآن من جهاز الهوست لتوجيه تعارف المافيا في الليلة الأولى.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.mutedSlateSilver,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: onPeekMyCard,
                    icon: const Icon(Icons.visibility_outlined, size: 20),
                    label: const Text('رؤية بطاقتي السرية'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlineVerificationVaultPhaseView extends StatelessWidget {
  const _OnlineVerificationVaultPhaseView({
    required this.session,
    required this.mySlot,
    required this.mySecretRole,
    required this.isHost,
    required this.isProcessing,
    required this.onPeekMyCard,
  });

  final OnlineGameSession session;
  final OnlinePlayerSlot? mySlot;
  final GameRole? mySecretRole;
  final bool isHost;
  final bool isProcessing;
  final VoidCallback onPeekMyCard;

  static const Color _emeraldAccent = Color(0xFF2EC4B6);

  Future<void> _confirmEliminatePlayer(
    BuildContext context,
    OnlinePlayerSlot slot,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('كشف هوية ${slot.displayName} (#${slot.seatNumber})؟'),
          content: Text(
            'سيتم طرد اللاعب رقم ${slot.seatNumber} (${slot.displayName}) وكشف بطاقته السرية أمام جميع أجهزة الغرفة وتحديث ميزان القوى.',
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('تراجع'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('كشف الهوية'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<OnlineGameCubit>().eliminateAndRevealPlayer(
            roomId: session.roomId,
            targetUid: slot.uid,
          );
    }
  }

  Future<void> _showRevealedSlotCardModal(
    BuildContext context,
    OnlinePlayerSlot slot,
  ) async {
    final GameRole? role = slot.revealedRole;
    if (role == null) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierColor: AppColors.backdropScrim,
      builder: (BuildContext dialogContext) {
        final Size screenSize = MediaQuery.sizeOf(dialogContext);
        final double maxCardHeight = screenSize.height * 0.62;
        final double dialogWidth =
            (screenSize.width * 0.82).clamp(260.0, 380.0);

        return Dialog(
          backgroundColor: AppColors.charcoalCardTier2,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.xlAll,
            side: const BorderSide(
              color: AppColors.syndicateCrimson,
              width: 1.5,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SizedBox(
              width: dialogWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'بطاقة ${slot.displayName} (مقعد #${slot.seatNumber})',
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxCardHeight),
                      child: RoleCardFace(role: role, cacheWidth: 720),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('إغلاق البطاقة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final OnlineGameCubit cubit = context.read<OnlineGameCubit>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + AppSpacing.xs,
                ),
                decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.syndicateCrimson,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                'المافيا الأحياء: ${session.aliveMafiaCount}',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.syndicateCrimson,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(
                        color: AppColors.borderResting,
                        thickness: AppElevation.borderWidth,
                        width: AppSpacing.lg,
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.pureWhite,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                'الصالحون الأحياء: ${session.aliveGoodCount}',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.pureWhite,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (session.isFinished) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.charcoalCardTier2,
                    borderRadius: AppRadius.xlAll,
                    border: Border.all(
                      color: session.isMafiaVictory
                          ? AppColors.syndicateCrimson
                          : _emeraldAccent,
                    ),
                    boxShadow: session.isMafiaVictory
                        ? const [AppElevation.activeCardGlow]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        session.isMafiaVictory
                            ? 'سيطرت المافيا على المدينة! انتهت الجولة'
                            : 'انتصر الصالحون! تم القضاء على جميع أفراد المافيا',
                        textAlign: TextAlign.center,
                        style: AppTypography.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        session.isMafiaVictory
                            ? 'تساوى عدد المافيا الأحياء مع الصالحين'
                            : 'نجح المواطنون في كشف وطرد جميع عناصر المافيا',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                      if (isHost) ...[
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: isProcessing
                                ? null
                                : () async {
                                    final bool reset = await cubit
                                        .resetRoomForNewRound(session.roomId);
                                    if (reset && context.mounted) {
                                      Navigator.of(context).maybePop();
                                    }
                                  },
                            icon: const Icon(Icons.replay_rounded, size: 20),
                            label: const Text('جولة جديدة في نفس الغرفة'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: onPeekMyCard,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: Text(
                    mySlot != null
                        ? 'رؤية بطاقتي السرية (مقعد #${mySlot!.seatNumber})'
                        : 'رؤية بطاقتي السرية',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'خزنة التحقق وقائمة مقاعد الطاولة',
                        style: AppTypography.headlineSmall,
                      ),
                      Text(
                        isHost
                            ? 'اضغط على أي لاعب مطرود بالتصويت لكشف بطاقته لجميع الأجهزة'
                            : 'تتحدث حالات الطرد والهويات المكشوفة لحظياً على شاشتك',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              ...session.slots.map(
                (OnlinePlayerSlot slot) {
                  final GameRole? revealed = slot.revealedRole;
                  final bool isMafia = revealed?.team == RoleTeam.mafia;
                  final Color factionColor = isMafia
                      ? AppColors.syndicateCrimson
                      : AppColors.citizensTeam;

                  return Padding(
                    key: ValueKey<String>(slot.uid),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      onTap: () {
                        if (slot.isEliminated && revealed != null) {
                          _showRevealedSlotCardModal(context, slot);
                        } else if (isHost && !session.isFinished) {
                          _confirmEliminatePlayer(context, slot);
                        }
                      },
                      borderRadius: AppRadius.lgAll,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.charcoalCardTier1,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(
                            color: slot.isEliminated
                                ? (revealed != null
                                    ? factionColor.withValues(alpha: 0.7)
                                    : AppColors.deceasedRing)
                                : AppColors.borderResting,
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
                                color: AppColors.obsidianCanvas,
                                border: Border.all(
                                  color: slot.isEliminated
                                      ? AppColors.deceasedRing
                                      : AppColors.syndicateCrimson,
                                  width: 1.4,
                                ),
                              ),
                              child: Text(
                                '#${slot.seatNumber}',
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
                                  Text(
                                    slot.displayName,
                                    style: AppTypography.headlineSmall,
                                  ),
                                  Text(
                                    slot.isEliminated
                                        ? 'مطرود من الطاولة'
                                        : 'على قيد الحياة',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: slot.isEliminated
                                          ? AppColors.mutedSlateSilver
                                          : _emeraldAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (slot.isEliminated && revealed != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 2,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: factionColor.withValues(alpha: 0.15),
                                  borderRadius: AppRadius.baseAll,
                                  border: Border.all(color: factionColor),
                                ),
                                child: Text(
                                  revealed.title,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: factionColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else if (isHost && !session.isFinished)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 2,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.crimsonOverlay,
                                  borderRadius: AppRadius.baseAll,
                                  border: Border.all(
                                    color: AppColors.syndicateCrimson,
                                  ),
                                ),
                                child: Text(
                                  'كشف الهوية',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.pureWhite,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (isHost && !session.isFinished) ...[
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: isProcessing
                        ? null
                        : () async {
                            final bool reset = await cubit
                                .resetRoomForNewRound(session.roomId);
                            if (reset && context.mounted) {
                              Navigator.of(context).maybePop();
                            }
                          },
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('جولة جديدة في نفس الغرفة'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
