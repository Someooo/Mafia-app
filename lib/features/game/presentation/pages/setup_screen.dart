import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/game_role.dart';
import '../cubit/game_cubit.dart';
import '../cubit/game_state.dart';
import '../utils/game_asset_precacher.dart';
import '../widgets/role_guide_sheet.dart';
import '../widgets/setup_counter_panel.dart';
import '../widgets/setup_role_tiles.dart';
import 'play_grid_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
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
      appBar: AppBar(
        title: const Text('إعداد الجولة'),
        actions: [
          IconButton(
            onPressed: () => RoleGuideSheet.show(context),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'دليل الأدوار',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.md,
                AppSpacing.margin,
                AppSpacing.xl,
              ),
              children: [
                const _PlayerCounterSection(),
                const SizedBox(height: AppSpacing.lg),
                const _MandatoryRolesSection(),
                const SizedBox(height: AppSpacing.lg),
                const _OptionalRolesHeaderSection(),
                const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                ...GameRole.optionalRoles.map(
                  (GameRole role) => Padding(
                    key: ValueKey<String>('optional_role_${role.id}'),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _OptionalRoleSelectorTile(role: role),
                  ),
                ),
              ],
            ),
          ),
          const _StickyDealFooterSection(),
        ],
      ),
    );
  }
}

class _PlayerCounterSection extends StatelessWidget {
  const _PlayerCounterSection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
        GameCubit,
        GameState,
        ({
          int playerCount,
          bool canIncrement,
          bool canDecrement,
          int mafiaCount,
          int citizensCount,
        })>(
      selector: (GameState state) => (
        playerCount: state.playerCount,
        canIncrement: state.canIncrementPlayers,
        canDecrement: state.canDecrementPlayers,
        mafiaCount: state.totalMafiaCount,
        citizensCount: state.totalCitizensTeamCount,
      ),
      builder: (BuildContext context, data) {
        final GameCubit cubit = context.read<GameCubit>();
        return SetupPlayerCounterPanel(
          playerCount: data.playerCount,
          canIncrement: data.canIncrement,
          canDecrement: data.canDecrement,
          mafiaCount: data.mafiaCount,
          citizensCount: data.citizensCount,
          onIncrement: cubit.incrementPlayerCount,
          onDecrement: cubit.decrementPlayerCount,
        );
      },
    );
  }
}

class _MandatoryRolesSection extends StatelessWidget {
  const _MandatoryRolesSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SetupSectionHeader(
          title: 'الأدوار الإجبارية',
          subtitle: '٤ أدوار أساسية ثابتة في كل جولة',
          trailingBadge: '${GameRole.mandatoryRoles.length}',
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        ...GameRole.mandatoryRoles.map(
          (GameRole role) => Padding(
            key: ValueKey<String>('mandatory_role_${role.id}'),
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SetupMandatoryRoleTile(role: role),
          ),
        ),
      ],
    );
  }
}

class _OptionalRolesHeaderSection extends StatelessWidget {
  const _OptionalRolesHeaderSection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState, int>(
      selector: (GameState state) => state.selectedOptionalCount,
      builder: (BuildContext context, int selectedOptionalCount) {
        return SetupSectionHeader(
          title: 'الأدوار الاختيارية',
          subtitle: 'فعّل الأدوار الإضافية حسب تكتيك المجموعة',
          trailingBadge: '$selectedOptionalCount',
        );
      },
    );
  }
}

class _OptionalRoleSelectorTile extends StatelessWidget {
  const _OptionalRoleSelectorTile({required this.role});

  final GameRole role;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState,
        ({bool isSelected, bool isEnabled})>(
      selector: (GameState state) => (
        isSelected: state.enabledOptionalRoleIds.contains(role.id),
        isEnabled: state.canToggleOptionalRole(role.id),
      ),
      builder: (BuildContext context, data) {
        return SetupOptionalRoleSwitchTile(
          role: role,
          isSelected: data.isSelected,
          isEnabled: data.isEnabled,
          onToggle: () => context.read<GameCubit>().toggleOptionalRole(role.id),
        );
      },
    );
  }
}

class _StickyDealFooterSection extends StatelessWidget {
  const _StickyDealFooterSection();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GameCubit, GameState,
        ({int remainingCitizenCount, int playerCount})>(
      selector: (GameState state) => (
        remainingCitizenCount: state.remainingCitizenCount,
        playerCount: state.playerCount,
      ),
      builder: (BuildContext context, data) {
        return SetupStickyDealFooter(
          remainingCitizenCount: data.remainingCitizenCount,
          playerCount: data.playerCount,
          onDealCards: () {
            context.read<GameCubit>().dealCards();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PlayGridScreen(),
              ),
            );
          },
        );
      },
    );
  }
}
