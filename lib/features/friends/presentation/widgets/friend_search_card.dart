import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';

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
                    textCapitalization: TextCapitalization.characters,
                    style: AppTypography.headlineSmall,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[a-zA-Z0-9#]'),
                      ),
                      const UpperCaseTextFormatter(),
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'MAF482',
                      prefixIcon: Icon(
                        Icons.tag_rounded,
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
                      return ElevatedButton.icon(
                        onPressed: isSearching ? null : onSearch,
                        icon: const Icon(Icons.search_rounded, size: 20),
                        label: const Text('بحث'),
                      );
                    },
                  ),
                ),
              ],
            ),
            const _SearchResultPreview(),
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
                'إضافة صديق بالكود',
                style: AppTypography.headlineSmall,
              ),
              Text(
                'أدخل كود اللاعب المكون من 6 أحرف وأرقام (مثال: MAF482)',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchResultPreview extends StatelessWidget {
  const _SearchResultPreview();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        FriendsCubit,
        FriendsState,
        ({
          FriendSearchStatus searchStatus,
          PlayerProfile? searchedPlayer,
          String? errorMessage,
        })>(
      selector: (FriendsState state) => (
        searchStatus: state.searchStatus,
        searchedPlayer: state.searchedPlayer,
        errorMessage: state.errorMessage,
      ),
      builder: (BuildContext context, data) {
        if (data.searchedPlayer != null) {
          final PlayerProfile target = data.searchedPlayer!;
          final bool isSending =
              data.searchStatus == FriendSearchStatus.sendingRequest;
          final bool isSent =
              data.searchStatus == FriendSearchStatus.requestSent;

          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: RepaintBoundary(
              child: Container(
                padding:
                    const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
                decoration:
                    AppElevation.tier2RaisedPanel(radius: AppRadius.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.obsidianCanvas,
                            border: Border.all(
                              color: AppColors.syndicateCrimson,
                              width: AppElevation.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.pureWhite,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                target.displayName,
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
                                  '#${target.playerTag}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.pureWhite,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: (isSending || isSent)
                            ? null
                            : () {
                                final PlayerProfile? currentUser = context
                                    .read<ProfileCubit>()
                                    .state
                                    .profile;
                                if (currentUser == null) {
                                  return;
                                }
                                unawaited(HapticFeedback.lightImpact());
                                context
                                    .read<FriendsCubit>()
                                    .sendFriendRequest(
                                      currentUser: currentUser,
                                      targetPlayer: target,
                                    );
                              },
                        icon: Icon(
                          isSent
                              ? Icons.check_circle_outline_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: Text(
                          isSent ? 'تم إرسال الطلب' : 'إرسال طلب صداقة',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (data.searchStatus == FriendSearchStatus.notFound &&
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
