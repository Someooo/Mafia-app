import 'package:barber_sync/features/game/domain/entities/game_role.dart';
import 'package:barber_sync/features/game/presentation/cubit/night_moderator_cubit.dart';
import 'package:barber_sync/features/game/presentation/cubit/night_moderator_state.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNightAudioPlayer implements NightAudioPlayer {
  final List<String> playedAssets = <String>[];
  int stopCount = 0;
  int disposeCount = 0;

  @override
  Future<void> playAsset(String assetSourcePath) async {
    playedAssets.add(assetSourcePath);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

void main() {
  group('NightModeratorCubit Standby & Automated Night-1 Sequence Tests', () {
    testWidgets(
      'initializes in NightOnePhase.standby with no active timer or audio playback until startNightSequence() is called',
      (WidgetTester tester) async {
        final FakeNightAudioPlayer fakeAudio = FakeNightAudioPlayer();
        final NightModeratorCubit cubit = NightModeratorCubit(
          audioPlayer: fakeAudio,
        );

        expect(cubit.state.phase, NightOnePhase.standby);
        expect(cubit.state.isStandby, isTrue);
        expect(cubit.state.isRunning, isFalse);
        expect(cubit.state.isCompleted, isFalse);
        expect(cubit.state.remainingSeconds, 0);
        expect(fakeAudio.playedAssets, isEmpty);

        await tester.pump(const Duration(seconds: 20));
        expect(cubit.state.phase, NightOnePhase.standby);
        expect(cubit.state.isRunning, isFalse);
        expect(cubit.state.remainingSeconds, 0);
        expect(fakeAudio.playedAssets, isEmpty);

        await cubit.close();
      },
    );

    testWidgets(
      'startNightSequence() transitions from standby through all 4 Night-1 phases (15s -> 12s -> 5s -> 3s) into completed',
      (WidgetTester tester) async {
        final FakeNightAudioPlayer fakeAudio = FakeNightAudioPlayer();
        final NightModeratorCubit cubit = NightModeratorCubit(
          audioPlayer: fakeAudio,
        );

        expect(cubit.state.phase, NightOnePhase.standby);

        cubit.startNightSequence();
        await tester.pump();

        expect(cubit.state.phase, NightOnePhase.everyoneSleep);
        expect(cubit.state.remainingSeconds, 15);
        expect(
          cubit.state.phase.instruction,
          'المدينة تغفو الآن... على الجميع إغماض أعينهم بالكامل',
        );
        expect(cubit.state.isRunning, isTrue);
        expect(cubit.state.isCompleted, isFalse);
        expect(fakeAudio.playedAssets.last, GameAssets.nightSleepAudioSource);
        expect(fakeAudio.stopCount, 1);

        await tester.pump(const Duration(seconds: 14));
        expect(cubit.state.phase, NightOnePhase.everyoneSleep);
        expect(cubit.state.remainingSeconds, 1);

        await tester.pump(const Duration(seconds: 1));
        expect(cubit.state.phase, NightOnePhase.mafiaWake);
        expect(cubit.state.remainingSeconds, 12);
        expect(
          cubit.state.phase.instruction,
          'فريق المافيا فقط... افتحوا أعينكم الآن وتعرفوا على بعضكم بصمت',
        );
        expect(cubit.state.phase.isMafiaActive, isTrue);
        expect(fakeAudio.playedAssets.last, GameAssets.mafiaWakeAudioSource);

        await tester.pump(const Duration(seconds: 12));
        expect(cubit.state.phase, NightOnePhase.mafiaSleep);
        expect(cubit.state.remainingSeconds, 5);
        expect(
          cubit.state.phase.instruction,
          'انتهى الوقت... فريق المافيا، أغمضوا أعينكم الآن',
        );
        expect(fakeAudio.playedAssets.last, GameAssets.mafiaSleepAudioSource);

        await tester.pump(const Duration(seconds: 5));
        expect(cubit.state.phase, NightOnePhase.everyoneWake);
        expect(cubit.state.remainingSeconds, 3);
        expect(
          cubit.state.phase.instruction,
          'أشرق الصباح... على الجميع فتح أعينهم الآن. ابدأوا النقاش!',
        );
        expect(fakeAudio.playedAssets.last, GameAssets.cityWakeAudioSource);

        await tester.pump(const Duration(seconds: 3));
        expect(cubit.state.phase, NightOnePhase.completed);
        expect(cubit.state.isCompleted, isTrue);
        expect(cubit.state.isRunning, isFalse);
        expect(cubit.state.remainingSeconds, 0);

        await cubit.close();
      },
    );

    testWidgets(
      'replayCurrentPhaseAudio() replays the active phase MP3 without resetting the phase timer',
      (WidgetTester tester) async {
        final FakeNightAudioPlayer fakeAudio = FakeNightAudioPlayer();
        final NightModeratorCubit cubit = NightModeratorCubit(
          audioPlayer: fakeAudio,
        );

        cubit.startNightSequence();
        await tester.pump();
        await tester.pump(const Duration(seconds: 15));
        await tester.pump(const Duration(seconds: 4));

        expect(cubit.state.phase, NightOnePhase.mafiaWake);
        expect(cubit.state.remainingSeconds, 8);
        final int countBefore = fakeAudio.playedAssets.length;

        await cubit.replayCurrentPhaseAudio();

        expect(fakeAudio.playedAssets.length, countBefore + 1);
        expect(fakeAudio.playedAssets.last, GameAssets.mafiaWakeAudioSource);
        expect(cubit.state.remainingSeconds, 8);

        await cubit.close();
      },
    );

    testWidgets(
      'restartNightModerator() stops audio and timer and returns cleanly to NightOnePhase.standby',
      (WidgetTester tester) async {
        final FakeNightAudioPlayer fakeAudio = FakeNightAudioPlayer();
        final NightModeratorCubit cubit = NightModeratorCubit(
          audioPlayer: fakeAudio,
        );

        cubit.startNightSequence();
        await tester.pump();
        await tester.pump(const Duration(seconds: 20));
        expect(cubit.state.phase, NightOnePhase.mafiaWake);
        final int playedCountBeforeRestart = fakeAudio.playedAssets.length;

        await cubit.restartNightModerator();

        expect(cubit.state.phase, NightOnePhase.standby);
        expect(cubit.state.isStandby, isTrue);
        expect(cubit.state.remainingSeconds, 0);
        expect(cubit.state.isRunning, isFalse);
        expect(cubit.state.isCompleted, isFalse);
        expect(fakeAudio.playedAssets.length, playedCountBeforeRestart);

        await tester.pump(const Duration(seconds: 10));
        expect(cubit.state.phase, NightOnePhase.standby);

        cubit.startNightSequence();
        await tester.pump();
        expect(cubit.state.phase, NightOnePhase.everyoneSleep);
        expect(cubit.state.remainingSeconds, 15);
        expect(fakeAudio.playedAssets.last, GameAssets.nightSleepAudioSource);

        await cubit.close();
      },
    );

    testWidgets(
      'skipNightModerator() stops audio and timer immediately and transitions to NightOnePhase.completed',
      (WidgetTester tester) async {
        final FakeNightAudioPlayer fakeAudio = FakeNightAudioPlayer();
        final NightModeratorCubit cubit = NightModeratorCubit(
          audioPlayer: fakeAudio,
        );

        cubit.startNightSequence();
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));

        await cubit.skipNightModerator();

        expect(cubit.state.phase, NightOnePhase.completed);
        expect(cubit.state.isCompleted, isTrue);
        expect(cubit.state.isRunning, isFalse);
        expect(cubit.state.remainingSeconds, 0);
        expect(fakeAudio.stopCount, greaterThanOrEqualTo(1));

        await cubit.close();
      },
    );
  });
}
