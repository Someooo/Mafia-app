import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../profile/domain/entities/player_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/game_room.dart';
import '../cubit/room_cubit.dart';
import 'room_lobby_screen.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _hasProcessedScan = false;
  String? _scanError;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_hasProcessedScan) {
      return;
    }

    for (final Barcode barcode in capture.barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue == null || rawValue.trim().isEmpty) {
        continue;
      }

      final String? roomId = GameRoom.parseRoomIdFromQrPayload(rawValue);
      if (roomId == null) {
        setState(() {
          _scanError = 'رمز QR غير مخصص لغرف لعبة مافيا';
        });
        continue;
      }

      final PlayerProfile? player =
          context.read<ProfileCubit>().state.profile;
      if (player == null) {
        return;
      }

      setState(() {
        _hasProcessedScan = true;
        _scanError = null;
      });
      unawaited(HapticFeedback.mediumImpact());

      final GameRoom? joined =
          await context.read<RoomCubit>().joinByQrPayload(
                qrPayload: rawValue,
                player: player,
              );

      if (!mounted) {
        return;
      }

      if (joined != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const RoomLobbyScreen(),
          ),
        );
      } else {
        setState(() {
          _hasProcessedScan = false;
          _scanError = context.read<RoomCubit>().state.errorMessage ??
              'تعذر الانضمام إلى الغرفة';
        });
      }
      break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidianCanvas,
      appBar: AppBar(
        title: const Text('مسح كود QR للغرفة'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.xlAll,
                  border: Border.all(
                    color: AppColors.syndicateCrimson,
                    width: 2.5,
                  ),
                  boxShadow: const [AppElevation.activeCardGlow],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.margin,
            right: AppSpacing.margin,
            bottom: AppSpacing.xl,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: AppElevation.tier2RaisedPanel(radius: AppRadius.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'وجّه الكاميرا نحو رمز QR المعروض في شاشة الهوست',
                    textAlign: TextAlign.center,
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                  if (_scanError != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _scanError!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.syndicateCrimson,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
