import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/services/role_shuffler.dart';

class SetupPlayerCounterPanel extends StatelessWidget {
  const SetupPlayerCounterPanel({
    super.key,
    required this.playerCount,
    required this.canIncrement,
    required this.canDecrement,
    required this.mafiaCount,
    required this.citizensCount,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int playerCount;
  final bool canIncrement;
  final bool canDecrement;
  final int mafiaCount;
  final int citizensCount;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppElevation.tier2RaisedPanel(radius: AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عدد اللاعبين',
                  style: AppTypography.headlineSmall,
                ),
                Text(
                  'الحد المسموح: ${RoleShuffler.minPlayers} - ${RoleShuffler.maxPlayers}',
                  style: AppTypography.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CounterActionButton(
                  icon: Icons.add_rounded,
                  isEnabled: canIncrement,
                  isPrimary: true,
                  tooltip: 'زيادة لاعب',
                  onPressed: onIncrement,
                ),
                Column(
                  children: [
                    Text(
                      '$playerCount',
                      textAlign: TextAlign.center,
                      style: AppTypography.displayLarge.copyWith(
                        color: AppColors.pureWhite,
                      ),
                    ),
                    Text(
                      'لاعبين على الطاولة',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
                _CounterActionButton(
                  icon: Icons.remove_rounded,
                  isEnabled: canDecrement,
                  isPrimary: false,
                  tooltip: 'إنقاص لاعب',
                  onPressed: onDecrement,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(color: AppColors.rosterDivider),
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: _TeamCountIndicator(
                    label: 'فريق المافيا',
                    count: mafiaCount,
                    color: AppColors.syndicateCrimson,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _TeamCountIndicator(
                    label: 'فريق المواطنين',
                    count: citizensCount,
                    color: AppColors.citizensTeam,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterActionButton extends StatelessWidget {
  const _CounterActionButton({
    required this.icon,
    required this.isEnabled,
    required this.isPrimary,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final bool isEnabled;
  final bool isPrimary;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor = isPrimary
        ? (isEnabled
            ? AppColors.syndicateCrimson
            : AppColors.syndicateCrimson.withValues(alpha: 0.25))
        : AppColors.charcoalCardTier1;

    final Color borderColor = isPrimary
        ? (isEnabled ? AppColors.crimsonHoverBorder : Colors.transparent)
        : AppColors.borderRaised;

    return Material(
      color: backgroundColor,
      borderRadius: AppRadius.baseAll,
      child: InkWell(
        onTap: isEnabled ? onPressed : null,
        borderRadius: AppRadius.baseAll,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: AppRadius.baseAll,
            border: Border.all(
              color: borderColor,
              width: AppElevation.borderWidth,
            ),
          ),
          child: Icon(
            icon,
            size: 28,
            color: isEnabled
                ? AppColors.pureWhite
                : AppColors.mutedSlateSilver.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _TeamCountIndicator extends StatelessWidget {
  const _TeamCountIndicator({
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
