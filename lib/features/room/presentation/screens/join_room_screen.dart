import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../friends/presentation/screens/friends_screen.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/game_room.dart';
import '../cubit/room_cubit.dart';
import '../cubit/room_state.dart';
import 'qr_scanner_screen.dart';
import 'room_lobby_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode();

  @override
  void dispose() {
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submitJoinByCode() async {
    _codeFocusNode.unfocus();
    final PlayerProfile? player =
        context.read<ProfileCubit>().state.profile;
    if (player == null) {
      return;
    }

    unawaited(HapticFeedback.mediumImpact());
    final GameRoom? joined = await context.read<RoomCubit>().joinByCode(
          roomCode: _codeController.text,
          player: player,
        );

    if (!mounted || joined == null) {
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const RoomLobbyScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidianCanvas,
      appBar: AppBar(
        title: const Text('انضمام لغرفة أونلاين'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration:
                        AppElevation.tier1RestingCard(radius: AppRadius.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.crimsonOverlay,
                                border: Border.all(
                                  color: AppColors.syndicateCrimson,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.meeting_room_outlined,
                                color: AppColors.syndicateCrimson,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'أدخل كود الغرفة',
                                    style: AppTypography.headlineSmall,
                                  ),
                                  Text(
                                    'اطلب الكود المكون من 6 أحرف من الهوست أو امسح رمز QR',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        BlocSelector<RoomCubit, RoomState, String?>(
                          selector: (RoomState state) => state.errorMessage,
                          builder: (BuildContext context, String? errorText) {
                            return TextField(
                              controller: _codeController,
                              focusNode: _codeFocusNode,
                              textCapitalization:
                                  TextCapitalization.characters,
                              textAlign: TextAlign.center,
                              style: AppTypography.headlineMedium.copyWith(
                                letterSpacing: 2.5,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[a-zA-Z0-9#]'),
                                ),
                                const UpperCaseTextFormatter(),
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: InputDecoration(
                                hintText: 'MAF94X',
                                errorText: errorText,
                                prefixIcon: const Icon(
                                  Icons.key_rounded,
                                  color: AppColors.syndicateCrimson,
                                ),
                              ),
                              onSubmitted: (_) => _submitJoinByCode(),
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          height: 52,
                          child: BlocSelector<RoomCubit, RoomState, bool>(
                            selector: (RoomState state) => state.isJoining,
                            builder:
                                (BuildContext context, bool isJoining) {
                              return ElevatedButton.icon(
                                onPressed:
                                    isJoining ? null : _submitJoinByCode,
                                icon: const Icon(
                                  Icons.login_rounded,
                                  size: 20,
                                ),
                                label: Text(
                                  isJoining
                                      ? 'جاري الانضمام...'
                                      : 'انضمام بالكود',
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              unawaited(HapticFeedback.lightImpact());
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const QrScannerScreen(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 20,
                            ),
                            label: const Text('مسح كود QR بالكاميرا'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
