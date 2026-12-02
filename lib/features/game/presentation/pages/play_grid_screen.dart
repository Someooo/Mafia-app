import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/playable_card.dart';
import '../cubit/game_cubit.dart';
import '../cubit/game_state.dart';
import '../utils/game_asset_precacher.dart';
import '../widgets/flip_card_widget.dart';
import '../widgets/play_grid_overlays.dart';
import 'night_moderator_screen.dart';
import 'verification_vault_screen.dart';

class PlayGridScreen extends StatefulWidget {
  const PlayGridScreen({super.key});

  @override
  State<PlayGridScreen> createState() => _PlayGridScreenState();
}

class _PlayGridScreenState extends State<PlayGridScreen> {
  bool _hasPrecached = false;
  bool _hasCompletedNightModerator = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPrecached) {
      _hasPrecached = true;
      unawaited(GameAssetPrecacher.precacheAll(context));
    }
  }

  Future<void> _confirmReshuffle(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('إعادة خلط البطاقات؟'),
          content: const Text(
            'سيتم إلغاء التوزيع الحالي وإعادة خلط جميع البطاقات عشوائياً من اللاعب رقم 1 بنفس الإعدادات.',
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('تراجع'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('إعادة خلط'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      context.read<GameCubit>().reshuffle();
    }
  }

  Future<void> _confirmExitRound(BuildContext context) async {
    final bool? shouldExit = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('إنهاء الجولة؟'),
          content: const Text(
            'هل تريد إنهاء الجولة الحالية والعودة للإعدادات؟',
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('متابعة اللعب'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('إنهاء الجولة'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GameCubit, GameState>(
      listenWhen: (GameState previous, GameState current) =>
          previous.isAllCardsClaimed && !current.isAllCardsClaimed,
      listener: (BuildContext context, GameState state) {
        if (!state.isAllCardsClaimed && _hasCompletedNightModerator) {
          setState(() {
            _hasCompletedNightModerator = false;
          });
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (didPop) {
            return;
          }
          unawaited(_confirmExitRound(context));
        },
        child: Scaffold(
          backgroundColor: AppColors.obsidianCanvas,
          body: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                BlocSelector<GameCubit, GameState, bool>(
                  selector: (GameState state) => state.isAllCardsClaimed,
                  builder: (BuildContext context, bool isAllCardsClaimed) {
                    final GameCubit cubit = context.read<GameCubit>();
                    final bool showNightModerator =
                        isAllCardsClaimed && !_hasCompletedNightModerator;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PlayGridHeaderSection(
                          isNightModeratorActive: showNightModerator,
                          onReshufflePressed: () => _confirmReshuffle(context),
                          onBackPressed: () => _confirmExitRound(context),
                        ),
                        if (!showNightModerator) const _DealProgressGauge(),
                        Expanded(
                          child: isAllCardsClaimed
                              ? (showNightModerator
                                  ? NightModeratorScreen(
                                      onCompleted: () {
                                        if (mounted) {
                                          setState(() {
                                            _hasCompletedNightModerator = true;
                                          });
                                        }
                                      },
                                    )
                                  : VerificationVaultView(
                                      onInstantRematch: () {
                                        setState(() {
                                          _hasCompletedNightModerator = false;
                                        });
                                        cubit.startInstantRematch();
                                      },
                                      onReplayNightModerator: () {
                                        setState(() {
                                          _hasCompletedNightModerator = false;
                                        });
                                      },
                                      onReturnToSetup: () =>
                                          _confirmExitRound(context),
                                      onReturnHome: () => Navigator.of(context)
                                          .popUntil(
                                              (Route<dynamic> r) => r.isFirst),
                                    ))
                              : const _CardsGridContent(),
                        ),
                      ],
                    );
                  },
                ),
                const _RevealedRoleOverlaySection(),
                const _PassPhonePrivacyOverlaySection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayGridHeaderSection extends StatelessWidget {
  const _PlayGridHeaderSection({
    required this.isNightModeratorActive,
    required this.onReshufflePressed,
    required this.onBackPressed,
  });

  final bool isNightModeratorActive;
  final VoidCallback onReshufflePressed;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        GameCubit,
        GameState,
        ({
          int remainingCount,
          int totalCount,
          int currentTurnPlayerNumber,
          bool isAllClaimed,
        })>(
      selector: (GameState state) => (
        remainingCount: state.remainingCardsCount,
        totalCount: state.totalCards,
        currentTurnPlayerNumber: state.currentTurnPlayerNumber,
        isAllClaimed: state.isAllCardsClaimed,
      ),
      builder: (BuildContext context, data) {
        return PlayGridHeader(
          remainingCount: data.remainingCount,
          totalCount: data.totalCount,
          currentTurnPlayerNumber: data.currentTurnPlayerNumber,
          isAllClaimed: data.isAllClaimed,
          isNightModeratorActive: isNightModeratorActive,
          onReshufflePressed: onReshufflePressed,
          onBackPressed: onBackPressed,
        );
      },
    );
  }
}

class _DealProgressGauge extends StatelessWidget {
  const _DealProgressGauge();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: BlocSelector<GameCubit, GameState,
          ({int remainingCount, int totalCount})>(
        selector: (GameState state) => (
          remainingCount: state.remainingCardsCount,
          totalCount: state.totalCards,
        ),
        builder: (BuildContext context, data) {
          return LinearProgressIndicator(
            value:
                data.totalCount == 0 ? 0 : data.remainingCount / data.totalCount,
            minHeight: AppSpacing.countdownGaugeHeight,
            backgroundColor: AppColors.charcoalCardTier2,
            valueColor: AlwaysStoppedAnimation<Color>(
              data.remainingCount <= 2
                  ? AppColors.syndicateCrimson
                  : AppColors.mutedSlateSilver,
            ),
          );
        },
      ),
    );
  }
}

class _CardsGridContent extends StatelessWidget {
  const _CardsGridContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CurrentPlayerTurnBanner(),
        Expanded(
          child: BlocSelector<GameCubit, GameState, int>(
            selector: (GameState state) => state.cards.length,
            builder: (BuildContext context, int cardCount) {
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.sm,
                  AppSpacing.margin,
                  AppSpacing.lg,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppSpacing.gutter,
                  crossAxisSpacing: AppSpacing.gutter,
                  childAspectRatio: FlipCardWidget.cardAspectRatio,
                ),
                itemCount: cardCount,
                itemBuilder: (BuildContext context, int index) {
                  return _PlayGridCardCell(
                    key: ValueKey<int>(index),
                    index: index,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CurrentPlayerTurnBanner extends StatelessWidget {
  const _CurrentPlayerTurnBanner();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState,
        ({int currentTurnPlayerNumber, bool hasRevealedCard})>(
      selector: (GameState state) => (
        currentTurnPlayerNumber: state.currentTurnPlayerNumber,
        hasRevealedCard: state.hasRevealedCard,
      ),
      builder: (BuildContext context, data) {
        return RepaintBoundary(
          child: Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.charcoalCardTier2,
              borderRadius: AppRadius.baseAll,
              border: Border.all(
                color: AppColors.syndicateCrimson,
                width: AppElevation.borderWidth,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.syndicateCrimson,
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Text(
                        '#${data.currentTurnPlayerNumber}',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'دور اللاعب رقم ${data.currentTurnPlayerNumber}',
                      style: AppTypography.labelLarge,
                    ),
                  ],
                ),
                Text(
                  data.hasRevealedCard
                      ? 'بطاقة قيد المعاينة...'
                      : 'احفظ رقمك واسحب بطاقة',
                  style: AppTypography.labelMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlayGridCardCell extends StatelessWidget {
  const _PlayGridCardCell({
    super.key,
    required this.index,
  });

  final int index;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState,
        ({PlayableCard? card, bool isLockedByAnother})>(
      selector: (GameState state) {
        if (index < 0 || index >= state.cards.length) {
          return (card: null, isLockedByAnother: false);
        }
        return (
          card: state.cards[index],
          isLockedByAnother:
              state.hasRevealedCard && state.revealedCardIndex != index,
        );
      },
      builder: (BuildContext context, data) {
        final PlayableCard? card = data.card;
        if (card == null) {
          return const SizedBox.shrink();
        }
        final GameCubit cubit = context.read<GameCubit>();
        return FlipCardWidget(
          key: ValueKey<String>(card.id),
          card: card,
          isLockedByAnotherReveal: data.isLockedByAnother,
          onTapHidden: () => cubit.revealCard(index),
          onTapRevealed: () => cubit.claimAndHideCard(index),
        );
      },
    );
  }
}

class _RevealedRoleOverlaySection extends StatelessWidget {
  const _RevealedRoleOverlaySection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        GameCubit,
        GameState,
        ({
          PlayableCard? revealedCard,
          int? revealedIndex,
          int playerNumber,
        })>(
      selector: (GameState state) => (
        revealedCard: state.revealedCard,
        revealedIndex: state.revealedCardIndex,
        playerNumber: state.currentTurnPlayerNumber,
      ),
      builder: (BuildContext context, data) {
        if (data.revealedCard == null || data.revealedIndex == null) {
          return const SizedBox.shrink();
        }
        return RevealedRoleOverlay(
          card: data.revealedCard!,
          playerNumber: data.playerNumber,
          onClaimAndHide: () =>
              context.read<GameCubit>().claimAndHideCard(data.revealedIndex!),
        );
      },
    );
  }
}

class _PassPhonePrivacyOverlaySection extends StatelessWidget {
  const _PassPhonePrivacyOverlaySection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState,
        ({bool showOverlay, int nextPlayerNumber})>(
      selector: (GameState state) => (
        showOverlay: state.showPassPhoneOverlay,
        nextPlayerNumber: state.currentTurnPlayerNumber,
      ),
      builder: (BuildContext context, data) {
        if (!data.showOverlay) {
          return const SizedBox.shrink();
        }
        return PassPhonePrivacyOverlay(
          nextPlayerNumber: data.nextPlayerNumber,
          onContinue: context.read<GameCubit>().dismissPassPhoneOverlay,
        );
      },
    );
  }
}
