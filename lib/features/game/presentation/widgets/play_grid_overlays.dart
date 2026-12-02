import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/game_role.dart';
import '../../domain/entities/playable_card.dart';
import 'flip_card_widget.dart';

class PlayGridHeader extends StatelessWidget {
  const PlayGridHeader({
    super.key,
    required this.remainingCount,
    required this.totalCount,
    required this.currentTurnPlayerNumber,
    required this.isAllClaimed,
    this.isNightModeratorActive = false,
    required this.onReshufflePressed,
    required this.onBackPressed,
  });

  final int remainingCount;
  final int totalCount;
  final int currentTurnPlayerNumber;
  final bool isAllClaimed;
  final bool isNightModeratorActive;
  final VoidCallback onReshufflePressed;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    final String headerTitle = isNightModeratorActive
        ? 'الليدر الآلي — الليلة الأولى'
        : (isAllClaimed
            ? 'خزنة التحقق من الهوية'
            : 'البطاقات المتبقية: $remainingCount من $totalCount');

    final String headerSubtitle = isNightModeratorActive
        ? 'توجيه صوتي وبصري آلي لتعارف المافيا في الليلة الأولى'
        : (isAllClaimed
            ? 'جميع البطاقات موزعة ومربوطة بأرقام اللاعبين'
            : 'دور اللاعب رقم $currentTurnPlayerNumber • اختر بطاقة عشوائياً');

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.margin,
          vertical: AppSpacing.sm + AppSpacing.xs,
        ),
        color: AppColors.charcoalCardTier1,
        child: Row(
          children: [
            IconButton(
              onPressed: onBackPressed,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              tooltip: 'رجوع',
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headerTitle,
                    style: AppTypography.headlineSmall,
                  ),
                  Text(
                    headerSubtitle,
                    style: AppTypography.labelSmall.copyWith(
                      color: isAllClaimed && !isNightModeratorActive
                          ? AppColors.mutedSlateSilver
                          : AppColors.syndicateCrimson,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onReshufflePressed,
              icon: const Icon(Icons.shuffle_rounded, size: 16),
              label: const Text('إعادة خلط'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RevealedRoleOverlay extends StatelessWidget {
  const RevealedRoleOverlay({
    super.key,
    required this.card,
    required this.playerNumber,
    required this.onClaimAndHide,
  });

  final PlayableCard card;
  final int playerNumber;
  final VoidCallback onClaimAndHide;

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final double spotlightWidth =
        (screenSize.width * 0.78).clamp(240.0, 360.0);
    final double maxCardHeight = screenSize.height * 0.62;

    final GameRole role = card.role;
    final bool isMafia = role.team == RoleTeam.mafia;
    final Color factionColor =
        isMafia ? AppColors.syndicateCrimson : AppColors.citizensTeam;

    return RepaintBoundary(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppElevation.backdropBlurSigma,
          sigmaY: AppElevation.backdropBlurSigma,
        ),
        child: ColoredBox(
          color: AppColors.backdropScrim,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
                vertical: AppSpacing.md,
              ),
              child: SizedBox(
                width: spotlightWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: AppElevation.tier2RaisedPanel(
                        radius: AppRadius.base,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: factionColor.withValues(alpha: 0.15),
                              borderRadius: AppRadius.smAll,
                              border: Border.all(color: factionColor),
                            ),
                            child: Text(
                              '${role.team.cornerIndex} ${role.team.suitSymbol}  ${role.team.arabicLabel}',
                              style: AppTypography.labelMedium.copyWith(
                                color: factionColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            'اللاعب رقم #$playerNumber',
                            style: AppTypography.labelLarge.copyWith(
                              color: AppColors.pureWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: spotlightWidth,
                          maxHeight: maxCardHeight,
                        ),
                        child: SpotlightRoleFlipCard(
                          role: role,
                          onTap: onClaimAndHide,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: onClaimAndHide,
                        icon: const Icon(
                          Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        label: const Text('فهمت — اضغط للإخفاء'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PassPhonePrivacyOverlay extends StatelessWidget {
  const PassPhonePrivacyOverlay({
    super.key,
    required this.nextPlayerNumber,
    required this.onContinue,
  });

  final int nextPlayerNumber;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ColoredBox(
        color: AppColors.obsidianCanvas.withValues(alpha: 0.96),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: AppElevation.tier2RaisedPanel(radius: AppRadius.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.crimsonOverlay,
                          border: Border.all(
                            color: AppColors.syndicateCrimson,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.screen_share_outlined,
                          color: AppColors.syndicateCrimson,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.crimsonOverlay,
                          borderRadius: AppRadius.baseAll,
                          border: Border.all(color: AppColors.syndicateCrimson),
                        ),
                        child: Text(
                          'دور اللاعب رقم $nextPlayerNumber',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.pureWhite,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'مرر الهاتف للاعب التالي',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'مرر الهاتف للاعب رقم $nextPlayerNumber لفتح بطاقة عشوائية',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.mutedSlateSilver,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: onContinue,
                        icon: const Icon(Icons.fingerprint_rounded, size: 22),
                        label: Text('أنا اللاعب رقم $nextPlayerNumber - متابعة'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
