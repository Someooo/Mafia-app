import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/game_role.dart';

class LiveFactionBalanceBar extends StatelessWidget {
  const LiveFactionBalanceBar({
    super.key,
    required this.aliveMafiaCount,
    required this.aliveCitizensCount,
  });

  final int aliveMafiaCount;
  final int aliveCitizensCount;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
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
                        'المافيا الأحياء: $aliveMafiaCount',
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
                        'الصالحون الأحياء: $aliveCitizensCount',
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
    );
  }
}

class WinConditionBanner extends StatelessWidget {
  const WinConditionBanner({
    super.key,
    required this.isMafiaVictory,
    required this.title,
    required this.subtitle,
    required this.onInstantRematch,
  });

  final bool isMafiaVictory;
  final String title;
  final String subtitle;
  final VoidCallback onInstantRematch;

  static const Color _emeraldAccent = Color(0xFF2EC4B6);

  @override
  Widget build(BuildContext context) {
    final Color borderColor =
        isMafiaVictory ? AppColors.syndicateCrimson : _emeraldAccent;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.charcoalCardTier2,
          borderRadius: AppRadius.xlAll,
          border: Border.all(
            color: borderColor,
            width: AppElevation.borderWidth,
          ),
          boxShadow: isMafiaVictory
              ? const [AppElevation.activeCardGlow]
              : [
                  BoxShadow(
                    color: _emeraldAccent.withValues(alpha: 0.22),
                    blurRadius: 16.0,
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: borderColor.withValues(alpha: 0.16),
                    border: Border.all(
                      color: borderColor,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isMafiaVictory
                        ? Icons.local_fire_department_rounded
                        : Icons.emoji_events_outlined,
                    color: borderColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.headlineSmall.copyWith(
                          color: AppColors.pureWhite,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: isMafiaVictory
                              ? AppColors.primary
                              : AppColors.pureWhite.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: onInstantRematch,
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: const Text('جولة جديدة (إعادة خلط فورية)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EliminatedPlayerChip extends StatelessWidget {
  const EliminatedPlayerChip({
    super.key,
    required this.playerNum,
    required this.role,
    required this.onTap,
  });

  final int playerNum;
  final GameRole role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.baseAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.charcoalCardTier1,
            borderRadius: AppRadius.baseAll,
            border: Border.all(
              color: factionColor.withValues(alpha: 0.65),
              width: AppElevation.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'لاعب #$playerNum',
                style: AppTypography.labelLarge,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '•',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.mutedSlateSilver,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                role.title,
                style: AppTypography.labelLarge.copyWith(
                  color: factionColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
