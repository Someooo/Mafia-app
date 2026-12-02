import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../cubit/night_moderator_cubit.dart';
import '../cubit/night_moderator_state.dart';

class NightCountdownSecondsText extends StatelessWidget {
  const NightCountdownSecondsText({super.key});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: BlocSelector<NightModeratorCubit, NightModeratorState, int>(
        selector: (NightModeratorState state) => state.remainingSeconds,
        builder: (BuildContext context, int remainingSeconds) {
          return Text(
            '$remainingSeconds',
            style: AppTypography.displayLarge.copyWith(
              color: AppColors.pureWhite,
            ),
          );
        },
      ),
    );
  }
}

class NightCircularProgressRing extends StatelessWidget {
  const NightCircularProgressRing({
    super.key,
    required this.isMafiaWake,
    required this.activeAccent,
  });

  final bool isMafiaWake;
  final Color activeAccent;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: BlocSelector<NightModeratorCubit, NightModeratorState, double>(
        selector: (NightModeratorState state) => state.phaseProgress,
        builder: (BuildContext context, double phaseProgress) {
          return SizedBox(
            width: 148,
            height: 148,
            child: CircularProgressIndicator(
              value: phaseProgress,
              strokeWidth: 4,
              backgroundColor: AppColors.charcoalCardTier1,
              valueColor: AlwaysStoppedAnimation<Color>(
                isMafiaWake ? AppColors.syndicateCrimson : activeAccent,
              ),
            ),
          );
        },
      ),
    );
  }
}

class NightTopLinearGauge extends StatelessWidget {
  const NightTopLinearGauge({
    super.key,
    required this.isMafiaWake,
  });

  final bool isMafiaWake;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: BlocSelector<NightModeratorCubit, NightModeratorState, double>(
        selector: (NightModeratorState state) => state.phaseProgress,
        builder: (BuildContext context, double phaseProgress) {
          return LinearProgressIndicator(
            value: phaseProgress,
            minHeight: AppSpacing.countdownGaugeHeight,
            backgroundColor: AppColors.charcoalCardTier2,
            valueColor: AlwaysStoppedAnimation<Color>(
              isMafiaWake ? AppColors.syndicateCrimson : AppColors.pureWhite,
            ),
          );
        },
      ),
    );
  }
}

class NightStandbyReadyContent extends StatelessWidget {
  const NightStandbyReadyContent({
    super.key,
    required this.onStartNight,
    required this.onSkipToVault,
  });

  final VoidCallback onStartNight;
  final VoidCallback onSkipToVault;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.margin,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: RepaintBoundary(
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
                        Icons.graphic_eq_rounded,
                        size: 40,
                        color: AppColors.syndicateCrimson,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'اكتمل توزيع الأدوار بنجاح',
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineMedium.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'ضع الهاتف في منتصف الطاولة، وعندما يكون الجميع جاهزاً اضغط لبدء الليلة الأولى',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColors.mutedSlateSilver,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: onStartNight,
                      icon: const Icon(Icons.play_arrow_rounded, size: 24),
                      label: const Text('بدء الليلة الأولى'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: onSkipToVault,
                      icon: const Icon(Icons.skip_next_rounded, size: 20),
                      label: const Text('تخطي والانتقال لخزنة التحقق'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
