import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../cubit/night_moderator_cubit.dart';
import '../cubit/night_moderator_state.dart';
import '../widgets/night_moderator_widgets.dart';

class NightModeratorScreen extends StatelessWidget {
  const NightModeratorScreen({
    super.key,
    this.onCompleted,
    this.audioPlayer,
  });

  final VoidCallback? onCompleted;
  final NightAudioPlayer? audioPlayer;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NightModeratorCubit>(
      create: (_) => NightModeratorCubit(audioPlayer: audioPlayer),
      child: _NightModeratorView(onCompleted: onCompleted),
    );
  }
}

class _NightModeratorView extends StatefulWidget {
  const _NightModeratorView({this.onCompleted});

  final VoidCallback? onCompleted;

  @override
  State<_NightModeratorView> createState() => _NightModeratorViewState();
}

class _NightModeratorViewState extends State<_NightModeratorView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  bool _didTriggerCompletion = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleCompleted() {
    if (_didTriggerCompletion || !mounted) {
      return;
    }
    _didTriggerCompletion = true;
    if (widget.onCompleted != null) {
      widget.onCompleted!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NightModeratorCubit, NightModeratorState>(
      listenWhen: (NightModeratorState previous, NightModeratorState current) =>
          !previous.isCompleted &&
          (current.isCompleted || current.phase == NightOnePhase.completed),
      listener: (BuildContext context, NightModeratorState state) {
        if (state.isCompleted || state.phase == NightOnePhase.completed) {
          _handleCompleted();
        }
      },
      buildWhen: (NightModeratorState previous, NightModeratorState current) =>
          previous.phase != current.phase,
      builder: (BuildContext context, NightModeratorState state) {
        final NightModeratorCubit cubit = context.read<NightModeratorCubit>();
        final NightOnePhase phase = state.phase;

        if (phase == NightOnePhase.standby) {
          return NightStandbyReadyContent(
            onStartNight: cubit.startNightSequence,
            onSkipToVault: cubit.skipNightModerator,
          );
        }

        final bool isMafiaWake = phase == NightOnePhase.mafiaWake;
        final bool isMorning = phase == NightOnePhase.everyoneWake;
        final Color activeAccent = isMafiaWake
            ? AppColors.syndicateCrimson
            : (isMorning ? AppColors.citizensTeam : AppColors.mutedSlateSilver);

        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (BuildContext context, Widget? _) {
                  final double pulseAlpha = isMafiaWake
                      ? (0.14 + (_pulseAnimation.value * 0.22))
                      : (isMorning ? 0.12 : 0.04);

                  return IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.15),
                          radius: 0.95,
                          colors: [
                            (isMafiaWake
                                    ? AppColors.syndicateCrimson
                                    : activeAccent)
                                .withValues(alpha: pulseAlpha),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NightTopLinearGauge(isMafiaWake: isMafiaWake),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.margin,
                      vertical: AppSpacing.lg,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm + 4,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.charcoalCardTier2,
                                    borderRadius: AppRadius.baseAll,
                                    border: Border.all(
                                      color: isMafiaWake
                                          ? AppColors.syndicateCrimson
                                          : AppColors.borderRaised,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.record_voice_over_outlined,
                                        size: 16,
                                        color: isMafiaWake
                                            ? AppColors.syndicateCrimson
                                            : AppColors.pureWhite,
                                      ),
                                      const SizedBox(width: AppSpacing.xs + 2),
                                      Text(
                                        'الليدر الآلي • الليلة الأولى',
                                        style:
                                            AppTypography.labelMedium.copyWith(
                                          color: AppColors.pureWhite,
                                        ),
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
                                    color: AppColors.charcoalCardTier1,
                                    borderRadius: AppRadius.baseAll,
                                    border: Border.all(
                                      color: AppColors.borderResting,
                                    ),
                                  ),
                                  child: Text(
                                    'مرحلة ${phase.stepNumber} من ${NightOnePhase.totalSteps}',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: activeAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Center(
                              child: RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _pulseAnimation,
                                  builder:
                                      (BuildContext context, Widget? child) {
                                    final double glowSpread = isMafiaWake
                                        ? (4.0 + (_pulseAnimation.value * 12.0))
                                        : 0.0;
                                    final double glowBlur = isMafiaWake
                                        ? (16.0 +
                                            (_pulseAnimation.value * 16.0))
                                        : 12.0;

                                    return Container(
                                      width: 168,
                                      height: 168,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.charcoalCardTier2,
                                        border: Border.all(
                                          color: isMafiaWake
                                              ? AppColors.syndicateCrimson
                                              : AppColors.borderRaised,
                                          width: isMafiaWake ? 2.0 : 1.0,
                                        ),
                                        boxShadow: isMafiaWake
                                            ? [
                                                BoxShadow(
                                                  color: AppColors.crimsonGlow,
                                                  blurRadius: glowBlur,
                                                  spreadRadius: glowSpread,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      NightCircularProgressRing(
                                        isMafiaWake: isMafiaWake,
                                        activeAccent: activeAccent,
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _iconForPhase(phase),
                                            size: 28,
                                            color: isMafiaWake
                                                ? AppColors.syndicateCrimson
                                                : AppColors.pureWhite,
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.xs,
                                          ),
                                          const NightCountdownSecondsText(),
                                          Text(
                                            'ثانية',
                                            style: AppTypography.labelSmall,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: isMafiaWake
                                  ? AppElevation.tier3ActiveTarget(
                                      radius: AppRadius.xl,
                                    )
                                  : AppElevation.tier2RaisedPanel(
                                      radius: AppRadius.xl,
                                    ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    phase.title,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.labelLarge.copyWith(
                                      color: isMafiaWake
                                          ? AppColors.syndicateCrimson
                                          : activeAccent,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    phase.instruction,
                                    textAlign: TextAlign.center,
                                    style:
                                        AppTypography.headlineMedium.copyWith(
                                      color: AppColors.pureWhite,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: NightOnePhase.activePhases.map(
                                (NightOnePhase item) {
                                  final bool isCurrent = item == phase;
                                  final bool isPassed =
                                      item.stepNumber < phase.stepNumber;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    width: isCurrent ? 28 : 10,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      borderRadius: AppRadius.fullAll,
                                      color: isCurrent
                                          ? AppColors.syndicateCrimson
                                          : (isPassed
                                              ? AppColors.pureWhite
                                              : AppColors.borderRaised),
                                    ),
                                  );
                                },
                              ).toList(),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: OutlinedButton.icon(
                                      onPressed: cubit.replayCurrentPhaseAudio,
                                      icon: const Icon(
                                        Icons.volume_up_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('إعادة الصوت'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: OutlinedButton.icon(
                                      onPressed: cubit.restartNightModerator,
                                      icon: const Icon(
                                        Icons.restart_alt_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('إعادة من البداية'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: cubit.skipNightModerator,
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  size: 22,
                                ),
                                label: const Text('تخطي'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  IconData _iconForPhase(NightOnePhase phase) {
    switch (phase) {
      case NightOnePhase.standby:
        return Icons.mic_none_rounded;
      case NightOnePhase.everyoneSleep:
        return Icons.nights_stay_outlined;
      case NightOnePhase.mafiaWake:
        return Icons.visibility_outlined;
      case NightOnePhase.mafiaSleep:
        return Icons.visibility_off_outlined;
      case NightOnePhase.everyoneWake:
      case NightOnePhase.completed:
        return Icons.wb_sunny_outlined;
    }
  }
}
