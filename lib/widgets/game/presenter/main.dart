import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/data/history.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/domain/solver.dart';
import 'package:classic_15_puzzle/utils/serializable.dart';
import 'package:classic_15_puzzle/widgets/util/sound_manager.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Brief celebratory event surfaced to the HUD as a floating micro-callout.
enum BoardCalloutType {
  rowLocked,
  colLocked,
  chain,
  finalStretch,
  blitzBonus,
  marathonRound,
  memorize,
}

class BoardCallout {
  final int id;
  final BoardCalloutType type;
  final int value;

  const BoardCallout({
    required this.id,
    required this.type,
    this.value = 0,
  });
}

/// Reason a challenge run terminated without a standard victory dialog.
enum RunEndReason { outOfMoves, timeUp, marathonComplete }

class RunEndEvent {
  final RunEndReason reason;
  final GameMode mode;
  final int matched;
  final int total;
  final int marathonRoundsCleared;
  final int totalSteps;

  const RunEndEvent({
    required this.reason,
    required this.mode,
    required this.matched,
    required this.total,
    this.marathonRoundsCleared = 0,
    this.totalSteps = 0,
  });
}

/// Metadata delivered alongside a completed [Result] so victory UI and
/// progression containers know what records, modes, or challenges were earned.
class SolveMetadata {
  final GameMode mode;
  final bool wasDailyChallenge;
  final bool isNewBestTime;
  final bool isNewBestMoves;
  final bool usedHints;

  const SolveMetadata({
    this.mode = GameMode.classic,
    required this.wasDailyChallenge,
    required this.isNewBestTime,
    required this.isNewBestMoves,
    this.usedHints = false,
  });
}

class GamePresenterWidget extends StatefulWidget {
  static const supportedSizes = [3, 4, 5];

  final Widget child;

  /// Called when the board is solved in a single-board mode (Classic, Daily,
  /// Move Limit, Blitz, Memory).
  final void Function(Result result, SolveMetadata metadata)? onSolve;

  /// Called when a single round clears in Endless Marathon so progression can
  /// credit solves and update the best marathon record without stopping flow.
  final void Function(Result result, int roundsCleared)? onMarathonRoundClear;

  /// Called when a timed or move-limited run ends (Out of Moves, Time's Up,
  /// or Marathon clock expiration).
  final void Function(RunEndEvent event)? onRunEnd;

  const GamePresenterWidget({
    super.key,
    required this.child,
    this.onSolve,
    this.onMarathonRoundClear,
    this.onRunEnd,
  });

  static GamePresenterWidgetState of(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<_InheritedStateContainer>();
    if (result == null) {
      throw StateError(
          "GamePresenterWidget.of() called with a context that does not contain a GamePresenterWidget.");
    }
    return result.data;
  }

  @override
  GamePresenterWidgetState createState() => GamePresenterWidgetState();
}

