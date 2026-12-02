import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/game_role.dart';

class SetupSectionHeader extends StatelessWidget {
  const SetupSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.trailingBadge,
  });

  final String title;
  final String subtitle;
  final String trailingBadge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.headlineSmall,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
            border: Border.all(
              color: AppColors.borderRaised,
              width: AppElevation.borderWidth,
            ),
          ),
          child: Text(
            trailingBadge,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
        ),
      ],
    );
  }
}

class SetupMandatoryRoleTile extends StatelessWidget {
  const SetupMandatoryRoleTile({
    super.key,
    required this.role,
  });

  final GameRole role;

  @override
  Widget build(BuildContext context) {
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return RepaintBoundary(
      child: Container(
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
            _RoleAvatarThumb(
              imagePath: role.imagePath,
              cornerIndex: role.team.cornerIndex,
              borderColor: factionColor,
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
            const SizedBox(width: AppSpacing.sm),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.charcoalCardTier1,
                borderRadius: AppRadius.baseAll,
                border: Border.all(
                  color: AppColors.borderRaised,
                  width: AppElevation.borderWidth,
                ),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.mutedSlateSilver,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SetupOptionalRoleSwitchTile extends StatelessWidget {
  const SetupOptionalRoleSwitchTile({
    super.key,
    required this.role,
    required this.isSelected,
    required this.isEnabled,
    required this.onToggle,
  });

  final GameRole role;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return RepaintBoundary(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: isEnabled ? 1.0 : 0.45,
        child: InkWell(
          onTap: isEnabled ? onToggle : null,
          borderRadius: AppRadius.lgAll,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.charcoalCardTier1,
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: isSelected
                    ? AppColors.syndicateCrimson
                    : AppColors.borderResting,
                width: AppElevation.borderWidth,
              ),
              boxShadow:
                  isSelected ? const [AppElevation.activeCardGlow] : null,
            ),
            child: Row(
              children: [
                _RoleAvatarThumb(
                  imagePath: role.imagePath,
                  cornerIndex: role.team.cornerIndex,
                  borderColor: factionColor,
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
                const SizedBox(width: AppSpacing.sm),
                Switch(
                  value: isSelected,
                  onChanged: isEnabled ? (_) => onToggle() : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleAvatarThumb extends StatelessWidget {
  const _RoleAvatarThumb({
    required this.imagePath,
    required this.cornerIndex,
    required this.borderColor,
  });

  final String imagePath;
  final String cornerIndex;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.obsidianCanvas,
        borderRadius: AppRadius.baseAll,
        border: Border.all(
          color: borderColor.withValues(alpha: 0.7),
          width: AppElevation.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        imagePath,
        fit: BoxFit.cover,
        cacheWidth: 160,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Center(
          child: Text(
            cornerIndex,
            style: AppTypography.headlineSmall.copyWith(
              color: borderColor,
            ),
          ),
        ),
      ),
    );
  }
}

class SetupStickyDealFooter extends StatelessWidget {
  const SetupStickyDealFooter({
    super.key,
    required this.remainingCitizenCount,
    required this.playerCount,
    required this.onDealCards,
  });

  final int remainingCitizenCount;
  final int playerCount;
  final VoidCallback onDealCards;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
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
                        'المواطنون العاديون: $remainingCitizenCount',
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
                  onPressed: onDealCards,
                  icon: const Icon(Icons.style_rounded, size: 20),
                  label: const Text('توزيع البطاقات'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
