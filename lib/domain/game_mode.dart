import 'dart:math';

import 'package:classic_15_puzzle/data/board.dart';

/// Playable game modes introduced gradually as the player solves puzzles.
///
/// Order matches the progressive unlock curve:
/// 0 solves -> [classic]
/// 1 solve  -> [moveLimit]
/// 3 solves -> [blitz]
/// 6 solves -> [memory]
/// 10 solves -> [marathon]
enum GameMode {
  classic,
  moveLimit,
  blitz,
  memory,
  marathon,
}

/// Player mastery ranks earned across cumulative solves.
enum MasteryRankId {
  apprentice,
  tactician,
  speedster,
  grandmaster,
  legend,
}

/// Curated long-term mastery challenges shown progressively in Hall of Fame.
enum MasteryChallengeId {
  firstWin,
  threeStarClear,
  noHintMaster,
  moveLimitClear,
  blitzClear,
  speedDemon4x4,
  memoryClear,
  marathonRound5,
  dailyStreak3,
}

class MasteryChallengeProgress {
  final MasteryChallengeId id;
  final int current;
  final int target;

  const MasteryChallengeProgress({
    required this.id,
    required this.current,
    required this.target,
  });

  bool get isCompleted => current >= target;
  double get fraction => target <= 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
}

/// Pure rules and math governing progressive mode unlocks, mode difficulty
/// parameters, mastery rank, and milestone challenges.
abstract final class GameModeRules {
  /// Solves required to unlock each mode.
  static int unlockSolvesRequired(GameMode mode) => switch (mode) {
        GameMode.classic => 0,
        GameMode.moveLimit => 1,
        GameMode.blitz => 3,
        GameMode.memory => 6,
        GameMode.marathon => 10,
      };

  static bool isUnlocked(GameMode mode, int totalSolves) =>
      totalSolves >= unlockSolvesRequired(mode);

  /// Returns all modes currently unlocked for [totalSolves].
  static List<GameMode> unlockedModes(int totalSolves) =>
      GameMode.values.where((m) => isUnlocked(m, totalSolves)).toList();

  /// Returns the single next locked mode to tease, or `null` once everything
  /// is unlocked. Far-future locked modes stay hidden so the UI introduces new
  /// concepts one milestone at a time.
  static GameMode? nextLockedMode(int totalSolves) {
    for (final mode in GameMode.values) {
      if (!isUnlocked(mode, totalSolves)) return mode;
    }
    return null;
  }

  /// Modes visible in the Mode Picker: every unlocked mode PLUS at most the
  /// one immediately upcoming teaser mode.
  static List<GameMode> visibleModes(int totalSolves) {
    final unlocked = unlockedModes(totalSolves);
    final next = nextLockedMode(totalSolves);
    if (next != null) {
      return [...unlocked, next];
    }
    return unlocked;
  }

  /// If crossing from [previousSolves] to [newSolves] crossed an unlock
  /// threshold, returns the newly unlocked mode (for the victory reveal!).
  static GameMode? newlyUnlockedMode({
    required int previousSolves,
    required int newSolves,
  }) {
    if (newSolves <= previousSolves) return null;
    for (final mode in GameMode.values) {
      final req = unlockSolvesRequired(mode);
      if (req > 0 && previousSolves < req && newSolves >= req) {
        return mode;
      }
    }
    return null;
  }

  /// Mastery rank progression across total solves.
  static MasteryRankId rankForSolves(int totalSolves) {
    if (totalSolves >= 30) return MasteryRankId.legend;
    if (totalSolves >= 15) return MasteryRankId.grandmaster;
    if (totalSolves >= 7) return MasteryRankId.speedster;
    if (totalSolves >= 2) return MasteryRankId.tactician;
    return MasteryRankId.apprentice;
  }

  /// Fair, tension-filled move budget for [GameMode.moveLimit] derived from
  /// the board's starting Manhattan distance so every shuffled board is
  /// genuinely winnable with thoughtful play.
  static int moveLimitForBoard(Board board) {
    var manhattan = 0;
    for (final chip in board.chips) {
      manhattan += (chip.currentPoint.x - chip.targetPoint.x).abs() +
          (chip.currentPoint.y - chip.targetPoint.y).abs();
    }
    return switch (board.size) {
      3 => max(26, (manhattan * 1.9).round() + 10),
      4 => max(68, (manhattan * 1.85).round() + 18),
      5 => max(165, (manhattan * 1.95).round() + 30),
      _ => max(board.size * board.size * 5, (manhattan * 2.0).round() + 15),
    };
  }

  /// Initial countdown duration in milliseconds for [GameMode.blitz].
  static int blitzInitialTimeMs(int boardSize) => switch (boardSize) {
        3 => 45 * 1000,
        4 => 120 * 1000,
        5 => 270 * 1000,
        _ => 120 * 1000,
      };

  /// Bonus time granted in Blitz whenever a full row or column locks in.
  static const int blitzLineBonusMs = 5 * 1000;

  /// Memorization preview window at the start of [GameMode.memory].
  static const Duration memoryInitialRevealDuration =
      Duration(milliseconds: 3000);

  /// Temporary flash duration when spending a Peek in [GameMode.memory].
  static const Duration memoryPeekDuration = Duration(milliseconds: 1600);

  /// Number of quick-peeks granted per Memory game.
  static const int memoryPeeksPerGame = 3;

  /// Board size & time bonus for a given 1-based [round] in [GameMode.marathon].
  /// Rounds 1–2: 3x3, Rounds 3–5: 4x4, Round 6+: 5x5.
  static ({int boardSize, int bonusTimeMs}) marathonRoundConfig(int round) {
    if (round <= 1) return (boardSize: 3, bonusTimeMs: 50 * 1000);
    if (round == 2) return (boardSize: 3, bonusTimeMs: 32 * 1000);
    if (round <= 5) return (boardSize: 4, bonusTimeMs: 75 * 1000);
    return (boardSize: 5, bonusTimeMs: 135 * 1000);
  }
}
