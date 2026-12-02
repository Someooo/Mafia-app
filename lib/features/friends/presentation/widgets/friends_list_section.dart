import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/friend_entry.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';
import 'friend_tile.dart';

class FriendsListSection extends StatelessWidget {
  const FriendsListSection({
    super.key,
    required this.onRemoveFriend,
  });

  final ValueChanged<FriendEntry> onRemoveFriend;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<FriendsCubit, FriendsState, List<FriendEntry>>(
      selector: (FriendsState state) => state.friends,
      builder: (BuildContext context, List<FriendEntry> friends) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'قائمة الأصدقاء',
                  style: AppTypography.headlineSmall,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.charcoalCardTier2,
                    borderRadius: AppRadius.baseAll,
                    border: Border.all(color: AppColors.borderRaised),
                  ),
                  child: Text(
                    '${friends.length}',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            if (friends.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
                child: Text(
                  'قائمة الأصدقاء فارغة حالياً. ابحث عن أصدقائك بكود اللاعب (#MAF) أعلاه لإضافتهم.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall,
                ),
              )
            else
              ...friends.map(
                (FriendEntry friend) => Padding(
                  key: ValueKey<String>(friend.uid),
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: FriendTile(
                    key: ValueKey<String>('friend_tile_${friend.uid}'),
                    friend: friend,
                    onRemove: () => onRemoveFriend(friend),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
