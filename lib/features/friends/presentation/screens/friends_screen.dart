import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/friend_entry.dart';
import '../cubit/friends_cubit.dart';
import '../cubit/friends_state.dart';
import '../widgets/blocked_users_sheet.dart';
import '../widgets/friend_search_card.dart';
import '../widgets/friend_tile.dart';
import '../widgets/friends_list_section.dart';
import '../widgets/incoming_requests_section.dart';

export '../widgets/friend_search_card.dart' show UpperCaseTextFormatter;

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final String? uid = context.read<ProfileCubit>().state.profile?.uid;
    if (uid != null && uid.isNotEmpty) {
      context.read<FriendsCubit>().startWatching(uid);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    _searchFocusNode.unfocus();
    unawaited(HapticFeedback.lightImpact());
    final String? currentUid = context.read<ProfileCubit>().state.profile?.uid;
    context.read<FriendsCubit>().searchPlayers(
          _searchController.text,
          currentUid: currentUid,
        );
  }

  Future<void> _confirmRemoveFriend(
    BuildContext context,
    FriendEntry friend,
  ) async {
    final String? currentUid = context.read<ProfileCubit>().state.profile?.uid;
    if (currentUid == null || currentUid.isEmpty) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('إزالة ${friend.displayName}؟'),
          content: Text(
            'هل تريد إزالة ${friend.displayName} (#${friend.playerTag}) من قائمة أصدقائك؟',
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('تراجع'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('إزالة الصديق'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      unawaited(HapticFeedback.mediumImpact());
      await context.read<FriendsCubit>().removeFriend(
            currentUid: currentUid,
            friendUid: friend.uid,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FriendsCubit, FriendsState>(
      listenWhen: (FriendsState previous, FriendsState current) =>
          (previous.actionMessage != current.actionMessage &&
              current.actionMessage != null) ||
          (previous.errorMessage != current.errorMessage &&
              current.errorMessage != null),
      listener: (BuildContext context, FriendsState state) {
        final String? message = state.actionMessage ?? state.errorMessage;
        if (message == null) {
          return;
        }
        final bool isError = state.errorMessage != null;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.charcoalCardTier2,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.baseAll,
                side: BorderSide(
                  color: isError
                      ? AppColors.syndicateCrimson
                      : FriendTile.onlineDotColor,
                  width: AppElevation.borderWidth,
                ),
              ),
              content: Text(
                message,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.pureWhite,
                ),
              ),
            ),
          );
      },
      child: Scaffold(
        backgroundColor: AppColors.obsidianCanvas,
        appBar: AppBar(
          title: const Text('إدارة الأصدقاء'),
          actions: [
            BlocSelector<FriendsCubit, FriendsState, int>(
              selector: (FriendsState state) => state.blockedCount,
              builder: (BuildContext context, int blockedCount) {
                return TextButton.icon(
                  onPressed: () {
                    unawaited(HapticFeedback.lightImpact());
                    BlockedUsersSheet.show(context);
                  },
                  icon: const Icon(
                    Icons.block_rounded,
                    size: 18,
                    color: AppColors.syndicateCrimson,
                  ),
                  label: Text(
                    blockedCount > 0 ? 'المحظورون ($blockedCount)' : 'المحظورون',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              AppSpacing.xl,
            ),
            children: [
              FriendSearchCard(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onSearch: _triggerSearch,
              ),
              const SizedBox(height: AppSpacing.lg),
              const IncomingRequestsSection(),
              const SizedBox(height: AppSpacing.lg),
              FriendsListSection(
                onRemoveFriend: (FriendEntry friend) =>
                    _confirmRemoveFriend(context, friend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
