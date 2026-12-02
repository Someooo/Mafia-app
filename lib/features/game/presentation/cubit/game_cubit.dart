import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/game_settings_storage.dart';
import '../../domain/entities/game_role.dart';
import '../../domain/entities/game_settings.dart';
import '../../domain/entities/playable_card.dart';
import '../../domain/repositories/game_settings_repository.dart';
import '../../domain/services/role_shuffler.dart';
import 'game_state.dart';

class GameCubit extends Cubit<GameState> {
  GameCubit({
    GameSettingsRepository? settingsStorage,
  })  : _settingsStorage = settingsStorage ?? const GameSettingsStorage(),
        super(const GameState());

  final GameSettingsRepository _settingsStorage;
  Future<void> _pendingSave = Future<void>.value();

  Future<void> loadSavedSettings() async {
    try {
      await _pendingSave;
      final GameSettings saved = await _settingsStorage.loadGameSettings();
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          playerCount: saved.playerCount,
          enabledOptionalRoleIds: saved.enabledOptionalRoleIds,
        ),
      );
    } catch (_) {}
  }

  void _persistCurrentSettings() {
    final int playerCount = state.playerCount;
    final Set<String> optionalRoleIds =
        Set<String>.from(state.enabledOptionalRoleIds);
    _pendingSave = _pendingSave.then((_) {
      return _settingsStorage.saveGameSettings(
        GameSettings(
          playerCount: playerCount,
          enabledOptionalRoleIds: optionalRoleIds,
        ),
      );
    }).catchError((_) {});
  }

  void incrementPlayerCount() {
    if (!state.canIncrementPlayers) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    final int nextCount = state.playerCount + 1;
    emit(state.copyWith(playerCount: nextCount));
    _persistCurrentSettings();
  }

  void decrementPlayerCount() {
    if (!state.canDecrementPlayers) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    final int nextCount = state.playerCount - 1;
    final int maxOptionalAllowed = nextCount -
        state.mandatoryCount -
        RoleShuffler.calculateAutoRegularMafiaCount(nextCount);
    final Set<String> updatedOptional =
        Set<String>.from(state.enabledOptionalRoleIds);

    while (updatedOptional.length > maxOptionalAllowed &&
        updatedOptional.isNotEmpty) {
      updatedOptional.remove(updatedOptional.last);
    }

    emit(
      state.copyWith(
        playerCount: nextCount,
        enabledOptionalRoleIds: updatedOptional,
      ),
    );
    _persistCurrentSettings();
  }

  void toggleOptionalRole(String roleId) {
    final Set<String> updated = Set<String>.from(state.enabledOptionalRoleIds);
    if (updated.contains(roleId)) {
      unawaited(HapticFeedback.lightImpact());
      updated.remove(roleId);
      emit(state.copyWith(enabledOptionalRoleIds: updated));
      _persistCurrentSettings();
      return;
    }

    if (state.remainingCitizenCount <= 0) {
      return;
    }

    unawaited(HapticFeedback.lightImpact());
    updated.add(roleId);
    emit(state.copyWith(enabledOptionalRoleIds: updated));
    _persistCurrentSettings();
  }

  void dealCards() {
    unawaited(HapticFeedback.mediumImpact());
    final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
      playerCount: state.playerCount,
      enabledOptionalRoleIds: state.enabledOptionalRoleIds,
    );

    emit(
      state.copyWith(
        cards: deck,
        revealedCardIndex: null,
        showPassPhoneOverlay: false,
        currentTurnPlayerNumber: 1,
        playerRoles: const <int, GameRole>{},
        revealedEliminatedPlayers: const <int>{},
      ),
    );
  }

  void revealCard(int index) {
    if (state.hasRevealedCard || state.showPassPhoneOverlay) {
      return;
    }
    if (index < 0 || index >= state.cards.length) {
      return;
    }

    final PlayableCard target = state.cards[index];
    if (!target.isHidden) {
      return;
    }

    unawaited(HapticFeedback.mediumImpact());

    final List<PlayableCard> updatedCards =
        List<PlayableCard>.from(state.cards);
    updatedCards[index] = target.copyWith(status: CardRevealStatus.revealed);

    emit(
      state.copyWith(
        cards: updatedCards,
        revealedCardIndex: index,
      ),
    );
  }

  void claimAndHideCard(int index) {
    if (state.revealedCardIndex != index) {
      return;
    }
    if (index < 0 || index >= state.cards.length) {
      return;
    }

    unawaited(HapticFeedback.lightImpact());

    final int currentPlayer = state.currentTurnPlayerNumber;
    final PlayableCard claimedCard = state.cards[index];

    final List<PlayableCard> updatedCards =
        List<PlayableCard>.from(state.cards);
    updatedCards[index] = claimedCard.copyWith(
      status: CardRevealStatus.claimed,
      assignedPlayerNumber: currentPlayer,
    );

    final Map<int, GameRole> updatedPlayerRoles =
        Map<int, GameRole>.from(state.playerRoles);
    updatedPlayerRoles[currentPlayer] = claimedCard.role;

    final bool hasMoreHiddenCards =
        updatedCards.any((PlayableCard card) => !card.isClaimed);

    final int nextTurnPlayer =
        hasMoreHiddenCards ? currentPlayer + 1 : currentPlayer;

    emit(
      state.copyWith(
        cards: updatedCards,
        revealedCardIndex: null,
        showPassPhoneOverlay: hasMoreHiddenCards,
        currentTurnPlayerNumber: nextTurnPlayer,
        playerRoles: Map<int, GameRole>.unmodifiable(updatedPlayerRoles),
      ),
    );
  }

  void dismissPassPhoneOverlay() {
    if (!state.showPassPhoneOverlay) {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    emit(state.copyWith(showPassPhoneOverlay: false));
  }

  GameRole? verifyPlayerRole(int playerNumber) {
    if (playerNumber < 1 || playerNumber > state.playerCount) {
      return null;
    }
    final GameRole? role = state.playerRoles[playerNumber];
    if (role == null) {
      return null;
    }

    unawaited(HapticFeedback.heavyImpact());

    final Set<int> updatedEliminated =
        Set<int>.from(state.revealedEliminatedPlayers)..add(playerNumber);

    emit(
      state.copyWith(
        revealedEliminatedPlayers: Set<int>.unmodifiable(updatedEliminated),
      ),
    );
    return role;
  }

  void startInstantRematch() {
    unawaited(HapticFeedback.heavyImpact());
    final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
      playerCount: state.playerCount,
      enabledOptionalRoleIds: state.enabledOptionalRoleIds,
    );

    emit(
      state.copyWith(
        cards: deck,
        revealedCardIndex: null,
        showPassPhoneOverlay: false,
        currentTurnPlayerNumber: 1,
        playerRoles: const <int, GameRole>{},
        revealedEliminatedPlayers: const <int>{},
      ),
    );
  }

  void reshuffle() {
    startInstantRematch();
  }

  @override
  Future<void> close() async {
    await _pendingSave;
    return super.close();
  }
}
