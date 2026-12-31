import 'dart:async';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/play_games.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/widgets/game/material/page.dart';
import 'package:classic_15_puzzle/widgets/game/material/run_end_dialog.dart';
import 'package:classic_15_puzzle/widgets/game/material/victory.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/progression_container.dart';
import 'package:classic_15_puzzle/widgets/util/sound_manager.dart';
import 'package:flutter/material.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key});

  @override
  Widget build(BuildContext context) {
    final presenterKey = GlobalKey<GamePresenterWidgetState>();
    return GamePresenterWidget(
      key: presenterKey,
      child: const GameMaterialPage(),
      onSolve: (result, metadata) {
        _playVictorySound(context);
        _submitResult(context, result);
        final daily = DailyChallengeContainer.of(context);
        if (metadata.wasDailyChallenge) {
          daily?.markCompletedToday();
        }
        final newlyUnlocked = ProgressionContainer.of(context)?.recordSolve(
          result: result,
          mode: metadata.mode,
          usedHints: metadata.usedHints,
          dailyBestStreak: daily?.bestStreak ?? 0,
        );
        _scheduleVictoryDialog(
          context,
          presenterKey,
          result,
          metadata,
          newlyUnlockedMode: newlyUnlocked,
        );
      },
      onMarathonRoundClear: (result, roundsCleared) {
        final progression = ProgressionContainer.of(context);
        progression?.recordSolve(
          result: result,
          mode: GameMode.marathon,
          usedHints: false,
          dailyBestStreak: DailyChallengeContainer.of(context)?.bestStreak ?? 0,
        );
        progression?.recordMarathonRound(roundsCleared);
      },
      onRunEnd: (event) {
        final progression = ProgressionContainer.of(context);
        if (event.reason == RunEndReason.marathonComplete &&
            event.marathonRoundsCleared > 0) {
          progression?.recordMarathonRound(event.marathonRoundsCleared);
        }
        if (!context.mounted) return;
        showDialog<void>(
          context: context,
          builder: (dialogContext) => RunEndDialog(
            event: event,
            bestMarathonRound: progression?.bestMarathonRound ?? 0,
            onTryAgain: () => presenterKey.currentState?.playMode(event.mode),
            onBackToClassic: () =>
                presenterKey.currentState?.playMode(GameMode.classic),
          ),
        );
      },
    );
  }

  void _playVictorySound(BuildContext context) {
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playVictory();
    }
  }

  /// Brief pause before presenting the dialog so the player enjoys the
  /// completed board wave and confetti burst (skipped under Reduce Motion).
  void _scheduleVictoryDialog(
    BuildContext context,
    GlobalKey<GamePresenterWidgetState> presenterKey,
    Result result,
    SolveMetadata metadata, {
    GameMode? newlyUnlockedMode,
  }) {
    final delay = AppMotion.disableAnimations(context)
        ? Duration.zero
        : const Duration(milliseconds: 620);

    Future<void>.delayed(delay, () {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => GameVictoryDialog(
          result: result,
          isNewBestTime: metadata.isNewBestTime,
          isNewBestMoves: metadata.isNewBestMoves,
          wasDailyChallenge: metadata.wasDailyChallenge,
          newlyUnlockedMode: newlyUnlockedMode,
          onTryUnlockedMode: newlyUnlockedMode == null
              ? null
              : () => presenterKey.currentState?.playMode(newlyUnlockedMode),
          onPlayAgain: () => presenterKey.currentState?.play(),
        ),
      );
    });
  }

  void _submitResult(BuildContext context, Result result) {
    final playGames = PlayGamesContainer.of(context);
    playGames?.submitScore(
      key: PlayGames.getLeaderboardOfSize(result.size),
      time: result.time,
    );
  }
}
