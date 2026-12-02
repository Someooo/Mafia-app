import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/blocked_user.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';

class BlockedUsersSheet extends StatelessWidget {
  const BlockedUsersSheet({super.key});

  static Future<void> show(BuildContext context) async {
    final FriendsCubit friendsCubit = context.read<FriendsCubit>();
    final ProfileCubit profileCubit = context.read<ProfileCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.charcoalCardTier2,
      barrierColor: AppColors.backdropScrim,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<FriendsCubit>.value(value: friendsCubit),
          BlocProvider<ProfileCubit>.value(value: profileCubit),
        ],
        child: const BlockedUsersSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.md,
          AppSpacing.margin,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderRaised,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المحظورون',
                        style: AppTypography.headlineMedium,
                      ),
                      Text(
                        'اللاعبون الذين قمت بحظرهم من إرسال الطلبات والدعوات',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.mutedSlateSilver,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(color: AppColors.rosterDivider),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: BlocSelector<
                  FriendsCubit,
                  FriendsState,
                  ({
                    List<BlockedUser> blockedUsers,
                    bool isProcessing,
                  })>(
                selector: (FriendsState state) => (
                  blockedUsers: state.blockedUsers,
                  isProcessing: state.isProcessingAction,
                ),
                builder: (BuildContext context, data) {
                  if (data.blockedUsers.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Text(
                        'لا يوجد أي لاعبين محظورين حالياً',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: data.blockedUsers.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (BuildContext context, int index) {
                      final BlockedUser user = data.blockedUsers[index];
                      return RepaintBoundary(
                        key: ValueKey<String>('blocked_user_${user.uid}'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm + 4,
                          ),
                          decoration: AppElevation.tier1RestingCard(
                            radius: AppRadius.lg,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.crimsonOverlay,
                                  border: Border.all(
                                    color: AppColors.syndicateCrimson,
                                    width: AppElevation.borderWidth,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.block_rounded,
                                  size: 18,
                                  color: AppColors.syndicateCrimson,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm + 2),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.headlineSmall,
                                    ),
                                    Text(
                                      '#${user.playerTag}',
                                      style: AppTypography.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                height: 36,
                                child: OutlinedButton(
                                  onPressed: data.isProcessing
                                      ? null
                                      : () {
                                          final String? currentUid = context
                                              .read<ProfileCubit>()
                                              .state
                                              .profile
                                              ?.uid;
                                          if (currentUid == null ||
                                              currentUid.isEmpty) {
                                            return;
                                          }
                                          unawaited(
                                            HapticFeedback.lightImpact(),
                                          );
                                          context
                                              .read<FriendsCubit>()
                                              .unblockUser(
                                                currentUid: currentUid,
                                                targetUid: user.uid,
                                              );
                                        },
                                  child: const Text('إلغاء الحظر'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
