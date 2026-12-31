import 'dart:convert';
import 'dart:math';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/data/history.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/domain/solver.dart';
import 'package:classic_15_puzzle/utils/serializable.dart';
import 'package:classic_15_puzzle/widgets/util/sound_manager.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Brief celebratory event surfaced to the HUD as a floating micro-callout.
enum BoardCalloutType { rowLocked, colLocked, chain, finalStretch }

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

/// Metadata delivered alongside a completed [Result] so victory UI and
/// celebrations know whether the player set a new personal record or
/// finished today's daily challenge.
class SolveMetadata {
  final bool wasDailyChallenge;
  final bool isNewBestTime;
  final bool isNewBestMoves;

  const SolveMetadata({
    required this.wasDailyChallenge,
    required this.isNewBestTime,
    required this.isNewBestMoves,
  });
}

class GamePresenterWidget extends StatefulWidget {
  static const supportedSizes = [3, 4, 5];

  final Widget child;

  /// Called when the board is solved. [metadata] captures flags (such as daily
  /// challenge and personal-best breakthroughs) before [stop] clears transient
  /// game state.
  final void Function(Result result, SolveMetadata metadata)? onSolve;

  const GamePresenterWidget({super.key, required this.child, this.onSolve});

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

  /// Encrypter to protected saved states of the game and
  /// make hacking a lil bit harder.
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

  /// Board snapshots from before each counted move, most recent last.
  ///
  /// Only moves made during an active game are pushed, so undo never rewinds
  /// past the shuffle or disagrees with [steps]. Deliberately not persisted
  /// with the rest of the game state — the stack resets on app restart.
  final List<Board> _undoStack = [];

  /// Hints available in the current game. Finite so that asking for one is a
  /// real decision; [grantHints] tops it back up (the UI offers a rewarded ad
  /// for that).
  static const int hintsPerGame = 3;

  int _hintsRemaining = hintsPerGame;

  /// Whether the current game is today's daily challenge, so [onSolve] can
  /// tell the caller to advance the streak.
  bool _isDailyChallenge = false;

  bool get isDailyChallenge => _isDailyChallenge;

  bool get isSolving => _isSolving;

  int get hintsRemaining => _hintsRemaining;

  Point<int>? get highlightedHintPoint => _highlightedHintPoint;

  int get shuffleGeneration => _shuffleGeneration;

  int get victoryGeneration => _victoryGeneration;

  int get lockCombo => _lockCombo;

  BoardCallout? get lastCallout => _lastCallout;

  /// True during the exciting endgame when 1–3 tiles remain out of place.
  bool get isFinalStretch =>
      _gameActive &&
      !_isManuallyPaused &&
      !board.isSolved() &&
      totalChips >= 8 &&
      (totalChips - matchedCount) <= 3;

  /// Number of tiles currently seated in their solved home position.
  int get matchedCount {
    var count = 0;
    for (final chip in board.chips) {
      if (chip.currentPoint == chip.targetPoint) count++;
    }
    return count;
  }

  /// Total numbered tiles on the current board (e.g. 15 on a 4x4 grid).
  int get totalChips => board.chips.length;

  /// Completion fraction in `[0, 1]`.
  double get solveProgress => totalChips == 0 ? 0.0 : matchedCount / totalChips;

  /// Whether a hint can be spent right now (there's an active, unsolved game
  /// and budget left).
  bool get canUseHint =>
      _gameActive &&
      !_isManuallyPaused &&
      !_isSolving &&
      !board.isSolved() &&
      _hintsRemaining > 0;

  /// Tops the hint budget back up, e.g. after the player watches a rewarded
  /// ad. Capped at [hintsPerGame] so it can't be stockpiled indefinitely.
  void grantHints(int amount) {
    if (amount <= 0) return;
    setState(() {
      _hintsRemaining = min(hintsPerGame, _hintsRemaining + amount);
    });
  }

