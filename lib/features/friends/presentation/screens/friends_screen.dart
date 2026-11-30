import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/friend_entry.dart';
import '../../domain/entities/friend_request.dart';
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

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController _tagController = TextEditingController();
  final FocusNode _tagFocusNode = FocusNode();

  static const Color _onlineEmerald = Color(0xFF2EC4B6);
  static const Color _offlineSlate = Color(0xFF666666);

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
    _tagController.dispose();
    _tagFocusNode.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    _tagFocusNode.unfocus();
    unawaited(HapticFeedback.lightImpact());
    context.read<FriendsCubit>().searchByTag(_tagController.text);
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
                      : _onlineEmerald,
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
              _SearchByTagCard(
                controller: _tagController,
                focusNode: _tagFocusNode,
                onSearch: _triggerSearch,
              ),
              const SizedBox(height: AppSpacing.lg),
              const _IncomingRequestsSection(),
              const SizedBox(height: AppSpacing.lg),
              _FriendsListSection(
                onlineDotColor: _onlineEmerald,
                offlineDotColor: _offlineSlate,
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

class _SearchByTagCard extends StatelessWidget {
  const _SearchByTagCard({
    required this.controller,
    required this.focusNode,
    required this.onSearch,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
          ),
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
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9#]')),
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
          BlocSelector<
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
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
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
                              isSent
                                  ? 'تم إرسال الطلب'
                                  : 'إرسال طلب صداقة',
                            ),
                          ),
                        ),
                      ],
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
          ),
        ],
      ),
    );
  }
}

class _IncomingRequestsSection extends StatelessWidget {
  const _IncomingRequestsSection();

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
                  child: _IncomingRequestTile(request: request),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _IncomingRequestTile extends StatelessWidget {
  const _IncomingRequestTile({required this.request});

  final FriendRequest request;

  @override
  Widget build(BuildContext context) {
    final FriendsCubit cubit = context.read<FriendsCubit>();

    return Container(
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
    );
  }
}

class _FriendsListSection extends StatelessWidget {
  const _FriendsListSection({
    required this.onlineDotColor,
    required this.offlineDotColor,
    required this.onRemoveFriend,
  });

  final Color onlineDotColor;
  final Color offlineDotColor;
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
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + AppSpacing.xs,
                    ),
                    decoration:
                        AppElevation.tier1RestingCard(radius: AppRadius.lg),
                    child: Row(
                      children: [
                        Stack(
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
                                  color: friend.isOnline
                                      ? onlineDotColor
                                      : offlineDotColor,
                                  border: Border.all(
                                    color: AppColors.obsidianCanvas,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
                          onPressed: () => onRemoveFriend(friend),
                          icon: const Icon(
                            Icons.person_remove_outlined,
                            size: 18,
                            color: AppColors.mutedSlateSilver,
                          ),
                          tooltip: 'حذف الصديق',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
