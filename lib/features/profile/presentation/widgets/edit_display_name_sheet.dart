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

class EditDisplayNameSheet extends StatefulWidget {
  const EditDisplayNameSheet({
    super.key,
    required this.initialName,
  });

  final String initialName;

  static Future<bool?> show(
    BuildContext context, {
    required String initialName,
  }) async {
    final ProfileCubit profileCubit = context.read<ProfileCubit>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.charcoalCardTier2,
      barrierColor: AppColors.backdropScrim,
      builder: (_) => BlocProvider<ProfileCubit>.value(
        value: profileCubit,
        child: EditDisplayNameSheet(initialName: initialName),
      ),
    );

    if (updated == true && context.mounted) {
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
              'تم تحديث الاسم بنجاح',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.pureWhite,
              ),
            ),
          ),
        );
    }

    return updated;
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
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _validationError =
            cubit.state.errorMessage ?? 'تعذر حفظ الاسم، حاول مرة أخرى';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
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
          BlocSelector<ProfileCubit, ProfileState, bool>(
            selector: (ProfileState state) => state.isUpdating,
            builder: (BuildContext context, bool isUpdating) {
              return Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed:
                            isUpdating ? null : () => Navigator.of(context).pop(),
                        child: const Text('إلغاء'),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isUpdating ? null : _submitName,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.syndicateCrimson,
                          disabledBackgroundColor:
                              AppColors.syndicateCrimson.withValues(alpha: 0.72),
                          foregroundColor: AppColors.pureWhite,
                          disabledForegroundColor: AppColors.pureWhite,
                        ),
                        child: isUpdating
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
              );
            },
          ),
        ],
      ),
    );
  }
}
