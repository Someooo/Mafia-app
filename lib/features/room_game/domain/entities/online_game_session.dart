import '../../../game/domain/entities/game_role.dart';
import 'online_player_slot.dart';

enum OnlineGamePhase {
  setup('setup'),
  cardReveal('card_reveal'),
  nightModerator('night_moderator'),
  verificationVault('verification_vault'),
  finished('finished');

  const OnlineGamePhase(this.value);

  final String value;

  static OnlineGamePhase fromString(String raw) {
    for (final OnlineGamePhase item in OnlineGamePhase.values) {
      if (item.value == raw) {
        return item;
      }
    }
    return OnlineGamePhase.cardReveal;
  }
}

class OnlineGameSession {
  const OnlineGameSession({
    required this.roomId,
    required this.roomCode,
    required this.hostUid,
    this.roundNumber = 1,
    required this.phase,
    this.selectedOptionalRoles = const <GameRole>[],
    this.slots = const <OnlinePlayerSlot>[],
    required this.aliveMafiaCount,
    required this.aliveGoodCount,
    this.winnerFaction,
  });

  final String roomId;
  final String roomCode;
  final String hostUid;
  final int roundNumber;
  final OnlineGamePhase phase;
  final List<GameRole> selectedOptionalRoles;
  final List<OnlinePlayerSlot> slots;
  final int aliveMafiaCount;
  final int aliveGoodCount;
  final String? winnerFaction;

  bool get isMafiaVictory => winnerFaction == 'mafia';
  bool get isCitizensVictory => winnerFaction == 'citizens';
  bool get isFinished =>
      phase == OnlineGamePhase.finished || winnerFaction != null;

  OnlinePlayerSlot? findSlotForUid(String uid) {
    for (final OnlinePlayerSlot slot in slots) {
      if (slot.uid == uid) {
        return slot;
      }
    }
    return null;
  }

  static const Object _unset = Object();

  OnlineGameSession copyWith({
    String? roomId,
    String? roomCode,
    String? hostUid,
    int? roundNumber,
    OnlineGamePhase? phase,
    List<GameRole>? selectedOptionalRoles,
    List<OnlinePlayerSlot>? slots,
    int? aliveMafiaCount,
    int? aliveGoodCount,
    Object? winnerFaction = _unset,
  }) {
    return OnlineGameSession(
      roomId: roomId ?? this.roomId,
      roomCode: roomCode ?? this.roomCode,
      hostUid: hostUid ?? this.hostUid,
      roundNumber: roundNumber ?? this.roundNumber,
      phase: phase ?? this.phase,
      selectedOptionalRoles:
          selectedOptionalRoles ?? this.selectedOptionalRoles,
      slots: slots ?? this.slots,
      aliveMafiaCount: aliveMafiaCount ?? this.aliveMafiaCount,
      aliveGoodCount: aliveGoodCount ?? this.aliveGoodCount,
      winnerFaction: identical(winnerFaction, _unset)
          ? this.winnerFaction
          : winnerFaction as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! OnlineGameSession) {
      return false;
    }
    if (other.roomId != roomId ||
        other.roomCode != roomCode ||
        other.hostUid != hostUid ||
        other.roundNumber != roundNumber ||
        other.phase != phase ||
        other.aliveMafiaCount != aliveMafiaCount ||
        other.aliveGoodCount != aliveGoodCount ||
        other.winnerFaction != winnerFaction ||
        other.selectedOptionalRoles.length != selectedOptionalRoles.length ||
        other.slots.length != slots.length) {
      return false;
    }
    for (int i = 0; i < selectedOptionalRoles.length; i++) {
      if (other.selectedOptionalRoles[i] != selectedOptionalRoles[i]) {
        return false;
      }
    }
    for (int i = 0; i < slots.length; i++) {
      if (other.slots[i] != slots[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        roomId,
        roomCode,
        hostUid,
        roundNumber,
        phase,
        Object.hashAll(selectedOptionalRoles),
        Object.hashAll(slots),
        aliveMafiaCount,
        aliveGoodCount,
        winnerFaction,
      );
}
