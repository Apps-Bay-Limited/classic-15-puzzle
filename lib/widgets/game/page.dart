import 'dart:async';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/play_games.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/widgets/game/material/page.dart';
import 'package:classic_15_puzzle/widgets/game/material/victory.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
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
        if (metadata.wasDailyChallenge) {
          DailyChallengeContainer.of(context)?.markCompletedToday();
        }
        _scheduleVictoryDialog(context, presenterKey, result, metadata);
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
    SolveMetadata metadata,
  ) {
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
