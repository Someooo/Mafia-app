import 'package:flutter/widgets.dart';

import '../../domain/entities/game_role.dart';

abstract final class GameAssetPrecacher {
  static bool _hasPrecachedGlobal = false;

  static Future<void> precacheAll(BuildContext context) async {
    if (_hasPrecachedGlobal) {
      return;
    }
    _hasPrecachedGlobal = true;
    for (final String assetPath in GameAssets.allCardAndBrandAssets) {
      if (!context.mounted) {
        return;
      }
      await precacheImage(
        AssetImage(assetPath),
        context,
        onError: (_, __) {},
      );
    }
  }
}
