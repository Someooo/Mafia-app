import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/friend_request.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';
import 'incoming_request_tile.dart';

class IncomingRequestsSection extends StatelessWidget {
  const IncomingRequestsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<FriendsCubit, FriendsState, List<FriendRequest>>(
      selector: (FriendsState state) => state.incomingRequests,
      builder: (BuildContext context, List<FriendRequest> requests) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'طلبات الصداقة الواردة',
                  style: AppTypography.headlineSmall,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: requests.isNotEmpty
                        ? AppColors.syndicateCrimson
                        : AppColors.charcoalCardTier2,
                    borderRadius: AppRadius.baseAll,
                    border: Border.all(
                      color: requests.isNotEmpty
                          ? AppColors.syndicateCrimson
                          : AppColors.borderRaised,
                    ),
                  ),
                  child: Text(
                    '${requests.length}',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            if (requests.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
                child: Text(
                  'لا توجد طلبات صداقة واردة حالياً',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall,
                ),
              )
            else
              ...requests.map(
                (FriendRequest request) => Padding(
                  key: ValueKey<String>(request.requestId),
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: IncomingRequestTile(
                    key: ValueKey<String>('tile_${request.requestId}'),
                    request: request,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
