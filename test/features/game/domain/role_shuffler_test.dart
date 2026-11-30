import 'package:barber_sync/features/game/domain/entities/game_role.dart';
import 'package:barber_sync/features/game/domain/entities/playable_card.dart';
import 'package:barber_sync/features/game/domain/services/role_shuffler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RoleShuffler Unit Tests', () {
    test(
      'generates exact player count N for every N in 6..18 with all 4 mandatory roles, auto-scaled base Mafia, and fills remaining slots with regular_citizen',
      () {
        final Set<String> optionalRoles = {
          GameRole.avengerVillager.id,
          GameRole.sniper.id,
        };

        for (int n = RoleShuffler.minPlayers;
            n <= RoleShuffler.maxPlayers;
            n++) {
          final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
            playerCount: n,
            enabledOptionalRoleIds: optionalRoles,
          );

          // 1. Deck size is strictly N
          expect(
            deck.length,
            n,
            reason: 'Deck length must equal playerCount ($n)',
          );

          // 2. All cards start hidden
          expect(
            deck.every((PlayableCard c) => c.isHidden),
            isTrue,
          );

          // 3. All 4 mandatory roles are present exactly once
          expect(
            deck
                .where((PlayableCard c) =>
                    c.role.id == GameRole.citizensLeader.id)
                .length,
            1,
          );
          expect(
            deck
                .where((PlayableCard c) => c.role.id == GameRole.medic.id)
                .length,
            1,
          );
          expect(
            deck
                .where(
                    (PlayableCard c) => c.role.id == GameRole.mafiaLeader.id)
                .length,
            1,
          );
          expect(
            deck
                .where(
                    (PlayableCard c) => c.role.id == GameRole.silencerMafia.id)
                .length,
            1,
          );

          // 4. Auto-scaled base regular_mafia count (0 for 6..11, 1 for 12..15, 2 for 16..18)
          final int expectedAutoRegularMafia =
              RoleShuffler.calculateAutoRegularMafiaCount(n);
          expect(
            deck
                .where((PlayableCard c) =>
                    c.role.id == GameRole.regularMafia.id)
                .length,
            expectedAutoRegularMafia,
          );

          // 5. Selected optional roles are present
          expect(
            deck
                .where((PlayableCard c) =>
                    c.role.id == GameRole.avengerVillager.id)
                .length,
            1,
          );
          expect(
            deck
                .where((PlayableCard c) => c.role.id == GameRole.sniper.id)
                .length,
            1,
          );

          // 6. Remaining slots are filled with regular_citizen
          final int expectedRegularCitizens =
              n - 4 - expectedAutoRegularMafia - optionalRoles.length;
          final int actualRegularCitizens = deck
              .where((PlayableCard c) =>
                  c.role.id == GameRole.regularCitizen.id)
              .length;
          expect(actualRegularCitizens, expectedRegularCitizens);
        }
      },
    );

    test(
      'enforces exact Phase 1 V2 base Mafia scaling for 6, 9, 11, 12, 15, and 16 players',
      () {
        // Map of playerCount -> (expectedMafiaCount, expectedCitizensCount, expectedRegularMafiaCards, expectedRegularCitizenCards)
        const Map<int, ({int mafia, int citizens, int regMafia, int regCitizens})>
            expectedCases = {
          // 6..11 players -> strictly 2 Mafia (mafia_leader + silencer_mafia)
          6: (mafia: 2, citizens: 4, regMafia: 0, regCitizens: 2),
          9: (mafia: 2, citizens: 7, regMafia: 0, regCitizens: 5),
          11: (mafia: 2, citizens: 9, regMafia: 0, regCitizens: 7),
          // 12..15 players -> playerCount ~/ 4 = 3 Mafia (2 mandatory + 1 auto regular_mafia)
          12: (mafia: 3, citizens: 9, regMafia: 1, regCitizens: 7),
          15: (mafia: 3, citizens: 12, regMafia: 1, regCitizens: 10),
          // 16..18 players -> playerCount ~/ 4 = 4 Mafia (2 mandatory + 2 auto regular_mafia)
          16: (mafia: 4, citizens: 12, regMafia: 2, regCitizens: 10),
        };

        for (final MapEntry<
                int,
                ({
                  int mafia,
                  int citizens,
                  int regMafia,
                  int regCitizens,
                })> entry in expectedCases.entries) {
          final int playerCount = entry.key;
          final expected = entry.value;

          expect(
            RoleShuffler.calculateBaseMafiaCount(playerCount),
            expected.mafia,
            reason: 'Base Mafia count for $playerCount players must be ${expected.mafia}',
          );

          final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
            playerCount: playerCount,
            enabledOptionalRoleIds: const <String>{},
          );

          expect(deck.length, playerCount);

          final int actualMafiaCount = deck
              .where((PlayableCard c) => c.role.team == RoleTeam.mafia)
              .length;
          final int actualCitizensCount = deck
              .where((PlayableCard c) => c.role.team == RoleTeam.citizens)
              .length;
          final int actualRegularMafiaCount = deck
              .where(
                  (PlayableCard c) => c.role.id == GameRole.regularMafia.id)
              .length;
          final int actualRegularCitizensCount = deck
              .where(
                  (PlayableCard c) => c.role.id == GameRole.regularCitizen.id)
              .length;

          expect(
            actualMafiaCount,
            expected.mafia,
            reason: 'Total Mafia for $playerCount players must be ${expected.mafia}',
          );
          expect(
            actualCitizensCount,
            expected.citizens,
            reason:
                'Total Citizens for $playerCount players must be ${expected.citizens}',
          );
          expect(
            actualRegularMafiaCount,
            expected.regMafia,
            reason:
                'Auto regular_mafia for $playerCount players must be ${expected.regMafia}',
          );
          expect(
            actualRegularCitizensCount,
            expected.regCitizens,
            reason:
                'Regular citizens for $playerCount players must be ${expected.regCitizens}',
          );
        }
      },
    );

    test(
      'allows optional regular_mafia toggle to add an extra Mafia member on top of auto-scaled base Mafia',
      () {
        // At 12 players: base Mafia is 3 (1 auto regular_mafia). With optional regular_mafia enabled -> 4 Mafia (2 regular_mafia).
        final List<PlayableCard> deck12 = RoleShuffler.buildShuffledDeck(
          playerCount: 12,
          enabledOptionalRoleIds: {GameRole.regularMafia.id},
        );
        expect(deck12.length, 12);
        expect(
          deck12
              .where((PlayableCard c) => c.role.team == RoleTeam.mafia)
              .length,
          4,
        );
        expect(
          deck12
              .where((PlayableCard c) => c.role.id == GameRole.regularMafia.id)
              .length,
          2,
        );

        // At 16 players: base Mafia is 4 (2 auto regular_mafia). With optional regular_mafia enabled -> 5 Mafia (3 regular_mafia).
        final List<PlayableCard> deck16 = RoleShuffler.buildShuffledDeck(
          playerCount: 16,
          enabledOptionalRoleIds: {GameRole.regularMafia.id},
        );
        expect(deck16.length, 16);
        expect(
          deck16
              .where((PlayableCard c) => c.role.team == RoleTeam.mafia)
              .length,
          5,
        );
        expect(
          deck16
              .where((PlayableCard c) => c.role.id == GameRole.regularMafia.id)
              .length,
          3,
        );
      },
    );

    test(
      'clamps optional roles safely if more optional roles are passed than available slots',
      () {
        final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
          playerCount: 6,
          enabledOptionalRoleIds: {
            GameRole.avengerVillager.id,
            GameRole.sniper.id,
            GameRole.regularMafia.id,
          },
        );

        expect(deck.length, 6);
        final int mandatoryInDeck =
            deck.where((PlayableCard c) => c.role.isMandatory).length;
        expect(mandatoryInDeck, 4);
      },
    );

    test(
      'produces randomization variance across consecutive shuffles using Random.secure()',
      () {
        final Set<String> distinctOrderings = <String>{};

        for (int attempt = 0; attempt < 20; attempt++) {
          final List<PlayableCard> deck = RoleShuffler.buildShuffledDeck(
            playerCount: 10,
            enabledOptionalRoleIds: {
              GameRole.avengerVillager.id,
              GameRole.sniper.id,
              GameRole.regularMafia.id,
            },
          );
          final String signature =
              deck.map((PlayableCard c) => c.role.id).join(',');
          distinctOrderings.add(signature);
        }

        // Across 20 independent cryptographic shuffles of 10 cards, we must observe multiple distinct permutations.
        expect(distinctOrderings.length, greaterThan(1));
      },
    );
  });
}
