import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/user_report_reason.dart';
import '../cubit/friends_cubit.dart';

enum _ModerationMenuAction {
  report,
  block,
}

class UserModerationMenu extends StatelessWidget {
  const UserModerationMenu({
    super.key,
    required this.targetUid,
    required this.targetName,
    required this.targetTag,
  });

  final String targetUid;
  final String targetName;
  final String targetTag;

  Future<void> _handleSelected(
    BuildContext context,
    _ModerationMenuAction action,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    if (action == _ModerationMenuAction.report) {
      await showReportUserDialog(
        context: context,
        targetUid: targetUid,
        targetName: targetName,
        targetTag: targetTag,
      );
      return;
    }

    await showBlockUserConfirmDialog(
      context: context,
      targetUid: targetUid,
      targetName: targetName,
      targetTag: targetTag,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ModerationMenuAction>(
      onSelected: (_ModerationMenuAction action) =>
          _handleSelected(context, action),
      color: AppColors.charcoalCardTier2,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.baseAll,
        side: const BorderSide(
          color: AppColors.borderRaised,
          width: AppElevation.borderWidth,
        ),
      ),
      tooltip: 'خيارات الإبلاغ والحظر',
      icon: const Icon(
        Icons.more_vert_rounded,
        size: 20,
        color: AppColors.mutedSlateSilver,
      ),
      itemBuilder: (BuildContext context) =>
          <PopupMenuEntry<_ModerationMenuAction>>[
        PopupMenuItem<_ModerationMenuAction>(
          value: _ModerationMenuAction.report,
          child: Row(
            children: [
              const Icon(
                Icons.flag_outlined,
                size: 18,
                color: AppColors.pureWhite,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'إبلاغ عن اللاعب',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.pureWhite,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<_ModerationMenuAction>(
          value: _ModerationMenuAction.block,
          child: Row(
            children: [
              const Icon(
                Icons.block_rounded,
                size: 18,
                color: AppColors.syndicateCrimson,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'حظر اللاعب',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.syndicateCrimson,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showBlockUserConfirmDialog({
  required BuildContext context,
  required String targetUid,
  required String targetName,
  required String targetTag,
}) async {
  final FriendsCubit friendsCubit = context.read<FriendsCubit>();
  final String? currentUid = context.read<ProfileCubit>().state.profile?.uid;
  if (currentUid == null || currentUid.isEmpty) {
    return;
  }

  final bool? confirmed = await showDialog<bool>(
    context: context,
    barrierColor: AppColors.backdropScrim,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text('حظر اللاعب'),
        content: Text(
          'هل تريد حظر $targetName؟ لن يتمكن من إرسال طلبات صداقة أو دعوات لك',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.syndicateCrimson,
              foregroundColor: AppColors.pureWhite,
            ),
            child: const Text('تأكيد الحظر'),
          ),
        ],
      );
    },
  );

  if (confirmed == true) {
    unawaited(HapticFeedback.mediumImpact());
    await friendsCubit.blockUser(
      currentUid: currentUid,
      targetUid: targetUid,
      targetName: targetName,
      targetTag: targetTag,
    );
  }
}

Future<void> showReportUserDialog({
  required BuildContext context,
  required String targetUid,
  required String targetName,
  required String targetTag,
}) async {
  final FriendsCubit friendsCubit = context.read<FriendsCubit>();
  final String? reporterUid = context.read<ProfileCubit>().state.profile?.uid;
  if (reporterUid == null || reporterUid.isEmpty) {
    return;
  }

  final ({UserReportReason reason, String details})? submission =
      await showDialog<({UserReportReason reason, String details})>(
    context: context,
    barrierColor: AppColors.backdropScrim,
    builder: (_) => _ReportUserDialog(targetName: targetName),
  );

  if (submission != null) {
    unawaited(HapticFeedback.lightImpact());
    await friendsCubit.reportUser(
      reporterUid: reporterUid,
      targetUid: targetUid,
      targetName: targetName,
      targetTag: targetTag,
      reason: submission.reason,
      details: submission.details,
    );
  }
}

class _ReportUserDialog extends StatefulWidget {
  const _ReportUserDialog({required this.targetName});

  final String targetName;

  @override
  State<_ReportUserDialog> createState() => _ReportUserDialogState();
}

class _ReportUserDialogState extends State<_ReportUserDialog> {
  final TextEditingController _detailsController = TextEditingController();
  UserReportReason _selectedReason = UserReportReason.inappropriateName;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('إبلاغ عن ${widget.targetName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'اختر سبب البلاغ ليتم مراجعته حفاظاً على سلامة اللاعبين',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            ...UserReportReason.values.map(
              (UserReportReason reason) {
                final bool isSelected = _selectedReason == reason;
                return Padding(
                  key: ValueKey<String>('report_reason_${reason.value}'),
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedReason = reason;
                      });
                    },
                    borderRadius: AppRadius.baseAll,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 4,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.crimsonOverlay
                            : AppColors.charcoalCardTier1,
                        borderRadius: AppRadius.baseAll,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.syndicateCrimson
                              : AppColors.borderResting,
                          width: AppElevation.borderWidth,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 18,
                            color: isSelected
                                ? AppColors.syndicateCrimson
                                : AppColors.mutedSlateSilver,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              reason.arabicLabel,
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.pureWhite,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _detailsController,
              maxLength: 160,
              maxLines: 2,
              textAlign: TextAlign.right,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.pureWhite,
              ),
              decoration: const InputDecoration(
                hintText: 'تفاصيل إضافية (اختياري)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop((
            reason: _selectedReason,
            details: _detailsController.text.trim(),
          )),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.syndicateCrimson,
            foregroundColor: AppColors.pureWhite,
          ),
          child: const Text('إرسال البلاغ'),
        ),
      ],
    );
  }
}