class GamePresenterWidgetState extends State<GamePresenterWidget>
    with WidgetsBindingObserver {
  static const timeStopped = 0;

  static final _salsaKey = encrypt.Key.fromUtf8('Ro9ndPUceXQQL8GS');
  static final _salsaIv = encrypt.IV.fromUtf8('84bgee3v');

  static const _keyState = 'state';

  final _encrypter = encrypt.Encrypter(encrypt.Salsa20(_salsaKey));

  final Game game = Game.instance;

  late Board board;

  late GameHistory history;

  int steps = 0;

  int time = timeStopped;

  bool _gameActive = false;

  int _pausedMs = 0;

  int? _pauseStartedAt;

  bool _isSolving = false;

  bool _isManuallyPaused = false;

  /// Current active play mode (defaults to [GameMode.classic] so new players
  /// experience the pure classic game first).
  GameMode _mode = GameMode.classic;

  /// Move budget for [GameMode.moveLimit], or `null` in unlimited modes.
  int? _moveLimit;

  /// Total allotted milliseconds for countdown modes ([GameMode.blitz] and
  /// [GameMode.marathon]), increased live by row/col and round bonuses.
  int? _timeLimitMs;

  /// Tracks whether the player used any hint during the current puzzle.
  bool _usedHintsThisGame = false;

  /// Memory mode state: hides unmatched numbers once the initial memorize
  /// preview finishes (briefly revealed when spending a Peek).
  bool _isMemoryConcealed = false;
  int _memoryPeeksRemaining = GameModeRules.memoryPeeksPerGame;
  Timer? _memoryTimer;

  /// Marathon mode state.
  int _marathonRound = 1;
  int _marathonTotalMoves = 0;
  bool _isTransitioningMarathonRound = false;
  Timer? _marathonAdvanceTimer;

  /// Lightweight countdown watcher active only during Blitz / Marathon.
  Timer? _countdownTimer;

  /// Point currently spotlighted by an active hint before it slides.
  Point<int>? _highlightedHintPoint;

  /// Incremented on every fresh shuffle so the board can trigger a wave deal.
  int _shuffleGeneration = 0;

  /// Incremented on every victory so the board can trigger a celebratory wave.
  int _victoryGeneration = 0;

  /// Consecutive tile-lock streak within [_comboWindowMs] for ascending
  /// pentatonic chimes and subtle chain callouts.
  static const int _comboWindowMs = 3600;
  int _lockCombo = 0;
  int _lastLockAtMs = 0;
  bool _announcedFinalStretch = false;
  int _calloutSeq = 0;
  BoardCallout? _lastCallout;

  final List<Board> _undoStack = [];

  static const int hintsPerGame = 3;
  int _hintsRemaining = hintsPerGame;

  bool _isDailyChallenge = false;

  final Completer<void> _loadedCompleter = Completer<void>();

  Future<void> get loaded => _loadedCompleter.future;

  GameMode get mode => _mode;
  bool get isDailyChallenge => _isDailyChallenge;
  bool get isSolving => _isSolving;
  int get hintsRemaining => _hintsRemaining;
  Point<int>? get highlightedHintPoint => _highlightedHintPoint;
  int get shuffleGeneration => _shuffleGeneration;
  int get victoryGeneration => _victoryGeneration;
  int get lockCombo => _lockCombo;
  BoardCallout? get lastCallout => _lastCallout;

  int? get moveLimit => _moveLimit;
  int? get movesRemaining =>
      _moveLimit == null ? null : max(0, _moveLimit! - steps);

  bool get hasCountdown =>
      _mode == GameMode.blitz || _mode == GameMode.marathon;

  int? get timeLimitMs => _timeLimitMs;

  int? get remainingTimeMs {
    final limit = _timeLimitMs;
    if (limit == null) return null;
    return max(0, limit - elapsedMs);
  }

  /// Display time in milliseconds: counts down in Blitz/Marathon and counts up
  /// in Classic/Daily/Move Limit/Memory.
  int get displayTimeMs =>
      hasCountdown ? (remainingTimeMs ?? 0) : elapsedMs;

  bool get isMemoryConcealed =>
      _mode == GameMode.memory && _isMemoryConcealed && _gameActive;

  int get memoryPeeksRemaining => _memoryPeeksRemaining;

  bool get canUseMemoryPeek =>
      _mode == GameMode.memory &&
      _gameActive &&
      !_isManuallyPaused &&
      _isMemoryConcealed &&
      _memoryPeeksRemaining > 0;

  int get marathonRound => _marathonRound;
  int get marathonRoundsCleared => max(0, _marathonRound - 1);

  int get matchedCount {
    var count = 0;
    for (final chip in board.chips) {
      if (chip.currentPoint == chip.targetPoint) count++;
    }
    return count;
  }

  int get totalChips => board.chips.length;

  double get solveProgress => totalChips == 0 ? 0.0 : matchedCount / totalChips;

  bool get isFinalStretch =>
      _gameActive &&
      !_isManuallyPaused &&
      !board.isSolved() &&
      totalChips >= 8 &&
      (totalChips - matchedCount) <= 3;

  bool get canUseHint =>
      _gameActive &&
      !_isManuallyPaused &&
      !_isSolving &&
      !_isTransitioningMarathonRound &&
      !board.isSolved() &&
      _hintsRemaining > 0;

  void grantHints(int amount) {
    if (amount <= 0) return;
    setState(() {
      _hintsRemaining = min(hintsPerGame, _hintsRemaining + amount);
    });
  }

  @visibleForTesting
  void debugSpendHint() {
    if (_hintsRemaining <= 0) return;
    setState(() {
      _hintsRemaining -= 1;
      _usedHintsThisGame = true;
    });
  }

  static const hintPauseDuration = Duration(milliseconds: 380);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    board = _createBoard(4);
    history = GameHistory.empty();

    _loadState();
  }

  void _loadState() async {
    try {
      dynamic jsonMap;
      try {
        final prefs = await SharedPreferences.getInstance();

        final encrypted =
            encrypt.Encrypted.fromBase64(prefs.getString(_keyState) ?? '');
        final plainText = _encrypter.decrypt(encrypted, iv: _salsaIv);

        jsonMap = json.decode(plainText);
      } catch (e) {
        jsonMap = <String, dynamic>{};
      }

      int? elapsedTime;
      int? time;
      int? steps;
      Board? board;
      GameHistory? history;

      try {
        final deserializer = MapSerializeInput(map: jsonMap);
        const boardFactory = BoardDeserializableFactory();
        const historyFactory = GameHistoryDeserializableFactory();

        elapsedTime = deserializer.readInt();
        time = deserializer.readInt();
        steps = deserializer.readInt();
        board = deserializer.readDeserializable(boardFactory);
        history = deserializer.readDeserializable(historyFactory);
      } catch (e) {
        // Ignored
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      if (time == null ||
          time < 0 ||
          time > now ||
          (time > 0 && elapsedTime != null && elapsedTime > now - time) ||
          steps == null ||
          steps < 0 ||
          board == null) {
        time = timeStopped;
        steps = 0;
        const size = 4;
        board = _createBoard(size);
      }

      if (!mounted) return;

      setState(() {
        this.time = time ?? timeStopped;
        this.steps = steps ?? 0;
        this.board = board ?? _createBoard(4);
        this.history = history ?? GameHistory.empty();
        _gameActive = (this.time != timeStopped) || (this.steps > 0);
      });
    } finally {
      if (!_loadedCompleter.isCompleted) {
        _loadedCompleter.complete();
      }
    }
  }

  Board _createBoard(int size) => Board.createNormal(size);

  void playStop() {
    if (isPlaying()) {
      stop();
    } else {
      play();
    }
  }

  /// Switches to [nextMode] and launches a fresh puzzle immediately.
  void playMode(GameMode nextMode, {int? boardSize, bool playSound = true}) {
    if (boardSize != null && nextMode != GameMode.marathon) {
      board = _createBoard(boardSize);
    }
    play(mode: nextMode, playSound: playSound);
  }

  void play({bool playSound = true, GameMode? mode}) {
    if (playSound && (ConfigUiContainer.of(context)?.isSoundEnabled ?? true)) {
      SoundManager.playShuffle();
    }

    final targetMode = mode ?? _mode;

    setState(() {
      _resetForNewGame();
      _mode = targetMode;
      _isDailyChallenge = false;
      _gameActive = true;
      _shuffleGeneration++;

      if (targetMode == GameMode.marathon) {
        _marathonRound = 1;
        _marathonTotalMoves = 0;
        final cfg = GameModeRules.marathonRoundConfig(1);
        final base = _createBoard(cfg.boardSize);
        board = game.shuffle(
          game.hardest(base),
          amount: cfg.boardSize * cfg.boardSize,
        );
        _timeLimitMs = cfg.bonusTimeMs;
        _lastCallout = BoardCallout(
          id: ++_calloutSeq,
          type: BoardCalloutType.marathonRound,
          value: 1,
        );
      } else {
        board =
            game.shuffle(game.hardest(board), amount: board.size * board.size);
        if (targetMode == GameMode.moveLimit) {
          _moveLimit = GameModeRules.moveLimitForBoard(board);
        } else if (targetMode == GameMode.blitz) {
          _timeLimitMs = GameModeRules.blitzInitialTimeMs(board.size);
        } else if (targetMode == GameMode.memory) {
          _startMemoryConcealTimer(GameModeRules.memoryInitialRevealDuration);
          _lastCallout = BoardCallout(
            id: ++_calloutSeq,
            type: BoardCalloutType.memorize,
          );
        }
      }
    });
  }

  /// Starts a friendly, guaranteed-solvable warm-up 4x4 board for a brand-new
  /// player's very first game (~8 non-backtracking slides inside the bottom-right
  /// 3x3 pocket) so Row 1 (1-4) and Column 1 (5, 9, 13) stay gleaming in their
  /// home positions. Newcomers grasp the goal visually in half a second and earn
  /// an encouraging first victory within seconds.
  void playWarmup({int moves = 8, Random? random}) {
    final rng = random ?? Random();
    var current = _createBoard(4);
    Point<int>? prevBlank;

    for (var i = 0; i < moves; i++) {
      final b = current.blank;
      final candidates = <Point<int>>[
        if (b.x > 1) Point(b.x - 1, b.y),
        if (b.x < current.size - 1) Point(b.x + 1, b.y),
        if (b.y > 1) Point(b.x, b.y - 1),
        if (b.y < current.size - 1) Point(b.x, b.y + 1),
      ].where((p) => p != prevBlank).toList();

      final pick = candidates[rng.nextInt(candidates.length)];
      prevBlank = b;
      current = game.tap(current, point: pick);
    }

    // Defensive guard in case random walk revisited the solved layout.
    if (current.isSolved()) {
      current = game.tap(current, point: const Point(2, 3));
      current = game.tap(current, point: const Point(2, 2));
      current = game.tap(current, point: const Point(3, 2));
    }

    setState(() {
      _resetForNewGame();
      _mode = GameMode.classic;
      _isDailyChallenge = false;
      _gameActive = true;
      _shuffleGeneration++;
      board = current;
    });
  }

  /// Starts today's daily challenge (always Classic 3x3 seeded by UTC date).
  void playDaily({required int seed, required int size}) {
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playShuffle();
    }
    setState(() {
      _resetForNewGame();
      _mode = GameMode.classic;
      _isDailyChallenge = true;
      _gameActive = true;
      _shuffleGeneration++;
      final base = _createBoard(size);
      board = game.shuffle(
        game.hardest(base, random: Random(seed)),
        amount: size * size,
        random: Random(seed),
      );
    });
  }

  void _startMemoryConcealTimer(Duration delay) {
    _memoryTimer?.cancel();
    _isMemoryConcealed = false;
    _memoryTimer = Timer(delay, () {
      if (!mounted || !_gameActive || _mode != GameMode.memory) return;
      if (_isManuallyPaused) return;
      setState(() {
        _isMemoryConcealed = true;
      });
    });
  }

  /// Temporarily flashes all tile numbers in [GameMode.memory].
  void triggerMemoryPeek() {
    if (!canUseMemoryPeek) return;
    setState(() {
      _memoryPeeksRemaining = max(0, _memoryPeeksRemaining - 1);
      _isMemoryConcealed = false;
    });
    _startMemoryConcealTimer(GameModeRules.memoryPeekDuration);
  }

  void _syncCountdownWatcher() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (!hasCountdown || !isPlaying() || _isManuallyPaused || !_gameActive) {
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!mounted || !_gameActive || _isManuallyPaused) {
        _countdownTimer?.cancel();
        return;
      }
      final rem = remainingTimeMs;
      if (rem != null && rem <= 0) {
        _countdownTimer?.cancel();
        _handleTimeExpired();
      }
    });
  }

  void _handleTimeExpired() {
    if (!_gameActive) return;
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playBump();
    }
    final event = RunEndEvent(
      reason: _mode == GameMode.marathon
          ? RunEndReason.marathonComplete
          : RunEndReason.timeUp,
      mode: _mode,
      matched: matchedCount,
      total: totalChips,
      marathonRoundsCleared: marathonRoundsCleared,
      totalSteps: _marathonTotalMoves + steps,
    );
    stop(keepMode: true);
    widget.onRunEnd?.call(event);
  }

  void _resetForNewGame() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _memoryTimer?.cancel();
    _memoryTimer = null;
    _marathonAdvanceTimer?.cancel();
    _marathonAdvanceTimer = null;

    time = timeStopped;
    steps = 0;
    _pausedMs = 0;
    _pauseStartedAt = null;
    _isManuallyPaused = false;
    _highlightedHintPoint = null;
    _moveLimit = null;
    _timeLimitMs = null;
    _usedHintsThisGame = false;
    _isMemoryConcealed = false;
    _memoryPeeksRemaining = GameModeRules.memoryPeeksPerGame;
    _isTransitioningMarathonRound = false;
    _lockCombo = 0;
    _lastLockAtMs = 0;
    _announcedFinalStretch = false;
    _lastCallout = null;
    _undoStack.clear();
    _hintsRemaining = hintsPerGame;
  }

  void stop({bool keepMode = false}) {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _memoryTimer?.cancel();
    _memoryTimer = null;
    _marathonAdvanceTimer?.cancel();
    _marathonAdvanceTimer = null;

    setState(() {
      time = timeStopped;
      steps = 0;
      _gameActive = false;
      _pausedMs = 0;
      _pauseStartedAt = null;
      _isManuallyPaused = false;
      _highlightedHintPoint = null;
      _moveLimit = null;
      _timeLimitMs = null;
      _usedHintsThisGame = false;
      _isMemoryConcealed = false;
      _isTransitioningMarathonRound = false;
      _lockCombo = 0;
      _lastLockAtMs = 0;
      _announcedFinalStretch = false;
      _lastCallout = null;
      _undoStack.clear();
      _isDailyChallenge = false;
      if (!keepMode) {
        _mode = GameMode.classic;
      }
    });
  }

  bool isPlaying() => time != timeStopped;

  bool get isGameActive => _gameActive;

  bool get isManuallyPaused => _isManuallyPaused;

  bool get canUndo =>
      _gameActive &&
      !_isManuallyPaused &&
      !_isSolving &&
      !_isTransitioningMarathonRound &&
      _undoStack.isNotEmpty;

  void undo() {
    if (!canUndo) return;

    final previous = _undoStack.removeLast();

    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playUndo();
    }

    setState(() {
      _highlightedHintPoint = null;
      board = previous;
      if (steps > 0) steps -= 1;
    });
  }

  void togglePause() {
    if (_isManuallyPaused) {
      _resumeFromManualPause();
    } else {
      _pauseManually();
    }
  }

  void _pauseManually() {
    if (!isPlaying() || _isManuallyPaused) return;
    _countdownTimer?.cancel();
    _memoryTimer?.cancel();
    setState(() {
      _isManuallyPaused = true;
      _pauseStartedAt ??= DateTime.now().millisecondsSinceEpoch;
    });
  }

  void _resumeFromManualPause() {
    if (!_isManuallyPaused) return;
    setState(() {
      _isManuallyPaused = false;
      if (_pauseStartedAt != null) {
        _pausedMs += DateTime.now().millisecondsSinceEpoch - _pauseStartedAt!;
        _pauseStartedAt = null;
      }
    });
    _syncCountdownWatcher();
    if (_mode == GameMode.memory && !_isMemoryConcealed && _gameActive) {
      _startMemoryConcealTimer(const Duration(milliseconds: 1200));
    }
  }

  int get elapsedMs {
    if (time == timeStopped) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    var paused = _pausedMs;
    if (_pauseStartedAt != null) {
      paused += now - _pauseStartedAt!;
    }
    return max(0, now - time - paused);
  }

  bool get isTimerTicking =>
      isPlaying() || _pauseStartedAt != null;

  void resize(int size) {
    _countdownTimer?.cancel();
    _memoryTimer?.cancel();
    _marathonAdvanceTimer?.cancel();
    setState(() {
      time = timeStopped;
      steps = 0;
      _pausedMs = 0;
      _pauseStartedAt = null;
      _isManuallyPaused = false;
      _highlightedHintPoint = null;
      _moveLimit = null;
      _timeLimitMs = null;
      _usedHintsThisGame = false;
      _isMemoryConcealed = false;
      _isTransitioningMarathonRound = false;
      _undoStack.clear();
      _hintsRemaining = hintsPerGame;
      _isDailyChallenge = false;
      if (_mode == GameMode.marathon) {
        _mode = GameMode.classic;
      }
      _gameActive = false;
      board = _createBoard(size);
    });
  }

  ({BoardCalloutType type, int index})? _findNewlyCompletedLine(
    Board prevBoard,
    Board nextBoard,
  ) {
    final n = nextBoard.size;

    bool isRowSolved(Board b, int row) {
      for (final chip in b.chips) {
        if (chip.targetPoint.y == row && chip.currentPoint != chip.targetPoint) {
          return false;
        }
      }
      return true;
    }

    bool isColSolved(Board b, int col) {
      for (final chip in b.chips) {
        if (chip.targetPoint.x == col && chip.currentPoint != chip.targetPoint) {
          return false;
        }
      }
      return true;
    }

    for (var i = 0; i < n; i++) {
      if (isRowSolved(nextBoard, i) && !isRowSolved(prevBoard, i)) {
        return (type: BoardCalloutType.rowLocked, index: i + 1);
      }
      if (isColSolved(nextBoard, i) && !isColSolved(prevBoard, i)) {
        return (type: BoardCalloutType.colLocked, index: i + 1);
      }
    }
    return null;
  }

  int _countNewlyLockedChips(Board prevBoard, Board nextBoard) {
    var count = 0;
    for (var i = 0; i < nextBoard.chips.length; i++) {
      final wasMatched =
          prevBoard.chips[i].currentPoint == prevBoard.chips[i].targetPoint;
      final isMatched =
          nextBoard.chips[i].currentPoint == nextBoard.chips[i].targetPoint;
      if (isMatched && !wasMatched) count++;
    }
    return count;
  }

  int _countMovedChips(Board prevBoard, Board nextBoard) {
    var count = 0;
    for (var i = 0; i < nextBoard.chips.length; i++) {
      if (prevBoard.chips[i].currentPoint != nextBoard.chips[i].currentPoint) {
        count++;
      }
    }
    return max(1, count);
  }

  void tap({required Point<int> point}) {
    if (_isManuallyPaused || _isTransitioningMarathonRound) return;

    final prevBoard = board;
    final nextBoard = game.tap(board, point: point);

    if (prevBoard == nextBoard) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final soundEnabled = ConfigUiContainer.of(context)?.isSoundEnabled ?? true;
    final willSolve = _gameActive && nextBoard.isSolved();
    final newlyCompletedLine =
        willSolve ? null : _findNewlyCompletedLine(prevBoard, nextBoard);
    final newlyLocked =
        willSolve ? 0 : _countNewlyLockedChips(prevBoard, nextBoard);
    final movedCount = _countMovedChips(prevBoard, nextBoard);

    if (newlyLocked > 0 && !willSolve) {
      if (nowMs - _lastLockAtMs <= _comboWindowMs) {
        _lockCombo += newlyLocked;
      } else {
        _lockCombo = newlyLocked;
      }
      _lastLockAtMs = nowMs;
    } else if (nowMs - _lastLockAtMs > _comboWindowMs) {
      _lockCombo = 0;
    }

    // Blitz mode awards +5s whenever a full row or column locks in!
    final awardedBlitzBonus =
        _gameActive && !willSolve && _mode == GameMode.blitz && newlyCompletedLine != null;

    BoardCallout? nextCallout;
    if (_gameActive && !willSolve) {
      var nextMatched = 0;
      for (final chip in nextBoard.chips) {
        if (chip.currentPoint == chip.targetPoint) nextMatched++;
      }
      final enteringFinalStretch = !_announcedFinalStretch &&
          nextBoard.chips.length >= 8 &&
          (nextBoard.chips.length - nextMatched) <= 3;

      if (awardedBlitzBonus) {
        nextCallout = BoardCallout(
          id: ++_calloutSeq,
          type: BoardCalloutType.blitzBonus,
          value: GameModeRules.blitzLineBonusMs ~/ 1000,
        );
      } else if (newlyCompletedLine != null) {
        nextCallout = BoardCallout(
          id: ++_calloutSeq,
          type: newlyCompletedLine.type,
          value: newlyCompletedLine.index,
        );
      } else if (enteringFinalStretch) {
        _announcedFinalStretch = true;
        nextCallout = BoardCallout(
          id: ++_calloutSeq,
          type: BoardCalloutType.finalStretch,
        );
      } else if (_lockCombo >= 2 && newlyLocked > 0) {
        nextCallout = BoardCallout(
          id: ++_calloutSeq,
          type: BoardCalloutType.chain,
          value: _lockCombo,
        );
      }
    }

    if (soundEnabled && !willSolve) {
      if (newlyCompletedLine != null) {
        SoundManager.playRowComplete();
      } else if (newlyLocked > 0) {
        SoundManager.playLock(combo: _lockCombo);
      } else {
        SoundManager.playMove(tileCount: movedCount);
      }
    }

    var startedClockNow = false;
    RunEndEvent? outOfMovesEvent;

    setState(() {
      _highlightedHintPoint = null;
      if (nextCallout != null) {
        _lastCallout = nextCallout;
      }

      if (awardedBlitzBonus && _timeLimitMs != null) {
        _timeLimitMs = _timeLimitMs! + GameModeRules.blitzLineBonusMs;
      }

      if (_gameActive && !isPlaying()) {
        time = nowMs;
        startedClockNow = true;
      }

      if (_gameActive) {
        _undoStack.add(prevBoard);
      }

      board = nextBoard;

      if (_gameActive) {
        steps = steps + 1;

        if (board.isSolved()) {
          if (_mode == GameMode.marathon) {
            _handleMarathonRoundSolved(nowMs, soundEnabled);
          } else {
            final solvedTime = elapsedMs;
            final prevBestTime = history.bestTime[board.size]?.time;
            final prevBestMoves = history.bestMoves[board.size]?.steps;

            final result = Result(
              steps: steps,
              time: solvedTime,
              size: board.size,
              timestamp: nowMs,
            );

            final metadata = SolveMetadata(
              mode: _mode,
              wasDailyChallenge: _isDailyChallenge,
              isNewBestTime: prevBestTime == null || solvedTime < prevBestTime,
              isNewBestMoves: prevBestMoves == null || steps < prevBestMoves,
              usedHints: _usedHintsThisGame,
            );

            _victoryGeneration++;
            history.addResult(result);
            widget.onSolve?.call(result, metadata);

            stop(keepMode: true);
          }
        } else if (_mode == GameMode.moveLimit &&
            _moveLimit != null &&
            steps >= _moveLimit!) {
          outOfMovesEvent = RunEndEvent(
            reason: RunEndReason.outOfMoves,
            mode: _mode,
            matched: matchedCount,
            total: totalChips,
            totalSteps: steps,
          );
        }
      }
    });

    if (startedClockNow) {
      _syncCountdownWatcher();
    }

    if (outOfMovesEvent != null) {
      if (soundEnabled) SoundManager.playBump();
      stop(keepMode: true);
      widget.onRunEnd?.call(outOfMovesEvent!);
    }
  }

  /// Celebrates a cleared Marathon round and seamlessly deals the next
  /// escalated board while adding bonus time to the shared countdown clock.
  void _handleMarathonRoundSolved(int nowMs, bool soundEnabled) {
    if (soundEnabled) {
      SoundManager.playVictory();
    }
    final clearedRound = _marathonRound;
    final roundResult = Result(
      steps: steps,
      time: elapsedMs,
      size: board.size,
      timestamp: nowMs,
    );
    _marathonTotalMoves += steps;
    _marathonRound = clearedRound + 1;
    _victoryGeneration++;
    _isTransitioningMarathonRound = true;
    _countdownTimer?.cancel();

    final nextCfg = GameModeRules.marathonRoundConfig(_marathonRound);
    _lastCallout = BoardCallout(
      id: ++_calloutSeq,
      type: BoardCalloutType.marathonRound,
      value: _marathonRound,
    );

    widget.onMarathonRoundClear?.call(roundResult, clearedRound);

    // Pause clock briefly during the victory wave so the player never loses
    // countdown time while watching the board celebrate.
    _pauseStartedAt ??= nowMs;

    _marathonAdvanceTimer?.cancel();
    _marathonAdvanceTimer = Timer(const Duration(milliseconds: 680), () {
      if (!mounted || !_gameActive || _mode != GameMode.marathon) return;
      final resumeNow = DateTime.now().millisecondsSinceEpoch;
      setState(() {
        if (_pauseStartedAt != null) {
          _pausedMs += resumeNow - _pauseStartedAt!;
          _pauseStartedAt = null;
        }
        _timeLimitMs = (_timeLimitMs ?? 0) + nextCfg.bonusTimeMs;
        steps = 0;
        _undoStack.clear();
        _announcedFinalStretch = false;
        _lockCombo = 0;
        _isTransitioningMarathonRound = false;
        _shuffleGeneration++;
        final base = _createBoard(nextCfg.boardSize);
        board = game.shuffle(
          game.hardest(base),
          amount: nextCfg.boardSize * nextCfg.boardSize,
        );
      });
      _syncCountdownWatcher();
    });
  }

  Future<void> hint() async {
    if (!canUseHint) return;

    setState(() {
      _isSolving = true;
    });

    try {
      final nextMove = await compute(PuzzleSolver.findNextMove, board);
      if (nextMove == null) {
        if (mounted) {
          setState(() {
            _isSolving = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _hintsRemaining = max(0, _hintsRemaining - 1);
          _usedHintsThisGame = true;
          _highlightedHintPoint = nextMove;
        });
      }

      if (isPlaying()) {
        await _pauseTimerFor(hintPauseDuration);
      } else {
        await Future<void>.delayed(hintPauseDuration);
      }

      if (mounted) {
        tap(point: nextMove);
        setState(() {
          _isSolving = false;
          _highlightedHintPoint = null;
        });
      }
    } catch (e) {
      debugPrint("Error computing hint: $e");
      if (mounted) {
        setState(() {
          _isSolving = false;
          _highlightedHintPoint = null;
        });
      }
    }
  }

  Future<void> _pauseTimerFor(Duration duration) async {
    if (!isPlaying()) return;

    _pauseStartedAt = DateTime.now().millisecondsSinceEpoch;
    setState(() {});

    await Future<void>.delayed(duration);

    if (!mounted) return;

    _pausedMs += DateTime.now().millisecondsSinceEpoch - _pauseStartedAt!;
    _pauseStartedAt = null;
    setState(() {});
  }

  void reset() {
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playShuffle();
    }
    setState(() {
      final keepActive = _gameActive;
      final currentMode = _mode;
      _resetForNewGame();
      _mode = currentMode;
      _shuffleGeneration++;

      if (keepActive) {
        board =
            game.shuffle(game.hardest(board), amount: board.size * board.size);
        if (_mode == GameMode.moveLimit) {
          _moveLimit = GameModeRules.moveLimitForBoard(board);
        } else if (_mode == GameMode.blitz) {
          _timeLimitMs = GameModeRules.blitzInitialTimeMs(board.size);
        } else if (_mode == GameMode.memory) {
          _startMemoryConcealTimer(GameModeRules.memoryInitialRevealDuration);
        }
      } else {
        board = _createBoard(board.size);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        try {
          _saveState();
        } on Exception {
          // Ignored
        }
        break;
      default:
        break;
    }
  }

  void _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    final serializer = MapSerializeOutput();

    final elapsedTime = elapsedMs;

    serializer.writeInt(elapsedTime);
    serializer.writeInt(time);
    serializer.writeInt(steps);
    serializer.writeSerializable(board);
    serializer.writeSerializable(history);

    final plainText = serializer.toJsonString();
    final encryptedText = _encrypter.encrypt(plainText, iv: _salsaIv).base64;
    prefs.setString(_keyState, encryptedText);
  }

  @override
  Widget build(BuildContext context) {
    return _InheritedStateContainer(
      data: this,
      child: widget.child,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _memoryTimer?.cancel();
    _marathonAdvanceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class _InheritedStateContainer extends InheritedWidget {
  final GamePresenterWidgetState data;

  const _InheritedStateContainer({
    required this.data,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedStateContainer old) => true;
}
