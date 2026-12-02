import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/friend_request.dart';
import '../cubit/friends_cubit.dart';

class IncomingRequestTile extends StatelessWidget {
  const IncomingRequestTile({
    super.key,
    required this.request,
  });

  final FriendRequest request;

  @override
  Widget build(BuildContext context) {
    final FriendsCubit cubit = context.read<FriendsCubit>();

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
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
                    color: AppColors.crimsonOverlay,
                    border: Border.all(
                      color: AppColors.syndicateCrimson,
                      width: AppElevation.borderWidth,
                    ),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_outlined,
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
                        request.senderName,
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
                          '#${request.senderTag}',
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
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        cubit.acceptFriendRequest(request);
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('قبول'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        cubit.declineFriendRequest(request.requestId);
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppColors.borderResting,
                          width: AppElevation.borderWidth,
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('رفض'),
                    ),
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
