import 'dart:async';
import 'dart:math';

import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/domain/rating.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kTotalSolves = 'prog::total_solves';
const String _kThreeStarClears = 'prog::three_star_clears';
const String _kNoHintClears = 'prog::no_hint_clears';
const String _kMoveLimitClears = 'prog::move_limit_clears';
const String _kBlitzClears = 'prog::blitz_clears';
const String _kMemoryClears = 'prog::memory_clears';
const String _kBestMarathonRound = 'prog::best_marathon_round';
const String _kHasSub30On4x4 = 'prog::sub30_4x4';
const String _kBestDailyStreakSeen = 'prog::best_daily_streak';

/// Persists long-term player progression, progressive mode unlocks, marathon
/// high score, and milestone challenge progress.
///
/// Mirrors [DailyChallengeContainer] / [ThemeUnlockContainer] so any screen can
/// react to mastery unlocks cleanly via `ProgressionContainer.of(context)`.
class ProgressionContainer extends StatefulWidget {
  final Widget child;

  const ProgressionContainer({super.key, required this.child});

  static ProgressionContainerState? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_InheritedProgression>()
        ?.data;
  }

  @override
  ProgressionContainerState createState() => ProgressionContainerState();
}

class ProgressionContainerState extends State<ProgressionContainer> {
  int _totalSolves = 0;
  int _threeStarClears = 0;
  int _noHintClears = 0;
  int _moveLimitClears = 0;
  int _blitzClears = 0;
  int _memoryClears = 0;
  int _bestMarathonRound = 0;
  bool _hasSub30On4x4 = false;
  int _bestDailyStreakSeen = 0;
  bool _isLoaded = false;
  final Completer<void> _loadedCompleter = Completer<void>();

  int get totalSolves => _totalSolves;
  int get threeStarClears => _threeStarClears;
  int get noHintClears => _noHintClears;
  int get moveLimitClears => _moveLimitClears;
  int get blitzClears => _blitzClears;
  int get memoryClears => _memoryClears;
  int get bestMarathonRound => _bestMarathonRound;
  bool get hasSub30On4x4 => _hasSub30On4x4;
  bool get isLoaded => _isLoaded;
  Future<void> get loaded => _loadedCompleter.future;

  MasteryRankId get rank => GameModeRules.rankForSolves(_totalSolves);

  List<GameMode> get unlockedModes => GameModeRules.unlockedModes(_totalSolves);

  List<GameMode> get visibleModes => GameModeRules.visibleModes(_totalSolves);

  GameMode? get nextLockedMode => GameModeRules.nextLockedMode(_totalSolves);

  /// True once at least one additional mode beyond Classic has unlocked — so
  /// brand-new players start with an uncluttered single-mode interface.
  bool get hasAnyExtraModeUnlocked => _totalSolves >= 1;

  /// Progressive chrome disclosure thresholds so first-time players see a
  /// calm, minimal board with zero clutter, and features introduce themselves
  /// step-by-step across the first few wins:
  /// - 0 solves: pure board + Settings only (no empty Hall of Fame, no mode
  ///   dropdown, no red Daily badge)
  /// - 1+ solves: Mode & Board Size pill + Hall of Fame awaken
  /// - 2+ solves: Daily Challenge arrives in the top bar
  bool get showModeSwitcher => _totalSolves >= 1;
  bool get showHallOfFame => _totalSolves >= 1;
  bool get showDailyChallenge => _totalSolves >= 2;

  bool isModeUnlocked(GameMode mode) =>
      GameModeRules.isUnlocked(mode, _totalSolves);

  @override
  void initState() {
    super.initState();
    _loadPersisted();
  }

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final totalSolves = prefs.getInt(_kTotalSolves) ?? 0;
      final threeStar = prefs.getInt(_kThreeStarClears) ?? 0;
      final noHint = prefs.getInt(_kNoHintClears) ?? 0;
      final moveLimit = prefs.getInt(_kMoveLimitClears) ?? 0;
      final blitz = prefs.getInt(_kBlitzClears) ?? 0;
      final memory = prefs.getInt(_kMemoryClears) ?? 0;
      final marathon = prefs.getInt(_kBestMarathonRound) ?? 0;
      final sub30 = prefs.getBool(_kHasSub30On4x4) ?? false;
      final streak = prefs.getInt(_kBestDailyStreakSeen) ?? 0;

