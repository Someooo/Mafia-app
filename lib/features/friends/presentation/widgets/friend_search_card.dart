import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/player_tag_validator.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';
import 'friend_tile.dart';
import 'user_moderation_dialogs.dart';

class UpperCaseTextFormatter extends TextInputFormatter {
  const UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

class FriendSearchCard extends StatelessWidget {
  const FriendSearchCard({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSearch,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SearchCardHeader(),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    maxLength: PlayerTagValidator.maxSearchQueryLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    textAlign: TextAlign.right,
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColors.pureWhite,
                    ),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        PlayerTagValidator.maxSearchQueryLength,
                      ),
                    ],
                    buildCounter: (
                      BuildContext context, {
                      required int currentLength,
                      required bool isFocused,
                      required int? maxLength,
                    }) =>
                        null,
                    decoration: const InputDecoration(
                      hintText:
                          'ابحث باسم اللاعب أو الكود (مثل: sami أو MAF482)',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: AppColors.syndicateCrimson,
                      ),
                    ),
                    onSubmitted: (_) => onSearch(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 52,
                  child: BlocSelector<FriendsCubit, FriendsState, bool>(
                    selector: (FriendsState state) => state.isSearching,
                    builder: (BuildContext context, bool isSearching) {
                      return ElevatedButton(
                        onPressed: isSearching ? null : onSearch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.syndicateCrimson,
                          disabledBackgroundColor:
                              AppColors.syndicateCrimson.withValues(alpha: 0.7),
                          foregroundColor: AppColors.pureWhite,
                          disabledForegroundColor: AppColors.pureWhite,
                        ),
                        child: isSearching
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.pureWhite,
                                ),
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.search_rounded, size: 20),
                                  SizedBox(width: AppSpacing.xs),
                                  Text('بحث'),
                                ],
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const _SearchResultsSection(),
          ],
        ),
      ),
    );
  }
}

class _SearchCardHeader extends StatelessWidget {
  const _SearchCardHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.crimsonOverlay,
            border: Border.all(
              color: AppColors.syndicateCrimson,
              width: AppElevation.borderWidth,
            ),
          ),
          child: const Icon(
            Icons.person_search_outlined,
            color: AppColors.syndicateCrimson,
            size: 18,
          ),
        ),
        const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'البحث عن أصدقاء',
                style: AppTypography.headlineSmall,
              ),
              Text(
                'ابحث باسم اللاعب أو كود الهوية لإضافة أصدقاء جدد',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchResultsSection extends StatelessWidget {
  const _SearchResultsSection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        FriendsCubit,
        FriendsState,
        ({
          FriendSearchStatus searchStatus,
          List<PlayerProfile> searchResults,
          String? errorMessage,
        })>(
      selector: (FriendsState state) => (
        searchStatus: state.searchStatus,
        searchResults: state.searchResults,
        errorMessage: state.errorMessage,
      ),
      builder: (BuildContext context, data) {
        if (data.searchStatus == FriendSearchStatus.searching) {
          return const Padding(
            padding: EdgeInsets.only(top: AppSpacing.md),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.syndicateCrimson,
                ),
              ),
            ),
          );
        }

        if (data.searchResults.isNotEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'نتائج البحث (${data.searchResults.length})',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.mutedSlateSilver,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...data.searchResults.map(
                  (PlayerProfile player) => Padding(
                    key: ValueKey<String>('search_result_${player.uid}'),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _SearchResultTile(player: player),
                  ),
                ),
              ],
            ),
          );
        }

        if ((data.searchStatus == FriendSearchStatus.notFound ||
                data.searchStatus == FriendSearchStatus.error) &&
            data.errorMessage != null) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              data.errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.syndicateCrimson,
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.player});

  final PlayerProfile player;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 4,
        ),
        decoration: AppElevation.tier2RaisedPanel(radius: AppRadius.lg),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: player.isOnline
                    ? FriendTile.onlineDotColor
                    : FriendTile.offlineDotColor,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headlineSmall,
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.syndicateCrimson,
                      borderRadius: AppRadius.baseAll,
                    ),
                    child: Text(
                      '#${player.playerTag}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.pureWhite,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _SearchResultActionButton(player: player),
            UserModerationMenu(
              key: ValueKey<String>('search_menu_${player.uid}'),
              targetUid: player.uid,
              targetName: player.displayName,
              targetTag: player.playerTag,
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResultActionButton extends StatelessWidget {
  const _SearchResultActionButton({required this.player});

  final PlayerProfile player;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        FriendsCubit,
        FriendsState,
        ({
          bool isFriend,
          bool isSending,
          bool hasSent,
        })>(
      selector: (FriendsState state) => (
        isFriend: state.isFriend(player.uid),
        isSending: state.isSendingRequestTo(player.uid),
        hasSent: state.hasSentRequestTo(player.uid),
      ),
      builder: (BuildContext context, status) {
        if (status.isFriend) {
          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.charcoalCardTier1,
              borderRadius: AppRadius.baseAll,
              border: Border.all(
                color: FriendTile.onlineDotColor,
                width: AppElevation.borderWidth,
              ),
            ),
            child: Text(
              'صديق بالفعل',
              style: AppTypography.labelSmall.copyWith(
                color: FriendTile.onlineDotColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }

        if (status.hasSent) {
          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.charcoalCardTier1,
              borderRadius: AppRadius.baseAll,
              border: Border.all(
                color: AppColors.borderRaised,
                width: AppElevation.borderWidth,
              ),
            ),
            child: Text(
              'تم الإرسال',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.mutedSlateSilver,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }

        return SizedBox(
          height: 38,
          child: ElevatedButton(
            onPressed: status.isSending
                ? null
                : () {
                    final PlayerProfile? currentUser =
                        context.read<ProfileCubit>().state.profile;
                    if (currentUser == null) {
                      return;
                    }
                    unawaited(HapticFeedback.lightImpact());
                    context.read<FriendsCubit>().sendFriendRequest(
                          currentUser: currentUser,
                          targetPlayer: player,
                        );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.syndicateCrimson,
              disabledBackgroundColor:
                  AppColors.syndicateCrimson.withValues(alpha: 0.7),
              foregroundColor: AppColors.pureWhite,
              disabledForegroundColor: AppColors.pureWhite,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
              ),
            ),
            child: status.isSending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.pureWhite,
                    ),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_add_alt_1_rounded, size: 16),
                      SizedBox(width: AppSpacing.xs),
                      Text('إرسال طلب'),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
