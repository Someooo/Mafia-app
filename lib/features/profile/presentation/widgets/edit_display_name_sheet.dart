import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/player_profile.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import 'privacy_policy_sheet.dart';

enum ProfileSheetResult {
  updatedName,
  deletedAccount,
}

class EditDisplayNameSheet extends StatefulWidget {
  const EditDisplayNameSheet({
    super.key,
    required this.initialName,
  });

  final String initialName;

  static Future<ProfileSheetResult?> show(
    BuildContext context, {
    required String initialName,
  }) async {
    final ProfileCubit profileCubit = context.read<ProfileCubit>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ProfileSheetResult? result =
        await showModalBottomSheet<ProfileSheetResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.charcoalCardTier2,
      barrierColor: AppColors.backdropScrim,
      builder: (_) => BlocProvider<ProfileCubit>.value(
        value: profileCubit,
        child: EditDisplayNameSheet(initialName: initialName),
      ),
    );

    if (result != null && context.mounted) {
      final String feedbackMessage =
          result == ProfileSheetResult.deletedAccount
              ? 'تم حذف حسابك وبياناتك بنجاح'
              : 'تم تحديث الاسم بنجاح';

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoalCardTier2,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.baseAll,
              side: const BorderSide(
                color: AppColors.syndicateCrimson,
                width: AppElevation.borderWidth,
              ),
            ),
            content: Text(
              feedbackMessage,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.pureWhite,
              ),
            ),
          ),
        );
    }

    return result;
  }

  @override
  State<EditDisplayNameSheet> createState() => _EditDisplayNameSheetState();
}

class _EditDisplayNameSheetState extends State<EditDisplayNameSheet> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _nameFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submitName() async {
    final String rawInput = _nameController.text;
    final String? validationError =
        PlayerProfile.validateDisplayNameError(rawInput);
    if (validationError != null) {
      setState(() {
        _validationError = validationError;
      });
      return;
    }

    setState(() {
      _validationError = null;
    });

    final ProfileCubit cubit = context.read<ProfileCubit>();
    final bool success = await cubit.updateDisplayName(rawInput.trim());
    if (!mounted) {
      return;
    }
    if (success) {
      unawaited(HapticFeedback.lightImpact());
      Navigator.of(context).pop(ProfileSheetResult.updatedName);
    } else {
      setState(() {
        _validationError =
            cubit.state.errorMessage ?? 'تعذر حفظ الاسم، حاول مرة أخرى';
      });
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    _nameFocusNode.unfocus();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.backdropScrim,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('حذف الحساب نهائياً'),
          content: const Text(
            'هل أنت متأكد من حذف حسابك وجميع بياناتك نهائياً؟ لا يمكن التراجع عن هذا الإجراء',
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
              child: const Text('تأكيد الحذف'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _validationError = null;
    });

    final ProfileCubit cubit = context.read<ProfileCubit>();
    await cubit.deleteAccount();
    if (!mounted) {
      return;
    }

    if (!cubit.state.hasError) {
      unawaited(HapticFeedback.mediumImpact());
      Navigator.of(context).pop(ProfileSheetResult.deletedAccount);
    } else {
      setState(() {
        _validationError =
            cubit.state.errorMessage ?? 'تعذر حذف الحساب والبيانات حالياً';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.md,
        AppSpacing.margin,
        AppSpacing.lg + bottomInset,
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
          Text(
            'تعديل اسم اللاعب',
            style: AppTypography.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'اختر اسماً بين ${PlayerProfile.minDisplayNameLength} و ${PlayerProfile.maxDisplayNameLength} حرفاً يظهر للاعبين في الطاولة',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameController,
            focusNode: _nameFocusNode,
            autofocus: true,
            maxLength: PlayerProfile.maxDisplayNameLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                PlayerProfile.maxDisplayNameLength,
              ),
            ],
            textAlign: TextAlign.right,
            style: AppTypography.headlineSmall,
            buildCounter: (
              BuildContext context, {
              required int currentLength,
              required bool isFocused,
              required int? maxLength,
            }) {
              final int limit = maxLength ?? PlayerProfile.maxDisplayNameLength;
              return Text(
                '$currentLength / $limit حرف',
                style: AppTypography.labelSmall.copyWith(
                  color: currentLength > limit
                      ? AppColors.syndicateCrimson
                      : AppColors.mutedSlateSilver,
                ),
              );
            },
            decoration: InputDecoration(
              hintText: 'أدخل اسم اللاعب',
              errorText: _validationError,
              prefixIcon: const Icon(
                Icons.badge_outlined,
                color: AppColors.syndicateCrimson,
              ),
            ),
            onSubmitted: (_) => _submitName(),
          ),
          const SizedBox(height: AppSpacing.md),
          BlocSelector<ProfileCubit, ProfileState,
              ({bool isUpdating, bool isDeleting})>(
            selector: (ProfileState state) => (
              isUpdating: state.isUpdating,
              isDeleting: state.isDeleting,
            ),
            builder: (BuildContext context, status) {
              final bool isBusy = status.isUpdating || status.isDeleting;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: isBusy
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('إلغاء'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: isBusy ? null : _submitName,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.syndicateCrimson,
                              disabledBackgroundColor: AppColors
                                  .syndicateCrimson
                                  .withValues(alpha: 0.72),
                              foregroundColor: AppColors.pureWhite,
                              disabledForegroundColor: AppColors.pureWhite,
                            ),
                            child: status.isUpdating
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.pureWhite,
                                        ),
                                      ),
                                      SizedBox(width: AppSpacing.sm),
                                      Text('حفظ'),
                                    ],
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_rounded, size: 20),
                                      SizedBox(width: AppSpacing.xs),
                                      Text('حفظ'),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(color: AppColors.rosterDivider),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: isBusy
                          ? null
                          : () {
                              _nameFocusNode.unfocus();
                              PrivacyPolicySheet.show(context);
                            },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.charcoalCardTier1,
                        foregroundColor: AppColors.pureWhite,
                        side: const BorderSide(
                          color: AppColors.borderRaised,
                          width: AppElevation.borderWidth,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.privacy_tip_outlined,
                            size: 20,
                            color: AppColors.mutedSlateSilver,
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              'سياسة الخصوصية وشروط الاستخدام',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: isBusy ? null : _confirmAndDeleteAccount,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.crimsonOverlay,
                        foregroundColor: AppColors.syndicateCrimson,
                        side: const BorderSide(
                          color: AppColors.syndicateCrimson,
                          width: AppElevation.borderWidth,
                        ),
                      ),
                      child: status.isDeleting
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.syndicateCrimson,
                                  ),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Text('حذف حسابي وبياناتي نهائياً'),
                              ],
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_forever_outlined, size: 20),
                                SizedBox(width: AppSpacing.xs),
                                Text('حذف حسابي وبياناتي نهائياً'),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
