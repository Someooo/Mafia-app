import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../friends/presentation/cubit/friends_cubit.dart';
import '../../../friends/presentation/cubit/friends_state.dart';
import '../../../friends/presentation/screens/friends_screen.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../profile/presentation/cubit/profile_state.dart';
import '../../../room/domain/entities/game_room.dart';
import '../../../room/presentation/cubit/room_cubit.dart';
import '../../../room/presentation/cubit/room_state.dart';
import '../../../room/presentation/screens/join_room_screen.dart';
import '../../../room/presentation/screens/room_lobby_screen.dart';
import '../../domain/entities/game_role.dart';
import '../utils/game_asset_precacher.dart';
import '../widgets/role_guide_sheet.dart';
import 'setup_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hasPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPrecached) {
      _hasPrecached = true;
      unawaited(GameAssetPrecacher.precacheAll(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidianCanvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            left: -80,
            right: -80,
            child: IgnorePointer(
              child: Container(
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.syndicateCrimson.withValues(alpha: 0.16),
                      AppColors.syndicateCrimson.withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.margin,
                    vertical: AppSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          (constraints.maxHeight - (AppSpacing.lg * 2)).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + AppSpacing.xs,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.charcoalCardTier1,
                                  borderRadius: AppRadius.baseAll,
                                  border: Border.all(
                                    color: AppColors.borderResting,
                                    width: AppElevation.borderWidth,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: AppColors.syndicateCrimson,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      'طاولة اللعب السرية',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: AppColors.pureWhite,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '♠ ♦',
                                style: AppTypography.headlineSmall.copyWith(
                                  color: AppColors.pipInactive,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _PlayerIdentityHeaderCard(),
                          const Spacer(),
                          const SizedBox(height: AppSpacing.md),
                          Center(
                            child: Container(
                              width: 190,
                              height: 190,
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.charcoalCardTier2,
                                borderRadius: AppRadius.xlAll,
                                border: Border.all(
                                  color: AppColors.syndicateCrimson,
                                  width: AppElevation.borderWidth,
                                ),
                                boxShadow: const [AppElevation.activeCardGlow],
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: AppRadius.lgAll,
                                    child: Image.asset(
                                      GameAssets.logo,
                                      fit: BoxFit.cover,
                                      cacheWidth: 420,
                                      filterQuality: FilterQuality.medium,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: AppColors.charcoalCardTier1,
                                        child: const Icon(
                                          Icons.local_police_outlined,
                                          size: 64,
                                          color: AppColors.syndicateCrimson,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.obsidianCanvas
                                            .withValues(alpha: 0.82),
                                        borderRadius: AppRadius.smAll,
                                        border: Border.all(
                                          color: AppColors.syndicateCrimson,
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        'م ♠',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColors.syndicateCrimson,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'مافيا',
                            textAlign: TextAlign.center,
                            style: AppTypography.displayLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'لعبة الذكاء والشك',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyLarge.copyWith(
                              color: AppColors.mutedSlateSilver,
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: AppSpacing.md),
                          const _OnlineRoomsActionRow(),
                          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                          Text(
                            'لعب على نفس الجهاز (بدون إنترنت)',
                            textAlign: TextAlign.center,
                            style: AppTypography.labelSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SetupScreen(),
                                  ),
                                );
                              },
                              icon:
                                  const Icon(Icons.play_arrow_rounded, size: 22),
                              label: const Text('لعبة جديدة'),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: () => RoleGuideSheet.show(context),
                              icon: const Icon(
                                Icons.menu_book_outlined,
                                size: 20,
                              ),
                              label: const Text('دليل الأدوار'),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OnlineRoomsActionRow extends StatelessWidget {
  const _OnlineRoomsActionRow();

  Future<void> _handleCreateOnlineRoom(BuildContext context) async {
    final PlayerProfile? host = context.read<ProfileCubit>().state.profile;
    if (host == null) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    final GameRoom? created =
        await context.read<RoomCubit>().createRoom(host: host);
    if (!context.mounted) {
      return;
    }
    if (created != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const RoomLobbyScreen(),
        ),
      );
      return;
    }

    final String? error = context.read<RoomCubit>().state.errorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoalCardTier2,
            behavior: SnackBarBehavior.floating,
            content: Text(
              error,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.pureWhite,
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 50,
            child: BlocSelector<RoomCubit, RoomState, bool>(
              selector: (RoomState state) => state.isCreating,
              builder: (BuildContext context, bool isCreating) {
                return ElevatedButton.icon(
                  onPressed:
                      isCreating ? null : () => _handleCreateOnlineRoom(context),
                  icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                  label: Text(
                    isCreating ? 'جاري الإنشاء...' : 'إنشاء غرفة أونلاين',
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                unawaited(HapticFeedback.lightImpact());
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const JoinRoomScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_2_rounded, size: 20),
              label: const Text('انضمام لغرفة'),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerIdentityHeaderCard extends StatelessWidget {
  const _PlayerIdentityHeaderCard();

  Future<void> _copyTag(BuildContext context, String playerTag) async {
    unawaited(HapticFeedback.lightImpact());
    await Clipboard.setData(ClipboardData(text: playerTag));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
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
            'تم نسخ كود اللاعب',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
        ),
      );
  }

  Future<void> _showEditNameSheet(
    BuildContext context,
    String currentName,
  ) async {
    final ProfileCubit profileCubit = context.read<ProfileCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.charcoalCardTier2,
      barrierColor: AppColors.backdropScrim,
      builder: (_) => BlocProvider<ProfileCubit>.value(
        value: profileCubit,
        child: _EditDisplayNameSheet(initialName: currentName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        ProfileCubit,
        ProfileState,
        ({
          PlayerProfile? profile,
          bool isLoading,
          bool isUpdating,
        })>(
      selector: (ProfileState state) => (
        profile: state.profile,
        isLoading: state.isLoading && state.profile == null,
        isUpdating: state.isUpdating,
      ),
      builder: (BuildContext context, data) {
        final PlayerProfile? profile = data.profile;
        final String displayName = profile?.displayName ?? 'لاعب جديد';
        final String playerTag = profile?.playerTag ?? 'MAF000';

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + AppSpacing.xs,
          ),
          decoration: AppElevation.tier1RestingCard(radius: AppRadius.lg),
          child: Row(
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
                  Icons.person_outline_rounded,
                  color: AppColors.syndicateCrimson,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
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
                            '#$playerTag',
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
                      data.isLoading
                          ? 'جاري مزامنة الهوية...'
                          : 'هوية اللاعب السرية',
                      style: AppTypography.labelSmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: profile == null
                    ? null
                    : () => _copyTag(context, profile.playerTag),
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: AppColors.pureWhite,
                ),
                tooltip: 'نسخ كود اللاعب',
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: data.isUpdating
                    ? null
                    : () => _showEditNameSheet(context, displayName),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.syndicateCrimson,
                ),
                tooltip: 'تعديل الاسم',
                visualDensity: VisualDensity.compact,
              ),
              const _FriendsHeaderActionButton(),
            ],
          ),
        );
      },
    );
  }
}

class _FriendsHeaderActionButton extends StatelessWidget {
  const _FriendsHeaderActionButton();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<FriendsCubit, FriendsState, int>(
      selector: (FriendsState state) => state.incomingRequestsCount,
      builder: (BuildContext context, int incomingCount) {
        return Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xs),
          child: InkWell(
            onTap: () {
              unawaited(HapticFeedback.lightImpact());
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FriendsScreen(),
                ),
              );
            },
            borderRadius: AppRadius.baseAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.charcoalCardTier2,
                borderRadius: AppRadius.baseAll,
                border: Border.all(
                  color: incomingCount > 0
                      ? AppColors.syndicateCrimson
                      : AppColors.borderRaised,
                  width: AppElevation.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.people_outline_rounded,
                    size: 16,
                    color: AppColors.pureWhite,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'الأصدقاء',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.pureWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (incomingCount > 0) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.syndicateCrimson,
                        borderRadius: AppRadius.fullAll,
                      ),
                      child: Text(
                        '$incomingCount',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EditDisplayNameSheet extends StatefulWidget {
  const _EditDisplayNameSheet({required this.initialName});

  final String initialName;

  @override
  State<_EditDisplayNameSheet> createState() => _EditDisplayNameSheetState();
}

class _EditDisplayNameSheetState extends State<_EditDisplayNameSheet> {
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
    final String trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _validationError = 'يرجى إدخال اسم اللاعب';
      });
      return;
    }
    if (trimmed.runes.length > ProfileCubit.maxDisplayNameLength) {
      setState(() {
        _validationError = 'الاسم يجب ألا يتجاوز 20 حرفاً';
      });
      return;
    }

    setState(() {
      _validationError = null;
    });

    final bool success =
        await context.read<ProfileCubit>().updateDisplayName(trimmed);
    if (!mounted) {
      return;
    }
    if (success) {
      unawaited(HapticFeedback.lightImpact());
      Navigator.of(context).pop();
    } else {
      setState(() {
        _validationError = 'تعذر حفظ الاسم، حاول مرة أخرى';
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
            'اختر اسماً يظهر للاعبين في الطاولة (حتى 20 حرفاً)',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameController,
            focusNode: _nameFocusNode,
            autofocus: true,
            maxLength: ProfileCubit.maxDisplayNameLength,
            textAlign: TextAlign.right,
            style: AppTypography.headlineSmall,
            decoration: InputDecoration(
              hintText: 'أدخل اسم اللاعب',
              errorText: _validationError,
              counterStyle: AppTypography.labelSmall,
              prefixIcon: const Icon(
                Icons.badge_outlined,
                color: AppColors.syndicateCrimson,
              ),
            ),
            onSubmitted: (_) => _submitName(),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إلغاء'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: BlocSelector<ProfileCubit, ProfileState, bool>(
                    selector: (ProfileState state) => state.isUpdating,
                    builder: (BuildContext context, bool isUpdating) {
                      return ElevatedButton.icon(
                        onPressed: isUpdating ? null : _submitName,
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: const Text('حفظ الاسم'),
                      );
                    },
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