      if (!mounted) return;
      setState(() {
        _totalSolves = totalSolves;
        _threeStarClears = threeStar;
        _noHintClears = noHint;
        _moveLimitClears = moveLimit;
        _blitzClears = blitz;
        _memoryClears = memory;
        _bestMarathonRound = marathon;
        _hasSub30On4x4 = sub30;
        _bestDailyStreakSeen = streak;
        _isLoaded = true;
      });
    } on Exception {
      if (mounted) setState(() => _isLoaded = true);
    } finally {
      if (!_loadedCompleter.isCompleted) {
        _loadedCompleter.complete();
      }
    }
  }

  /// Syncs existing pre-update history solve count so returning players
  /// immediately receive fair progression credit without losing progress.
  void syncHistoricalSolves(int historyCount, {int dailyBestStreak = 0}) {
    final nextSolves = max(_totalSolves, historyCount);
    final nextStreak = max(_bestDailyStreakSeen, dailyBestStreak);
    if (nextSolves == _totalSolves && nextStreak == _bestDailyStreakSeen) {
      return;
    }
    setState(() {
      _totalSolves = nextSolves;
      _bestDailyStreakSeen = nextStreak;
    });
    _persist();
  }

  /// Records a completed puzzle and returns any newly unlocked [GameMode]
  /// crossed by this solve (used to display the unlock celebration banner).
  GameMode? recordSolve({
    required Result result,
    required GameMode mode,
    required bool usedHints,
    int dailyBestStreak = 0,
  }) {
    final prevSolves = _totalSolves;
    final nextSolves = prevSolves + 1;
    final stars =
        PuzzleRating.starsFor(size: result.size, steps: result.steps);

    setState(() {
      _totalSolves = nextSolves;
      if (stars >= 3) _threeStarClears++;
      if (!usedHints) _noHintClears++;
      if (mode == GameMode.moveLimit) _moveLimitClears++;
      if (mode == GameMode.blitz) _blitzClears++;
      if (mode == GameMode.memory) _memoryClears++;
      if (result.size == 4 && result.time > 0 && result.time < 30000) {
        _hasSub30On4x4 = true;
      }
      if (dailyBestStreak > _bestDailyStreakSeen) {
        _bestDailyStreakSeen = dailyBestStreak;
      }
    });

    _persist();
    return GameModeRules.newlyUnlockedMode(
      previousSolves: prevSolves,
      newSolves: nextSolves,
    );
  }

  /// Updates the player's highest cleared round in Endless Marathon.
  void recordMarathonRound(int roundsCleared) {
    if (roundsCleared <= _bestMarathonRound) return;
    setState(() {
      _bestMarathonRound = roundsCleared;
    });
    _persist();
  }

  /// Returns progressively disclosed mastery challenges: all completed
  /// challenges plus the next 2 active uncompleted challenges so the player
  /// always has fresh, achievable targets without a wall of locked tasks.
  List<MasteryChallengeProgress> visibleChallenges({int dailyBestStreak = 0}) {
    final bestStreak = max(_bestDailyStreakSeen, dailyBestStreak);
    final all = <MasteryChallengeProgress>[
      MasteryChallengeProgress(
        id: MasteryChallengeId.firstWin,
        current: min(_totalSolves, 1),
        target: 1,
      ),
      MasteryChallengeProgress(
        id: MasteryChallengeId.threeStarClear,
        current: min(_threeStarClears, 1),
        target: 1,
      ),
      MasteryChallengeProgress(
        id: MasteryChallengeId.noHintMaster,
        current: min(_noHintClears, 3),
        target: 3,
      ),
      if (isModeUnlocked(GameMode.moveLimit))
        MasteryChallengeProgress(
          id: MasteryChallengeId.moveLimitClear,
          current: min(_moveLimitClears, 1),
          target: 1,
        ),
      if (isModeUnlocked(GameMode.blitz))
        MasteryChallengeProgress(
          id: MasteryChallengeId.blitzClear,
          current: min(_blitzClears, 1),
          target: 1,
        ),
      MasteryChallengeProgress(
        id: MasteryChallengeId.speedDemon4x4,
        current: _hasSub30On4x4 ? 1 : 0,
        target: 1,
      ),
      if (isModeUnlocked(GameMode.memory))
        MasteryChallengeProgress(
          id: MasteryChallengeId.memoryClear,
          current: min(_memoryClears, 1),
          target: 1,
        ),
      if (isModeUnlocked(GameMode.marathon))
        MasteryChallengeProgress(
          id: MasteryChallengeId.marathonRound5,
          current: min(_bestMarathonRound, 5),
          target: 5,
        ),
      MasteryChallengeProgress(
        id: MasteryChallengeId.dailyStreak3,
        current: min(bestStreak, 3),
        target: 3,
      ),
    ];

    final completed = all.where((c) => c.isCompleted).toList();
    final active = all.where((c) => !c.isCompleted).take(2).toList();
    return [...active, ...completed];
  }

  int get completedChallengeCount {
    return visibleChallenges().where((c) => c.isCompleted).length;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kTotalSolves, _totalSolves);
      await prefs.setInt(_kThreeStarClears, _threeStarClears);
      await prefs.setInt(_kNoHintClears, _noHintClears);
      await prefs.setInt(_kMoveLimitClears, _moveLimitClears);
      await prefs.setInt(_kBlitzClears, _blitzClears);
      await prefs.setInt(_kMemoryClears, _memoryClears);
      await prefs.setInt(_kBestMarathonRound, _bestMarathonRound);
      await prefs.setBool(_kHasSub30On4x4, _hasSub30On4x4);
      await prefs.setInt(_kBestDailyStreakSeen, _bestDailyStreakSeen);
    } on Exception {
      // Ignored — in-memory state stays authoritative for the session.
    }
  }

  @visibleForTesting
  Future<void> resetForDebug() async {
    if (!kDebugMode) return;
    setState(() {
      _totalSolves = 0;
      _threeStarClears = 0;
      _noHintClears = 0;
      _moveLimitClears = 0;
      _blitzClears = 0;
      _memoryClears = 0;
      _bestMarathonRound = 0;
      _hasSub30On4x4 = false;
      _bestDailyStreakSeen = 0;
    });
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    return _InheritedProgression(data: this, child: widget.child);
  }
}

class _InheritedProgression extends InheritedWidget {
  final ProgressionContainerState data;

  const _InheritedProgression({
    required this.data,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedProgression oldWidget) => true;
}
