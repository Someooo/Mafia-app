import 'package:barber_sync/features/game/domain/entities/game_role.dart';
import 'package:barber_sync/features/game/domain/entities/playable_card.dart';
import 'package:barber_sync/features/game/presentation/cubit/game_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group(
      'GameCubit State Management, Sequential Player Binding, Live Faction Balance & Instant Rematch Tests',
      () {
    test(
      'enforces player count bounds (6..18) and prevents remainingCitizenCount from dropping below 0',
      () {
        final GameCubit cubit = GameCubit();

        expect(cubit.state.playerCount, 6);
        expect(cubit.state.remainingCitizenCount, 2);

        cubit.toggleOptionalRole(GameRole.avengerVillager.id);
        cubit.toggleOptionalRole(GameRole.sniper.id);
        expect(cubit.state.selectedOptionalCount, 2);
        expect(cubit.state.remainingCitizenCount, 0);

        cubit.toggleOptionalRole(GameRole.regularMafia.id);
        expect(
          cubit.state.enabledOptionalRoleIds
              .contains(GameRole.regularMafia.id),
          isFalse,
        );
        expect(cubit.state.remainingCitizenCount, 0);

        cubit.incrementPlayerCount();
        expect(cubit.state.playerCount, 7);
        expect(cubit.state.remainingCitizenCount, 1);

        cubit.toggleOptionalRole(GameRole.regularMafia.id);
        expect(cubit.state.selectedOptionalCount, 3);
        expect(cubit.state.remainingCitizenCount, 0);

        cubit.decrementPlayerCount();
        expect(cubit.state.playerCount, 6);
        expect(cubit.state.selectedOptionalCount, 2);
        expect(cubit.state.remainingCitizenCount, 0);

        cubit.close();
      },
    );

    test(
      'dynamically updates SetupScreen live faction counters and remainingCitizenCount across 6, 9, 11, 12, 15, and 16 players',
      () {
        final GameCubit cubit = GameCubit();

        expect(cubit.state.playerCount, 6);
        expect(cubit.state.totalMafiaCount, 2);
        expect(cubit.state.totalCitizensTeamCount, 4);
        expect(cubit.state.remainingCitizenCount, 2);

        while (cubit.state.playerCount < 9) {
          cubit.incrementPlayerCount();
        }
        expect(cubit.state.playerCount, 9);
        expect(cubit.state.totalMafiaCount, 2);
        expect(cubit.state.totalCitizensTeamCount, 7);
        expect(cubit.state.remainingCitizenCount, 5);

        while (cubit.state.playerCount < 11) {
          cubit.incrementPlayerCount();
        }
        expect(cubit.state.playerCount, 11);
        expect(cubit.state.totalMafiaCount, 2);
        expect(cubit.state.totalCitizensTeamCount, 9);
        expect(cubit.state.remainingCitizenCount, 7);

        cubit.incrementPlayerCount();
        expect(cubit.state.playerCount, 12);
        expect(cubit.state.totalMafiaCount, 3);
        expect(cubit.state.totalCitizensTeamCount, 9);
        expect(cubit.state.remainingCitizenCount, 7);

        while (cubit.state.playerCount < 15) {
          cubit.incrementPlayerCount();
        }
        expect(cubit.state.playerCount, 15);
        expect(cubit.state.totalMafiaCount, 3);
        expect(cubit.state.totalCitizensTeamCount, 12);
        expect(cubit.state.remainingCitizenCount, 10);

        cubit.incrementPlayerCount();
        expect(cubit.state.playerCount, 16);
        expect(cubit.state.totalMafiaCount, 4);
        expect(cubit.state.totalCitizensTeamCount, 12);
        expect(cubit.state.remainingCitizenCount, 10);

        cubit.toggleOptionalRole(GameRole.regularMafia.id);
        expect(cubit.state.totalMafiaCount, 5);
        expect(cubit.state.totalCitizensTeamCount, 11);
        expect(cubit.state.remainingCitizenCount, 9);

        cubit.close();
      },
    );

    test(
      'revealing one card locks all other cards until claimed and pass-phone overlay is dismissed',
      () {
        final GameCubit cubit = GameCubit();
        cubit.dealCards();

        expect(cubit.state.cards.length, 6);
        expect(cubit.state.revealedCardIndex, isNull);
        expect(cubit.state.currentTurnPlayerNumber, 1);

        cubit.revealCard(0);
        expect(cubit.state.revealedCardIndex, 0);
        expect(cubit.state.cards[0].isRevealed, isTrue);

        cubit.revealCard(1);
        expect(cubit.state.revealedCardIndex, 0);
        expect(cubit.state.cards[1].isHidden, isTrue);

        cubit.claimAndHideCard(0);
        expect(cubit.state.cards[0].isClaimed, isTrue);
        expect(cubit.state.cards[0].assignedPlayerNumber, 1);
        expect(cubit.state.playerRoles[1], cubit.state.cards[0].role);
        expect(cubit.state.revealedCardIndex, isNull);
        expect(cubit.state.showPassPhoneOverlay, isTrue);
        expect(cubit.state.currentTurnPlayerNumber, 2);

        cubit.revealCard(1);
        expect(cubit.state.revealedCardIndex, isNull);
        expect(cubit.state.cards[1].isHidden, isTrue);

        cubit.dismissPassPhoneOverlay();
        expect(cubit.state.showPassPhoneOverlay, isFalse);

        cubit.revealCard(1);
        expect(cubit.state.revealedCardIndex, 1);
        expect(cubit.state.cards[1].isRevealed, isTrue);

        cubit.close();
      },
    );

    test(
      'binds players sequentially (1..N) regardless of which grid index they pick and supports verifyPlayerRole lookup',
      () {
        final GameCubit cubit = GameCubit();
        cubit.dealCards();

        const List<int> pickOrder = [4, 1, 5, 0, 3, 2];

        for (int turn = 0; turn < pickOrder.length; turn++) {
          final int expectedPlayerNumber = turn + 1;
          final int pickedCardIndex = pickOrder[turn];

          expect(cubit.state.currentTurnPlayerNumber, expectedPlayerNumber);
          cubit.revealCard(pickedCardIndex);
          cubit.claimAndHideCard(pickedCardIndex);

          expect(
            cubit.state.cards[pickedCardIndex].assignedPlayerNumber,
            expectedPlayerNumber,
          );
          expect(
            cubit.state.getRoleForPlayer(expectedPlayerNumber),
            cubit.state.cards[pickedCardIndex].role,
          );

          if (turn < pickOrder.length - 1) {
            expect(cubit.state.showPassPhoneOverlay, isTrue);
            cubit.dismissPassPhoneOverlay();
          }
        }

        expect(cubit.state.isAllCardsClaimed, isTrue);
        expect(cubit.state.playerRoles.length, 6);
        expect(cubit.state.showPassPhoneOverlay, isFalse);

        final GameRole? player1Role = cubit.verifyPlayerRole(1);
        expect(player1Role, cubit.state.cards[4].role);
        expect(cubit.state.revealedEliminatedPlayers, contains(1));

        final GameRole? player3Role = cubit.verifyPlayerRole(3);
        expect(player3Role, cubit.state.cards[5].role);
        expect(cubit.state.revealedEliminatedPlayers, containsAll(<int>[1, 3]));

        expect(cubit.verifyPlayerRole(0), isNull);
        expect(cubit.verifyPlayerRole(99), isNull);
        expect(cubit.state.revealedEliminatedPlayers.length, 2);

        cubit.close();
      },
    );

    test(
      'accurately tracks aliveMafiaCount, aliveCitizensCount, and triggers isMafiaVictory when aliveMafiaCount >= aliveCitizensCount',
      () {
        final GameCubit cubit = GameCubit();
        cubit.dealCards();

        for (int i = 0; i < cubit.state.cards.length; i++) {
          cubit.revealCard(i);
          cubit.claimAndHideCard(i);
          if (i < cubit.state.cards.length - 1) {
            cubit.dismissPassPhoneOverlay();
          }
        }

        expect(cubit.state.totalMafiaCount, 2);
        expect(cubit.state.totalCitizensCount, 4);
        expect(cubit.state.aliveMafiaCount, 2);
        expect(cubit.state.aliveCitizensCount, 4);
        expect(cubit.state.isMafiaVictory, isFalse);
        expect(cubit.state.isCitizensVictory, isFalse);

        final List<int> citizenPlayers = cubit.state.playerRoles.entries
            .where((e) => e.value.team == RoleTeam.citizens)
            .map((e) => e.key)
            .toList();

        cubit.verifyPlayerRole(citizenPlayers[0]);
        expect(cubit.state.eliminatedCitizensCount, 1);
        expect(cubit.state.aliveCitizensCount, 3);
        expect(cubit.state.aliveMafiaCount, 2);
        expect(cubit.state.isMafiaVictory, isFalse);

        cubit.verifyPlayerRole(citizenPlayers[1]);
        expect(cubit.state.eliminatedCitizensCount, 2);
        expect(cubit.state.aliveCitizensCount, 2);
        expect(cubit.state.aliveMafiaCount, 2);
        expect(cubit.state.isMafiaVictory, isTrue);
        expect(cubit.state.isCitizensVictory, isFalse);

        cubit.close();
      },
    );

    test(
      'triggers isCitizensVictory when all Mafia members are eliminated (aliveMafiaCount == 0)',
      () {
        final GameCubit cubit = GameCubit();
        cubit.dealCards();

        for (int i = 0; i < cubit.state.cards.length; i++) {
          cubit.revealCard(i);
          cubit.claimAndHideCard(i);
          if (i < cubit.state.cards.length - 1) {
            cubit.dismissPassPhoneOverlay();
          }
        }

        final List<int> mafiaPlayers = cubit.state.playerRoles.entries
            .where((e) => e.value.team == RoleTeam.mafia)
            .map((e) => e.key)
            .toList();
        expect(mafiaPlayers.length, 2);

        cubit.verifyPlayerRole(mafiaPlayers[0]);
        expect(cubit.state.eliminatedMafiaCount, 1);
        expect(cubit.state.aliveMafiaCount, 1);
        expect(cubit.state.isCitizensVictory, isFalse);
        expect(cubit.state.isMafiaVictory, isFalse);

        cubit.verifyPlayerRole(mafiaPlayers[1]);
        expect(cubit.state.eliminatedMafiaCount, 2);
        expect(cubit.state.aliveMafiaCount, 0);
        expect(cubit.state.isCitizensVictory, isTrue);
        expect(cubit.state.isMafiaVictory, isFalse);

        cubit.close();
      },
    );

    test(
      'startInstantRematch() preserves playerCount and enabledOptionalRoleIds, generates a newly shuffled deck, and resets currentTurnPlayerNumber to 1',
      () {
        final GameCubit cubit = GameCubit();
        cubit.incrementPlayerCount();
        cubit.incrementPlayerCount();
        cubit.toggleOptionalRole(GameRole.sniper.id);
        cubit.toggleOptionalRole(GameRole.regularMafia.id);

        cubit.dealCards();
        for (int i = 0; i < cubit.state.cards.length; i++) {
          cubit.revealCard(i);
          cubit.claimAndHideCard(i);
          if (i < cubit.state.cards.length - 1) {
            cubit.dismissPassPhoneOverlay();
          }
        }
        cubit.verifyPlayerRole(1);
        cubit.verifyPlayerRole(2);

        expect(cubit.state.isAllCardsClaimed, isTrue);
        expect(cubit.state.playerRoles.length, 8);
        expect(cubit.state.revealedEliminatedPlayers.length, 2);

        cubit.startInstantRematch();

        expect(cubit.state.playerCount, 8);
        expect(
          cubit.state.enabledOptionalRoleIds,
          containsAll(<String>[GameRole.sniper.id, GameRole.regularMafia.id]),
        );
        expect(cubit.state.cards.length, 8);
        expect(
          cubit.state.cards.every(
            (PlayableCard c) => c.isHidden && c.assignedPlayerNumber == null,
          ),
          isTrue,
        );
        expect(cubit.state.currentTurnPlayerNumber, 1);
        expect(cubit.state.playerRoles, isEmpty);
        expect(cubit.state.revealedEliminatedPlayers, isEmpty);
        expect(cubit.state.revealedCardIndex, isNull);
        expect(cubit.state.showPassPhoneOverlay, isFalse);
        expect(cubit.state.isMafiaVictory, isFalse);
        expect(cubit.state.isCitizensVictory, isFalse);

        cubit.close();
      },
    );

    test(
      'persists and restores playerCount and enabledOptionalRoleIds via SharedPreferences',
      () async {
        final GameCubit firstCubit = GameCubit();
        firstCubit.incrementPlayerCount();
        firstCubit.incrementPlayerCount();
        firstCubit.toggleOptionalRole(GameRole.sniper.id);
        await firstCubit.close();

        final GameCubit restoredCubit = GameCubit();
        await restoredCubit.loadSavedSettings();

        expect(restoredCubit.state.playerCount, 8);
        expect(
          restoredCubit.state.enabledOptionalRoleIds,
          contains(GameRole.sniper.id),
        );

        await restoredCubit.close();
      },
    );
  });
}