  /// Test-only: spends a hint without running the solver, so budget
  /// behavior can be exercised without paying for an isolate search.
  @visibleForTesting
  void debugSpendHint() {
    if (_hintsRemaining <= 0) return;
    setState(() {
      _hintsRemaining -= 1;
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
    if ( // validate time
        time == null ||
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
  }

  Board _createBoard(int size) => Board.createNormal(size);

  void playStop() {
    if (isPlaying()) {
      stop();
    } else {
      play();
    }
  }

  void play({bool playSound = true}) {
    if (playSound && (ConfigUiContainer.of(context)?.isSoundEnabled ?? true)) {
      SoundManager.playShuffle();
    }
    setState(() {
      _resetForNewGame();
      _isDailyChallenge = false;
      _gameActive = true;
      _shuffleGeneration++;
      board =
          game.shuffle(game.hardest(board), amount: board.size * board.size);
    });
  }

  /// Starts the daily challenge: a board generated purely from [seed], so
  /// every player on the same day solves an identical puzzle.
  void playDaily({required int seed, required int size}) {
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playShuffle();
    }
    setState(() {
      _resetForNewGame();
      _isDailyChallenge = true;
      _gameActive = true;
      _shuffleGeneration++;
      final board = _createBoard(size);
      this.board = game.shuffle(
        game.hardest(board, random: Random(seed)),
        amount: size * size,
        random: Random(seed),
      );
    });
  }

  void _resetForNewGame() {
    time = timeStopped;
    steps = 0;
    _pausedMs = 0;
    _pauseStartedAt = null;
    _isManuallyPaused = false;
    _highlightedHintPoint = null;
    _lockCombo = 0;
    _lastLockAtMs = 0;
    _announcedFinalStretch = false;
    _lastCallout = null;
    _undoStack.clear();
    _hintsRemaining = hintsPerGame;
  }

  void stop() {
    setState(() {
      time = timeStopped;
      steps = 0;
      _gameActive = false;
      _pausedMs = 0;
      _pauseStartedAt = null;
      _isManuallyPaused = false;
      _highlightedHintPoint = null;
      _lockCombo = 0;
      _lastLockAtMs = 0;
      _announcedFinalStretch = false;
      _lastCallout = null;
      _undoStack.clear();
      _isDailyChallenge = false;
    });
  }

  bool isPlaying() => time != timeStopped;

  bool get isGameActive => _gameActive;

  bool get isManuallyPaused => _isManuallyPaused;

  /// Whether there's a counted move available to take back right now.
  bool get canUndo =>
      _gameActive &&
      !_isManuallyPaused &&
      !_isSolving &&
      _undoStack.isNotEmpty;

  /// Takes back the last counted move, restoring both the board and the step
  /// count. The clock keeps running — undo costs time, not moves.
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

  /// Pauses (blurring the board and freezing the timer) or resumes.
  /// A no-op if there's no active game to pause.
  void togglePause() {
    if (_isManuallyPaused) {
      _resumeFromManualPause();
    } else {
      _pauseManually();
    }
  }

  void _pauseManually() {
    if (!isPlaying() || _isManuallyPaused) return;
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

  bool get isTimerTicking => isPlaying() || _pauseStartedAt != null;

  void resize(int size) {
    setState(() {
      time = timeStopped;
      steps = 0;
      _pausedMs = 0;
      _pauseStartedAt = null;
      _isManuallyPaused = false;
      _highlightedHintPoint = null;
      _undoStack.clear();
      _hintsRemaining = hintsPerGame;
      _isDailyChallenge = false;
      _gameActive = false;
      board = _createBoard(size);
    });
  }

  /// Returns the 1-based row/column number that became freshly completed on
  /// [nextBoard], or `null` if none.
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
    if (_isManuallyPaused) return;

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

    // Track lock-in combo streaks for ascending pentatonic audio & callouts.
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

    BoardCallout? nextCallout;
    if (_gameActive && !willSolve) {
      var nextMatched = 0;
      for (final chip in nextBoard.chips) {
        if (chip.currentPoint == chip.targetPoint) nextMatched++;
      }
      final enteringFinalStretch = !_announcedFinalStretch &&
          nextBoard.chips.length >= 8 &&
          (nextBoard.chips.length - nextMatched) <= 3;

      if (newlyCompletedLine != null) {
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

    setState(() {
      _highlightedHintPoint = null;
      if (nextCallout != null) {
        _lastCallout = nextCallout;
      }

      if (_gameActive && !isPlaying()) {
        time = nowMs;
      }

      if (_gameActive) {
        _undoStack.add(prevBoard);
      }

      board = nextBoard;

      if (_gameActive) {
        steps = steps + 1;

        if (board.isSolved()) {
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
            wasDailyChallenge: _isDailyChallenge,
            isNewBestTime: prevBestTime == null || solvedTime < prevBestTime,
            isNewBestMoves: prevBestMoves == null || steps < prevBestMoves,
          );

          _victoryGeneration++;
          history.addResult(result);
          widget.onSolve?.call(result, metadata);

          stop();
        }
      }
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

      // Only spend from the budget once the solver actually found a move.
      if (mounted) {
        setState(() {
          _hintsRemaining = max(0, _hintsRemaining - 1);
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

  /// Resets the board, keeping the `isPlaying` state
  /// the same.
  void reset() {
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playShuffle();
    }
    setState(() {
      final keepActive = _gameActive;
      time = timeStopped;
      _pausedMs = 0;
      _pauseStartedAt = null;
      _highlightedHintPoint = null;
      _undoStack.clear();
      _hintsRemaining = hintsPerGame;
      _shuffleGeneration++;

      Board boardFuture;
      if (keepActive) {
        boardFuture =
            game.shuffle(game.hardest(board), amount: board.size * board.size);
      } else {
        boardFuture = _createBoard(board.size);
      }

      steps = 0;
      board = boardFuture;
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

    // Write the delta of time, so user can not close the app, change
    // time and go back so easily.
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
