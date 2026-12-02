import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/friend_entry.dart';
import 'user_moderation_dialogs.dart';

class FriendTile extends StatelessWidget {
  const FriendTile({
    super.key,
    required this.friend,
    required this.onRemove,
  });

  static const Color onlineDotColor = Color(0xFF2EC4B6);
  static const Color offlineDotColor = Color(0xFF666666);

  final FriendEntry friend;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xs,
        ),
        decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
        child: Row(
          children: [
            RepaintBoundary(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.charcoalCardTier2,
                      border: Border.all(
                        color: friend.isOnline
                            ? onlineDotColor
                            : AppColors.borderRaised,
                        width: 1.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.pureWhite,
                      size: 20,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            friend.isOnline ? onlineDotColor : offlineDotColor,
                        border: Border.all(
                          color: AppColors.obsidianCanvas,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          friend.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headlineSmall,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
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
                          '#${friend.playerTag}',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.pureWhite,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    friend.isOnline ? 'متصل الآن' : 'غير متصل',
                    style: AppTypography.labelSmall.copyWith(
                      color: friend.isOnline
                          ? onlineDotColor
                          : AppColors.mutedSlateSilver,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(
                Icons.person_remove_outlined,
                size: 18,
                color: AppColors.mutedSlateSilver,
              ),
              tooltip: 'حذف الصديق',
            ),
            UserModerationMenu(
              key: ValueKey<String>('friend_menu_${friend.uid}'),
              targetUid: friend.uid,
              targetName: friend.displayName,
              targetTag: friend.playerTag,
            ),
          ],
        ),
      ),
    );
  }
}
