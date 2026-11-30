import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../game/domain/entities/game_role.dart';
import '../../../game/presentation/widgets/role_guide_sheet.dart';
import '../../../room/domain/entities/game_room.dart';
import '../cubit/online_game_cubit.dart';
import '../cubit/online_game_state.dart';
import 'online_game_screen.dart';

class OnlineRoleSetupScreen extends StatelessWidget {
  const OnlineRoleSetupScreen({
    super.key,
    required this.room,
  });

  final GameRoom room;

  Future<void> _handleDealCards(BuildContext context) async {
    unawaited(HapticFeedback.mediumImpact());
    final OnlineGameCubit cubit = context.read<OnlineGameCubit>();
    final bool started = await cubit.startOnlineRound(room: room);
    if (!context.mounted) {
      return;
    }
    if (started) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OnlineGameScreen(roomId: room.roomId),
        ),
      );
    } else if (cubit.state.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoalCardTier2,
            behavior: SnackBarBehavior.floating,
            content: Text(
              cubit.state.errorMessage!,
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
    final int playerCount = room.participants.length;

    return Scaffold(
      backgroundColor: AppColors.obsidianCanvas,
      appBar: AppBar(
        title: Text('إعداد أدوار الغرفة (#${room.roomCode})'),
        actions: [
          IconButton(
            onPressed: () => RoleGuideSheet.show(context),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'دليل الأدوار',
          ),
        ],
      ),
      body: Column(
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
                _OnlinePlayerCountHeader(playerCount: playerCount),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الأدوار الإجبارية',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '٤ أدوار أساسية ثابتة في كل جولة',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.charcoalCardTier2,
                        borderRadius: AppRadius.baseAll,
                        border: Border.all(color: AppColors.borderRaised),
                      ),
                      child: Text(
                        '${GameRole.mandatoryRoles.length}',
                        style: AppTypography.labelLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                ...GameRole.mandatoryRoles.map(
                  (GameRole role) => Padding(
                    key: ValueKey<String>('online_mandatory_${role.id}'),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _OnlineMandatoryRoleTile(role: role),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                BlocSelector<OnlineGameCubit, OnlineGameState, int>(
                  selector: (OnlineGameState state) =>
                      state.selectedOptionalCount,
                  builder: (BuildContext context, int selectedCount) {
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الأدوار الاختيارية',
                                style: AppTypography.headlineSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'فعّل الأدوار الإضافية حسب تكتيك المجموعة',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.charcoalCardTier2,
                            borderRadius: AppRadius.baseAll,
                            border: Border.all(color: AppColors.borderRaised),
                          ),
                          child: Text(
                            '$selectedCount',
                            style: AppTypography.labelLarge,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                ...GameRole.optionalRoles.map(
                  (GameRole role) => Padding(
                    key: ValueKey<String>('online_optional_${role.id}'),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _OnlineOptionalRoleTile(
                      role: role,
                      playerCount: playerCount,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _OnlineDealFooter(
            playerCount: playerCount,
            onDealCards: () => _handleDealCards(context),
          ),
        ],
      ),
    );
  }
}

class _OnlinePlayerCountHeader extends StatelessWidget {
  const _OnlinePlayerCountHeader({required this.playerCount});

  final int playerCount;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        OnlineGameCubit,
        OnlineGameState,
        ({
          int mafiaCount,
          int citizensCount,
        })>(
      selector: (OnlineGameState state) => (
        mafiaCount: state.totalMafiaCount(playerCount),
        citizensCount: state.totalCitizensCount(playerCount),
      ),
      builder: (BuildContext context, data) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppElevation.tier2RaisedPanel(radius: AppRadius.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'عدد اللاعبين في الغرفة',
                    style: AppTypography.headlineSmall,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.syndicateCrimson,
                      borderRadius: AppRadius.baseAll,
                    ),
                    child: Text(
                      '$playerCount لاعبين',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.pureWhite,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _OnlineTeamIndicator(
                      label: 'فريق المافيا',
                      count: data.mafiaCount,
                      color: AppColors.syndicateCrimson,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _OnlineTeamIndicator(
                      label: 'فريق المواطنين',
                      count: data.citizensCount,
                      color: AppColors.citizensTeam,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OnlineTeamIndicator extends StatelessWidget {
  const _OnlineTeamIndicator({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.charcoalCardTier1,
        borderRadius: AppRadius.baseAll,
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: AppElevation.borderWidth,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
          Text(
            '$count',
            style: AppTypography.labelLarge.copyWith(
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnlineMandatoryRoleTile extends StatelessWidget {
  const _OnlineMandatoryRoleTile({required this.role});

  final GameRole role;

  @override
  Widget build(BuildContext context) {
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.charcoalCardTier2,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: AppColors.borderResting,
          width: AppElevation.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.obsidianCanvas,
              borderRadius: AppRadius.baseAll,
              border: Border.all(
                color: factionColor.withValues(alpha: 0.7),
                width: AppElevation.borderWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              role.imagePath,
              fit: BoxFit.cover,
              cacheWidth: 160,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  role.team.cornerIndex,
                  style: AppTypography.headlineSmall.copyWith(
                    color: factionColor,
                  ),
                ),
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
                    Text(
                      role.title,
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: factionColor.withValues(alpha: 0.14),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Text(
                        role.team.arabicLabel,
                        style: AppTypography.labelSmall.copyWith(
                          color: factionColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  role.description,
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: AppColors.mutedSlateSilver,
          ),
        ],
      ),
    );
  }
}

class _OnlineOptionalRoleTile extends StatelessWidget {
  const _OnlineOptionalRoleTile({
    required this.role,
    required this.playerCount,
  });

  final GameRole role;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return BlocSelector<OnlineGameCubit, OnlineGameState,
        ({bool isSelected, bool isEnabled})>(
      selector: (OnlineGameState state) => (
        isSelected: state.selectedOptionalRoleIds.contains(role.id),
        isEnabled: state.canToggleOptionalRole(role.id, playerCount),
      ),
      builder: (BuildContext context, data) {
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: data.isEnabled ? 1.0 : 0.45,
          child: InkWell(
            onTap: data.isEnabled
                ? () => context
                    .read<OnlineGameCubit>()
                    .toggleOptionalRole(role.id, playerCount)
                : null,
            borderRadius: AppRadius.lgAll,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppColors.charcoalCardTier1,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: data.isSelected
                      ? AppColors.syndicateCrimson
                      : AppColors.borderResting,
                  width: AppElevation.borderWidth,
                ),
                boxShadow:
                    data.isSelected ? const [AppElevation.activeCardGlow] : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.obsidianCanvas,
                      borderRadius: AppRadius.baseAll,
                      border: Border.all(
                        color: factionColor.withValues(alpha: 0.7),
                        width: AppElevation.borderWidth,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      role.imagePath,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          role.team.cornerIndex,
                          style: AppTypography.headlineSmall.copyWith(
                            color: factionColor,
                          ),
                        ),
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
                            Text(
                              role.title,
                              style: AppTypography.headlineSmall,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: factionColor.withValues(alpha: 0.14),
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Text(
                                role.team.arabicLabel,
                                style: AppTypography.labelSmall.copyWith(
                                  color: factionColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          role.description,
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: data.isSelected,
                    onChanged: data.isEnabled
                        ? (_) => context
                            .read<OnlineGameCubit>()
                            .toggleOptionalRole(role.id, playerCount)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnlineDealFooter extends StatelessWidget {
  const _OnlineDealFooter({
    required this.playerCount,
    required this.onDealCards,
  });

  final int playerCount;
  final VoidCallback onDealCards;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        OnlineGameCubit,
        OnlineGameState,
        ({
          int remainingCitizens,
          bool isProcessing,
        })>(
      selector: (OnlineGameState state) => (
        remainingCitizens: state.remainingCitizenCount(playerCount),
        isProcessing: state.isProcessing,
      ),
      builder: (BuildContext context, data) {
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.people_alt_outlined,
                          size: 18,
                          color: AppColors.citizensTeam,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'المواطنون العاديون: ${data.remainingCitizens}',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.pureWhite,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'المجموع: $playerCount بطاقات',
                      style: AppTypography.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: data.isProcessing ? null : onDealCards,
                    icon: const Icon(Icons.style_rounded, size: 20),
                    label: Text(
                      data.isProcessing
                          ? 'جاري توزيع البطاقات...'
                          : 'توزيع البطاقات',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
