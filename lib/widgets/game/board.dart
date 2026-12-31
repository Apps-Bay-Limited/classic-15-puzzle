import 'dart:math';
import 'dart:ui' as ui;

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/data/chip.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/tile_theme.dart';
import 'package:classic_15_puzzle/widgets/game/chip.dart';
import 'package:classic_15_puzzle/widgets/game/game_feel.dart';
import 'package:classic_15_puzzle/widgets/game/photo_slicer.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:classic_15_puzzle/widgets/util/sound_manager.dart';
import 'package:flutter/material.dart' hide Chip;

class BoardWidget extends StatefulWidget {
  final Board board;
  final double size;
  final bool showNumbers;
  final void Function(Point<int>)? onTap;
  final bool isSpeedRunModeEnabled;
  final TileTheme theme;

  /// When set (photo puzzle mode), tiles paint a slice of this decoded
  /// image instead of the tile palette + number.
  final ui.Image? photoImage;

  /// Optional tile coordinate highlighted by an active Hint before it moves.
  final Point<int>? highlightedHintPoint;

  /// Incremented on fresh shuffles to play a staggered diagonal wave deal.
  final int shuffleGeneration;

  /// Incremented on solve to play a triumphant diagonal wave + confetti burst.
  final int victoryGeneration;

  /// Whether expressive juice (particles, board shake, sparkles) is enabled.
  final bool enableVisualEffects;

  /// While held in Photo Mode, smoothly reveals the full intact reference photo.
  final bool isPeekingPhoto;

  /// Optional corner tile number badges in Photo Mode.
  final bool showPhotoNumbers;

  /// When true (Memory Mode after the initial memorize countdown), unmatched
  /// tile numbers fade out while locked-in tiles remain visible.
  final bool hideUnmatchedNumbers;

  /// When true (first 2 moves for a brand-new player), gently highlights tiles
  /// orthogonally adjacent to the empty space so the slide mechanic is obvious
  /// at a glance without a modal tutorial.
  final bool highlightMovableNeighbors;

  /// Callback emitting trauma impulses in `[0, 1]` for the board shake host.
  final void Function(double trauma)? onTrauma;

  const BoardWidget({
    super.key,
    required this.board,
    required this.size,
    this.showNumbers = true,
    this.isSpeedRunModeEnabled = false,
    this.theme = TileTheme.classic,
    this.photoImage,
    this.highlightedHintPoint,
    this.shuffleGeneration = 0,
    this.victoryGeneration = 0,
    this.enableVisualEffects = true,
    this.isPeekingPhoto = false,
    this.showPhotoNumbers = false,
    this.hideUnmatchedNumbers = false,
    this.highlightMovableNeighbors = false,
    this.onTrauma,
    this.onTap,
  });

  @override
  BoardWidgetState createState() => BoardWidgetState();
}

class BoardWidgetState extends State<BoardWidget>
    with TickerProviderStateMixin {
  static const _animMoveTag = "move";
  static const _animScaleTag = "scale";
  static const _animPopTag = "pop";
  static const _animGlintTag = "glint";
  static const _animWiggleTag = "wiggle";

  static const double _animDurationMultiplierNormal = 1.0;
  static const double _animDurationMultiplierSpeedRun = 0.52;

  static const int _animDurationBlinkHalf = 155;
  static const int _animDurationMove = 160;
  static const int _animDurationThemeChange = 280;

  static const double _kFriction = 0.015;
  static final double _kDecelerationRate = log(0.78) / log(0.9);
  static const double _initialVelocityPenetration = 3.065;

  static double _decelerationForFriction(double friction) =>
      friction * 61774.04968;

  static double _flingDuration({
    double friction = _kFriction,
    required double velocity,
  }) {
    final scaledFriction = friction * _decelerationForFriction(0.84);
    final deceleration = log(0.35 * velocity.abs() / scaledFriction);
    return exp(deceleration / (_kDecelerationRate - 1.0));
  }

  static double _flingOffset({
    double friction = _kFriction,
    required double velocity,
  }) {
    final duration = _flingDuration(friction: friction, velocity: velocity);
    return velocity * duration / _initialVelocityPenetration;
  }

  late List<_Chip> _chips = [];

  final BoardEffectsController _effects = BoardEffectsController();
  AnimationController? _themeChangeController;

  void Function(double, double)? _onPanEndDelegate;
  void Function(double, double)? _onPanUpdateDelegate;

  bool _isSpeedRunModeEnabled = false;

  bool get _isInteractiveBoard => widget.size >= 150 && widget.onTap != null;

  bool get _juiceEnabled =>
      _isInteractiveBoard &&
      widget.enableVisualEffects &&
      !AppMotion.disableAnimations(context);

  /// Safely forwards trauma impulses to an ancestor [TraumaShakeHost] after the
  /// current frame build finishes, preventing `setState() called during build`
  /// when moves/celebrations are detected inside [didUpdateWidget].
  void _emitTrauma(double amount) {
    if (!_juiceEnabled || widget.onTrauma == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onTrauma?.call(amount);
    });
  }

  int _animDurationMs(int duration) {
    if (AppMotion.disableAnimations(context)) return 0;
    final mult = _isSpeedRunModeEnabled
        ? _animDurationMultiplierSpeedRun
        : _animDurationMultiplierNormal;
    return max(16, (duration * mult).round());
  }

  @override
  void initState() {
    super.initState();
    _isSpeedRunModeEnabled = widget.isSpeedRunModeEnabled;
    _performSetBoard(newBoard: widget.board);
  }

  @override
  void didUpdateWidget(BoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isSpeedRunModeEnabled = widget.isSpeedRunModeEnabled;

    final isFreshShuffle =
        widget.shuffleGeneration != oldWidget.shuffleGeneration;
    _performSetBoard(
      newBoard: widget.board,
      oldBoard: oldWidget.board,
      isFreshShuffle: isFreshShuffle,
    );

    if (widget.victoryGeneration != oldWidget.victoryGeneration &&
        _isInteractiveBoard) {
      _playVictoryCelebration();
    }

    if (oldWidget.theme != widget.theme) {
      _startThemeChangeAnimation(oldWidget.theme, widget.theme);
    }

    if (!widget.enableVisualEffects && _effects.hasActive) {
      _effects.clear();
    }
  }

  void _startThemeChangeAnimation(TileTheme oldTheme, TileTheme newTheme) {
    _themeChangeController?.dispose();

    final durationMs = _animDurationMs(_animDurationThemeChange);
    if (durationMs == 0) {
      setState(() => _themeChangeController = null);
      return;
    }

    final controller = AnimationController(
      duration: Duration(milliseconds: durationMs),
      vsync: this,
    );
    _themeChangeController = controller;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animation =
        CurvedAnimation(parent: controller, curve: Curves.easeInOut);

    animation.addListener(() {
      if (!mounted) return;
      setState(() {
        for (final chip in _chips) {
          final from = _tileColors(oldTheme, chip.matched, isDark);
          final to = _tileColors(newTheme, chip.matched, isDark);
          chip.topColor = Color.lerp(from.top, to.top, animation.value)!;
          chip.bottomColor =
              Color.lerp(from.bottom, to.bottom, animation.value)!;
          chip.lipColor = Color.lerp(from.lip, to.lip, animation.value)!;
          chip.fontColor = Color.lerp(from.font, to.font, animation.value)!;
        }
      });
    });

    controller.forward().then<void>((_) {
      if (_themeChangeController == controller) {
        if (mounted) {
          setState(() => _themeChangeController = null);
        } else {
          _themeChangeController = null;
        }
      }
      controller.dispose();
    });
  }

  @override
  void dispose() {
    _themeChangeController?.dispose();
    _effects.dispose();
    for (final chip in _chips) {
      for (final controller in chip.animations.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  void _performSetPrevBoard() =>
      _performSetBoard(newBoard: widget.board, oldBoard: widget.board);

  void _performSetBoard({
    required Board newBoard,
    Board? oldBoard,
    bool isFreshShuffle = false,
  }) {
    final board = newBoard;
    if (oldBoard == null || board.chips.length != oldBoard.chips.length) {
      for (final chip in _chips) {
        for (final controller in chip.animations.values) {
          controller.dispose();
        }
        chip.animations.clear();
      }
      setState(() {
        _chips = board.chips.map((chip) {
          final x = chip.currentPoint.x / board.size;
          final y = chip.currentPoint.y / board.size;
          return _Chip(
            x,
            y,
            chip.currentPoint,
            matched: chip.currentPoint == chip.targetPoint,
          );
        }).toList();
      });
      return;
    }

    final movedChips = <(Chip, Point<int>, Point<int>)>[];
    final newlyLockedChips = <Chip>[];

    for (final chip in board.chips) {
      final extra = _chips[chip.number];
      final wasMatched = extra.matched;
      final isNowMatched = chip.currentPoint == chip.targetPoint;
      extra.matched = isNowMatched;

      if (extra.currentPoint != chip.currentPoint || extra.touched) {
        final wasCurrentPoint = extra.currentPoint;
        extra.touched = false;
        extra.isDragging = false;
        extra.currentPoint = chip.currentPoint;
        movedChips.add((chip, wasCurrentPoint, chip.currentPoint));

        if (!isFreshShuffle && isNowMatched && !wasMatched) {
          newlyLockedChips.add(chip);
        }
      }
    }

    if (movedChips.isEmpty) return;

    // Sort multi-tile slides in motion order for subtle domino stagger.
    final isMultiTileSlide = !isFreshShuffle &&
        movedChips.length > 1 &&
        movedChips.every((e) => e.$2.x == e.$3.x || e.$2.y == e.$3.y);

    if (isFreshShuffle) {
      HapticsManager.medium(context);
      for (final entry in movedChips) {
        final chip = entry.$1;
        final to = entry.$3;
        final diagonalOrder = to.x + to.y;
        _startBlinkAnimation(
          chip,
          to,
          delayMs: diagonalOrder * 18,
        );
      }
      return;
    }

    if (_isInteractiveBoard) {
      if (isMultiTileSlide) {
        HapticsManager.medium(context);
        _emitTrauma(0.14);
      } else {
        HapticsManager.light(context);
      }
    }

    for (var i = 0; i < movedChips.length; i++) {
      final (chip, from, to) = movedChips[i];
      if (from.x != to.x && from.y != to.y) {
        _startBlinkAnimation(chip, to);
      } else {
        _startMoveAnimation(
          chip,
          from,
          to,
          staggerMs: isMultiTileSlide ? i * 14 : 0,
        );
      }
    }

    // Celebrate newly locked tiles & completed rows/columns!
    if (_isInteractiveBoard && newlyLockedChips.isNotEmpty) {
      final completedLineChips = _findNewlyCompletedLineChips(oldBoard, board);
      if (completedLineChips.isNotEmpty) {
        _playLineCompleteCelebration(completedLineChips);
      } else {
        for (final chip in newlyLockedChips) {
          _playTileLockCelebration(chip);
        }
      }
    }
  }

  /// Returns all chips belonging to any row or column that became completely
  /// solved on [newBoard] compared to [oldBoard].
  List<Chip> _findNewlyCompletedLineChips(Board oldBoard, Board newBoard) {
    final n = newBoard.size;
    final celebratedNumbers = <int>{};
    final result = <Chip>[];

    bool isRowSolved(Board b, int row) {
      for (final c in b.chips) {
        if (c.targetPoint.y == row && c.currentPoint != c.targetPoint) {
          return false;
        }
      }
      return true;
    }

    bool isColSolved(Board b, int col) {
      for (final c in b.chips) {
        if (c.targetPoint.x == col && c.currentPoint != c.targetPoint) {
          return false;
        }
      }
      return true;
    }

    for (var r = 0; r < n; r++) {
      if (isRowSolved(newBoard, r) && !isRowSolved(oldBoard, r)) {
        final rowChips = newBoard.chips
            .where((c) => c.targetPoint.y == r)
            .toList()
          ..sort((a, b) => a.targetPoint.x.compareTo(b.targetPoint.x));
        for (final c in rowChips) {
          if (celebratedNumbers.add(c.number)) result.add(c);
        }
      }
    }

    for (var col = 0; col < n; col++) {
      if (isColSolved(newBoard, col) && !isColSolved(oldBoard, col)) {
        final colChips = newBoard.chips
            .where((c) => c.targetPoint.x == col)
            .toList()
          ..sort((a, b) => a.targetPoint.y.compareTo(b.targetPoint.y));
        for (final c in colChips) {
          if (celebratedNumbers.add(c.number)) result.add(c);
        }
      }
    }

    return result;
  }

  Offset _tileCenterOffset(Point<int> gridPoint) {
    final tileSize = widget.size / widget.board.size;
    return Offset(
      (gridPoint.x + 0.5) * tileSize,
      (gridPoint.y + 0.5) * tileSize,
    );
  }

  void _playTileLockCelebration(Chip chip) {
    if (!mounted) return;
    _startPopAnimation(chip, peakScale: 1.075, delayMs: 85);
    _startGlintAnimation(chip, delayMs: 70);

    if (_juiceEnabled) {
      final tileSize = widget.size / widget.board.size;
      _emitTrauma(0.18);
      _effects.emitTileLock(
        center: _tileCenterOffset(chip.currentPoint),
        tileSize: tileSize,
        accentColor: widget.theme.sparkColor,
      );
    }
  }

  void _playLineCompleteCelebration(List<Chip> lineChips) {
    if (!mounted) return;
    HapticsManager.medium(context);

    for (var i = 0; i < lineChips.length; i++) {
      _startPopAnimation(lineChips[i], peakScale: 1.10, delayMs: 60 + i * 38);
      _startGlintAnimation(lineChips[i], delayMs: 50 + i * 38);
    }

    if (_juiceEnabled) {
      final tileSize = widget.size / widget.board.size;
      _emitTrauma(0.36);
      _effects.emitLineComplete(
        tileCenters:
            lineChips.map((c) => _tileCenterOffset(c.currentPoint)).toList(),
        tileSize: tileSize,
        accentColor: widget.theme.sparkColor,
      );
    }
  }

  void _playVictoryCelebration() {
    if (!mounted) return;
    HapticsManager.heavy(context);

    for (final chip in widget.board.chips) {
      final diag = chip.currentPoint.x + chip.currentPoint.y;
      _startPopAnimation(chip, peakScale: 1.11, delayMs: diag * 45);
      _startGlintAnimation(chip, delayMs: diag * 45);
    }

    if (_juiceEnabled) {
      _emitTrauma(0.68);
      _effects.emitVictoryBurst(
        areaSize: Size(widget.size, widget.size),
        primaryAccent: widget.theme.sparkColor,
      );
    }
  }

  void _triggerInvalidTapFeedback(_Chip target, Chip chip) {
    if (!_isInteractiveBoard) return;
    HapticsManager.selection(context);
    if (ConfigUiContainer.of(context)?.isSoundEnabled ?? true) {
      SoundManager.playBump();
    }
    if (_juiceEnabled) {
      _emitTrauma(0.10);
    }
    if (AppMotion.disableAnimations(context)) return;

    final controller = AnimationController(
      duration: const Duration(milliseconds: 190),
      vsync: this,
    );
    controller.addListener(() {
      if (!mounted || chip.number >= _chips.length) return;
      final t = controller.value;
      // Smooth damped 2-cycle horizontal rejection shudder; snaps to 0.0 at 1.
      final damp = (1.0 - t);
      setState(() {
        _chips[chip.number].wiggleOffsetX = sin(t * pi * 4.0) * 4.2 * damp;
      });
    });

    _addAnimation(chip, _animWiggleTag, controller);
    controller.forward().then<void>((_) {
      if (mounted && chip.number < _chips.length) {
        setState(() => _chips[chip.number].wiggleOffsetX = 0.0);
      }
      _disposeAnimation(chip, _animWiggleTag);
    });
  }

  void _startMoveAnimation(
    Chip chip,
    Point<int> from,
    Point<int> point, {
    int staggerMs = 0,
  }) {
    final durationMs = _animDurationMs(_animDurationMove);
    if (durationMs == 0) {
      final board = widget.board;
      setState(() {
        _chips[chip.number]
          ..x = point.x / board.size
          ..y = point.y / board.size
          ..scaleX = 1.0
          ..scaleY = 1.0;
      });
      return;
    }

    final controller = AnimationController(
      duration: Duration(milliseconds: durationMs + staggerMs),
      vsync: this,
    );

    final target = _chips[chip.number];
    final board = widget.board;
    final oldX = target.x * board.size;
    final oldY = target.y * board.size;
    final horizontal = (point.x - from.x).abs() > (point.y - from.y).abs();
    final delayFrac =
        staggerMs == 0 ? 0.0 : (staggerMs / (durationMs + staggerMs));

    controller.addListener(() {
      if (!mounted || chip.number >= _chips.length) return;
      final rawT = ((controller.value - delayFrac) / (1.0 - delayFrac))
          .clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(rawT);
      final x = (oldX * (1.0 - eased) + point.x * eased) / board.size;
      final y = (oldY * (1.0 - eased) + point.y * eased) / board.size;

      // Subtle directional momentum stretch mid-slide + settle at rest (1.0).
      double sx = 1.0;
      double sy = 1.0;
      if (!_isSpeedRunModeEnabled && _juiceEnabled) {
        final stretch = sin(rawT * pi) * 0.038;
        if (horizontal) {
          sx = 1.0 + stretch;
          sy = 1.0 - stretch * 0.55;
        } else {
          sy = 1.0 + stretch;
          sx = 1.0 - stretch * 0.55;
        }
      }

      setState(() {
        target.x = x;
        target.y = y;
        target.scaleX = sx;
        target.scaleY = sy;
      });
    });

    _addAnimation(chip, _animMoveTag, controller);
    controller.forward().then<void>((_) {
      if (mounted && chip.number < _chips.length) {
        setState(() {
          _chips[chip.number]
            ..scaleX = 1.0
            ..scaleY = 1.0;
        });
      }
      _disposeAnimation(chip, _animMoveTag);
    });
  }

  void _startPopAnimation(
    Chip chip, {
    double peakScale = 1.08,
    int delayMs = 0,
  }) {
    if (AppMotion.disableAnimations(context)) return;
    const popMs = 230;
    final totalMs = popMs + delayMs;
    final controller = AnimationController(
      duration: Duration(milliseconds: totalMs),
      vsync: this,
    );
    final delayFrac = delayMs / totalMs;

    controller.addListener(() {
      if (!mounted || chip.number >= _chips.length) return;
      final raw = ((controller.value - delayFrac) / (1.0 - delayFrac))
          .clamp(0.0, 1.0);
      if (raw <= 0.0) return;

      // Quick rise to peakScale, springy ease-out settle back to strictly 1.0.
      double s;
      if (raw < 0.35) {
        final u = Curves.easeOutCubic.transform(raw / 0.35);
        s = 1.0 + (peakScale - 1.0) * u;
      } else {
        final u = Curves.easeOutBack.transform((raw - 0.35) / 0.65);
        s = peakScale - (peakScale - 1.0) * u;
      }
      setState(() {
        _chips[chip.number]
          ..scaleX = s
          ..scaleY = s;
      });
    });

    _addAnimation(chip, _animPopTag, controller);
    controller.forward().then<void>((_) {
      if (mounted && chip.number < _chips.length) {
        setState(() {
          _chips[chip.number]
            ..scaleX = 1.0
            ..scaleY = 1.0;
        });
      }
      _disposeAnimation(chip, _animPopTag);
    });
  }

  void _startGlintAnimation(Chip chip, {int delayMs = 0}) {
    if (!_juiceEnabled) return;
    const glintMs = 340;
    final totalMs = glintMs + delayMs;
    final controller = AnimationController(
      duration: Duration(milliseconds: totalMs),
      vsync: this,
    );
    final delayFrac = delayMs / totalMs;

    controller.addListener(() {
      if (!mounted || chip.number >= _chips.length) return;
      final raw = ((controller.value - delayFrac) / (1.0 - delayFrac))
          .clamp(0.0, 1.0);
      setState(() {
        _chips[chip.number].glintProgress = raw;
      });
    });

    _addAnimation(chip, _animGlintTag, controller);
    controller.forward().then<void>((_) {
      if (mounted && chip.number < _chips.length) {
        setState(() => _chips[chip.number].glintProgress = 0.0);
      }
      _disposeAnimation(chip, _animGlintTag);
    });
  }

  void _startBlinkAnimation(
    Chip chip,
    Point<int> point, {
    int delayMs = 0,
  }) {
    final halfMs = _animDurationMs(_animDurationBlinkHalf);
    if (halfMs == 0) {
      final board = widget.board;
      setState(() {
        _chips[chip.number]
          ..x = point.x / board.size
          ..y = point.y / board.size
          ..scaleX = 1.0
          ..scaleY = 1.0
          ..opacity = 1.0;
      });
      return;
    }

    final animMs = halfMs * 2;
    final totalMs = animMs + delayMs;
    final delayFrac = delayMs / totalMs;
    final controller = AnimationController(
      duration: Duration(milliseconds: totalMs),
      vsync: this,
    );

    final target = _chips[chip.number];
    final board = widget.board;
    var teleported = false;

    controller.addListener(() {
      if (!mounted || chip.number >= _chips.length) return;
      final raw = ((controller.value - delayFrac) / (1.0 - delayFrac))
          .clamp(0.0, 1.0);
      if (raw <= 0.0) return;

      final curved = Curves.easeInOutCubic.transform(raw);
      if (!teleported && curved >= 0.5) {
        teleported = true;
        target.x = point.x.toDouble() / board.size;
        target.y = point.y.toDouble() / board.size;
      }

      // Shrink cleanly to 0.72 + fade out, then spring back with slight pop.
      final distFromMid = (curved - 0.5).abs() * 2.0; // 1 -> 0 -> 1
      final scale = 0.74 + 0.26 * distFromMid;
      setState(() {
        target.scaleX = scale;
        target.scaleY = scale;
        target.opacity = distFromMid.clamp(0.0, 1.0);
      });
    });

    _addAnimation(chip, _animScaleTag, controller);
    controller.forward().then<void>((_) {
      if (mounted && chip.number < _chips.length) {
        setState(() {
          _chips[chip.number]
            ..x = point.x.toDouble() / board.size
            ..y = point.y.toDouble() / board.size
            ..scaleX = 1.0
            ..scaleY = 1.0
            ..opacity = 1.0;
        });
      }
      _disposeAnimation(chip, _animScaleTag);
    });
  }

  void _addAnimation(
    Chip chip,
    String tag,
    AnimationController controller,
  ) {
    if (chip.number >= _chips.length) return;
    final map = _chips[chip.number].animations;
    map[tag]?.dispose();
    map[tag] = controller;
  }

  void _disposeAnimation(Chip chip, String tag) {
    if (chip.number >= _chips.length) return;
    final map = _chips[chip.number].animations;
    map.remove(tag)?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = widget.size < 150;
    final tileSize = widget.size / board.size;

    final blank = _buildChipWidgetSkeleton(
      x: board.blank.x.toDouble() / board.size.toDouble(),
      y: board.blank.y.toDouble() / board.size.toDouble(),
      scaleX: 1.0,
      scaleY: 1.0,
      chip: (_) => Semantics(
        label: AppLocalizations.of(context)!.emptyTileLabel,
        child: const SizedBox.shrink(),
      ),
    );

    final chipsWidgets = board.chips.map(_buildChipWidget).toList();
    chipsWidgets.add(blank);

    final photoImage = widget.photoImage;

    final boardStack = Stack(
      clipBehavior: Clip.none,
      children: [
        // Recessed carved tray slot sockets underneath the tiles.
        if (!isCompact)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _TraySlotsPainter(
                  gridSize: board.size,
                  slotColor: widget.theme.traySlotColor(isDark),
                  bevelLightColor:
                      Colors.white.withValues(alpha: isDark ? 0.05 : 0.08),
                  slotPadding: 4.0,
                  radius: (tileSize * 0.18).clamp(9.0, 16.0),
                ),
              ),
            ),
          ),
        ...chipsWidgets,
        // Pooled particle & lock-in ring overlay
        if (!isCompact)
          Positioned.fill(
            child: BoardEffectsOverlay(controller: _effects),
          ),
        // Hold-to-peek intact original photo overlay in Photo Mode
        if (photoImage != null && !isCompact)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: widget.isPeekingPhoto ? 1.0 : 0.0,
                duration: AppMotion.duration(context, 160),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      painter: _FullPhotoPainter(image: photoImage),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: GestureDetector(
        onPanStart: (details) => onPanStart(context, details),
        onPanCancel: onPanCancel,
        onPanUpdate: onPanUpdate,
        onPanEnd: onPanEnd,
        onTapDown: onTapDown,
        child: boardStack,
      ),
    );
  }

  Widget _buildChipWidget(Chip chip) {
    final board = widget.board;
    final extra = _chips[chip.number];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final colors = _themeChangeController != null
        ? (
            top: extra.topColor,
            bottom: extra.bottomColor,
            lip: extra.lipColor,
            font: extra.fontColor,
          )
        : _tileColors(widget.theme, extra.matched, isDark);

    final photoImage = widget.photoImage;
    final photoSrcRect = photoImage != null
        ? computePhotoTileSrcRect(
            imageWidth: photoImage.width.toDouble(),
            imageHeight: photoImage.height.toDouble(),
            boardSize: board.size,
            targetPoint: chip.targetPoint,
          )
        : null;
    final text = photoImage != null
        ? null
        : (widget.showNumbers ? "${chip.number + 1}" : null);

    final isHinted = widget.highlightedHintPoint != null &&
        widget.highlightedHintPoint == chip.currentPoint;
    final manhattanToBlank =
        (chip.currentPoint.x - board.blank.x).abs() +
            (chip.currentPoint.y - board.blank.y).abs();
    var isGuidedNeighbor = false;
    if (widget.highlightMovableNeighbors && manhattanToBlank == 1) {
      final hasUnmatchedNeighbor = board.chips.any((other) {
        final d = (other.currentPoint.x - board.blank.x).abs() +
            (other.currentPoint.y - board.blank.y).abs();
        return d == 1 && other.currentPoint != other.targetPoint;
      });
      isGuidedNeighbor = !hasUnmatchedNeighbor || !extra.matched;
    }

    Point<int>? hintDirection;
    if (isHinted) {
      final after =
          Game.instance.findChipPositionAfterTap(board, point: chip.currentPoint);
      hintDirection = Point<int>(
        after.x - chip.currentPoint.x,
        after.y - chip.currentPoint.y,
      );
    }

    return _buildChipWidgetSkeleton(
      x: extra.x,
      y: extra.y,
      scaleX: extra.scaleX,
      scaleY: extra.scaleY,
      opacity: extra.opacity,
      wiggleOffsetX: extra.wiggleOffsetX,
      chip: (chipSize) => ChipWidget(
        text: text,
        topColor: colors.top,
        bottomColor: colors.bottom,
        lipColor: colors.lip,
        fontColor: colors.font,
        sparkColor: widget.theme.sparkColor,
        fontSize: (chipSize * 0.38).clamp(14.0, 38.0),
        size: widget.size,
        tileSize: chipSize,
        isMatched: extra.matched,
        isHinted: isHinted,
        isGuidedNeighbor: isGuidedNeighbor,
        hintDirection: hintDirection,
        isDragging: extra.isDragging,
        hideNumber:
            widget.hideUnmatchedNumbers && !extra.matched && photoImage == null,
        glintProgress: extra.glintProgress,
        photoImage: photoImage,
        photoSrcRect: photoSrcRect,
        photoOverlayNumber:
            photoImage != null && widget.showPhotoNumbers
                ? "${chip.number + 1}"
                : null,
        onPressed: !_isSpeedRunModeEnabled
            ? () => _handleChipTap(chip, extra)
            : null,
      ),
    );
  }

  void _handleChipTap(Chip chip, _Chip extra) {
    final board = widget.board;
    final nextPos =
        Game.instance.findChipPositionAfterTap(board, point: chip.currentPoint);
    if (nextPos == chip.currentPoint) {
      _triggerInvalidTapFeedback(extra, chip);
      return;
    }
    widget.onTap?.call(chip.currentPoint);
  }

  Widget _buildChipWidgetSkeleton({
    required double x,
    required double y,
    required double scaleX,
    required double scaleY,
    double opacity = 1.0,
    double wiggleOffsetX = 0.0,
    required Widget Function(double) chip,
  }) {
    final board = widget.board;
    final chipSize = widget.size / board.size;
    return Positioned(
      width: chipSize,
      height: chipSize,
      left: x * widget.size + wiggleOffsetX,
      top: y * widget.size,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
          child: chip(chipSize),
        ),
      ),
    );
  }

  void onTapDown(TapDownDetails details) {
    if (!_isSpeedRunModeEnabled) return;

    final activeChip = _findActiveChip(details.globalPosition);
    if (activeChip == null) return;

    final chipModel = widget.board.chips.firstWhere(
      (c) => c.currentPoint == activeChip.currentPoint,
      orElse: () => widget.board.chips.first,
    );
    _handleChipTap(chipModel, activeChip);
  }

  void onPanStart(BuildContext context, DragStartDetails details) {
    final board = widget.board;

    if (_isSpeedRunModeEnabled) {
      _onPanUpdateDelegate = null;
      _onPanEndDelegate = null;
      return;
    }

    final boardWidgetSize = widget.size;
    final chipWidgetSize = boardWidgetSize / board.size;

    final activeChip = _findActiveChip(details.globalPosition);
    if (activeChip == null) {
      // Started a swipe inside the empty socket: pull the adjacent tile from
      // the opposite direction into the blank on flick/drag release.
      var accumDx = 0.0;
      var accumDy = 0.0;
      _onPanUpdateDelegate = (dx, dy) {
        accumDx += dx;
        accumDy += dy;
      };
      _onPanEndDelegate = (vx, vy) {
        final scoreX = accumDx.abs() + vx.abs() * 0.05;
        final scoreY = accumDy.abs() + vy.abs() * 0.05;
        if (max(scoreX, scoreY) >= 18.0) {
          final Point<int> source;
          if (scoreX >= scoreY) {
            final dir = (accumDx + vx * 0.02) >= 0 ? -1 : 1;
            source = Point<int>(board.blank.x + dir, board.blank.y);
          } else {
            final dir = (accumDy + vy * 0.02) >= 0 ? -1 : 1;
            source = Point<int>(board.blank.x, board.blank.y + dir);
          }
          if (source.x >= 0 &&
              source.x < board.size &&
              source.y >= 0 &&
              source.y < board.size) {
            widget.onTap?.call(source);
          }
        }
        _onPanUpdateDelegate = null;
        _onPanEndDelegate = null;
      };
      return;
    }

    final game = Game.instance;
    final aPointInt = activeChip.currentPoint;
    final aPoint =
        Point<double>(aPointInt.x.toDouble(), aPointInt.y.toDouble());
    final aPointScaled = aPoint * chipWidgetSize;
    final bPointInt = game.findChipPositionAfterTap(board, point: aPointInt);
    if (bPointInt == aPointInt) {
      // Immovable tile dragged — give subtle rejection feedback.
      final chipModel =
          board.chips.firstWhere((c) => c.currentPoint == aPointInt);
      _triggerInvalidTapFeedback(activeChip, chipModel);
      _onPanUpdateDelegate = null;
      _onPanEndDelegate = null;
      return;
    }

    final bPoint =
        Point<double>(bPointInt.x.toDouble(), bPointInt.y.toDouble());
    final bPointScaled = bPoint * chipWidgetSize;

    final Point<double> fromPointScaled;
    final Point<double> toPointScaled;
    if (aPoint.x > bPoint.x || aPoint.y > bPoint.y) {
      fromPointScaled = bPointScaled;
      toPointScaled = aPointScaled;
    } else {
      fromPointScaled = aPointScaled;
      toPointScaled = bPointScaled;
    }

    final group =
        (game.findChips(board, point: activeChip.currentPoint).toList()
              ..sort((a, b) {
                final aDst = a.currentPoint.distanceTo(aPointInt);
                final bDst = b.currentPoint.distanceTo(aPointInt);
                return aDst.compareTo(bDst);
              }))
            .map((chip) =>
                _chips.firstWhere((c) => chip.currentPoint == c.currentPoint))
            .toList();

    setState(() {
      activeChip.isDragging = true;
    });

    _onPanUpdateDelegate = (double dx, double dy) {
      final x = max(min(activeChip.x * boardWidgetSize + dx, toPointScaled.x),
              fromPointScaled.x) /
          boardWidgetSize;
      final y = max(min(activeChip.y * boardWidgetSize + dy, toPointScaled.y),
              fromPointScaled.y) /
          boardWidgetSize;

      setState(() {
        activeChip.x = x;
        activeChip.y = y;
        activeChip.touched = true;
        activeChip.animations.remove(_animMoveTag)?.dispose();

        for (var i = 1; i < group.length; i++) {
          final prev = group[i - 1];
          final next = group[i];

          if (prev.currentPoint.x != next.currentPoint.x) {
            final overlap =
                chipWidgetSize - (next.x - prev.x).abs() * boardWidgetSize;
            if (overlap > 0) {
              if (next.currentPoint.x > prev.currentPoint.x) {
                next.x = (next.x * boardWidgetSize + overlap) / boardWidgetSize;
              } else {
                next.x = (next.x * boardWidgetSize - overlap) / boardWidgetSize;
              }
              next.touched = true;
              next.animations.remove(_animMoveTag)?.dispose();
            }
          } else {
            final overlap =
                chipWidgetSize - (next.y - prev.y).abs() * boardWidgetSize;
            if (overlap > 0) {
              if (next.currentPoint.y > prev.currentPoint.y) {
                next.y = (next.y * boardWidgetSize + overlap) / boardWidgetSize;
              } else {
                next.y = (next.y * boardWidgetSize - overlap) / boardWidgetSize;
              }
              next.touched = true;
              next.animations.remove(_animMoveTag)?.dispose();
            }
          }
        }
      });
    };

    _onPanEndDelegate = (double vx, double vy) {
      activeChip.isDragging = false;

      final offsetX = _flingOffset(velocity: vx);
      final offsetY = _flingOffset(velocity: vy);
      final x = max(
              min(activeChip.x * boardWidgetSize + offsetX, toPointScaled.x),
              fromPointScaled.x) /
          boardWidgetSize;
      final y = max(
              min(activeChip.y * boardWidgetSize + offsetY, toPointScaled.y),
              fromPointScaled.y) /
          boardWidgetSize;

      final newTouchChipPoint = Point(
        (x * board.size).round(),
        (y * board.size).round(),
      );

      if (newTouchChipPoint != activeChip.currentPoint) {
        widget.onTap?.call(activeChip.currentPoint);
      } else if (group.length >= 2) {
        final nextToTouchChip = group[1];
        final nextToTouchChipPoint = Point(
          (nextToTouchChip.x * board.size).round(),
          (nextToTouchChip.y * board.size).round(),
        );

        if (nextToTouchChipPoint != nextToTouchChip.currentPoint) {
          widget.onTap?.call(nextToTouchChip.currentPoint);
        } else {
          _performSetPrevBoard();
        }
      } else {
        _performSetPrevBoard();
      }

      _onPanEndDelegate = null;
      _onPanUpdateDelegate = null;
    };
  }

  _Chip? _findActiveChip(Offset globalPosition) {
    final board = widget.board;
    final boardWidgetSize = widget.size;
    final chipWidgetSize = boardWidgetSize / board.size;

    final box = context.findRenderObject() as RenderBox;
    final localPos = box.globalToLocal(globalPosition);
    final touchX = localPos.dx;
    final touchY = localPos.dy;

    for (final chip in _chips) {
      if (chip.x * boardWidgetSize <= touchX &&
          chip.x * boardWidgetSize + chipWidgetSize >= touchX &&
          chip.y * boardWidgetSize <= touchY &&
          chip.y * boardWidgetSize + chipWidgetSize >= touchY) {
        return chip;
      }
    }

    return null;
  }

  void onPanCancel() {
    if (_onPanEndDelegate == null && _onPanUpdateDelegate == null) return;
    for (final c in _chips) {
      c.isDragging = false;
    }
    _onPanEndDelegate = null;
    _onPanUpdateDelegate = null;
    _performSetPrevBoard();
  }

  void onPanUpdate(DragUpdateDetails details) {
    _onPanUpdateDelegate?.call(details.delta.dx, details.delta.dy);
  }

  void onPanEnd(DragEndDetails details) {
    _onPanEndDelegate?.call(
      details.velocity.pixelsPerSecond.dx,
      details.velocity.pixelsPerSecond.dy,
    );
  }
}

/// Paints the recessed carved slot sockets underneath every grid position so
/// sliding a tile reveals an authentic physical board pocket.
class _TraySlotsPainter extends CustomPainter {
  final int gridSize;
  final Color slotColor;
  final Color bevelLightColor;
  final double slotPadding;
  final double radius;

  const _TraySlotsPainter({
    required this.gridSize,
    required this.slotColor,
    required this.bevelLightColor,
    required this.slotPadding,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / gridSize;
    final fillPaint = Paint()..color = slotColor;
    final innerShadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.black.withValues(alpha: 0.32);
    final bottomHighlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = bevelLightColor;

    for (var y = 0; y < gridSize; y++) {
      for (var x = 0; x < gridSize; x++) {
        final rect = Rect.fromLTWH(
          x * cell + slotPadding,
          y * cell + slotPadding,
          cell - slotPadding * 2,
          cell - slotPadding * 2,
        );
        final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
        canvas.drawRRect(rrect, fillPaint);

        // Subtle inner carved shadow at top & soft catch-light on outer rim
        canvas.drawRRect(rrect.deflate(0.6), innerShadowPaint);
        canvas.drawRRect(rrect.inflate(0.5), bottomHighlightPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TraySlotsPainter oldDelegate) =>
      oldDelegate.gridSize != gridSize ||
      oldDelegate.slotColor != slotColor ||
      oldDelegate.radius != radius;
}

/// Paints the centered square crop of the full photo during Photo Peek.
class _FullPhotoPainter extends CustomPainter {
  final ui.Image image;

  const _FullPhotoPainter({required this.image});

  @override
  void paint(Canvas canvas, Size size) {
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final side = min(w, h);
    final src = Rect.fromLTWH((w - side) / 2, (h - side) / 2, side, side);
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _FullPhotoPainter oldDelegate) =>
      oldDelegate.image != image;
}

({Color top, Color bottom, Color lip, Color font}) _tileColors(
  TileTheme theme,
  bool matched,
  bool isDark,
) {
  if (matched) {
    return (
      top: theme.matchedTop,
      bottom: theme.matchedBottom,
      lip: theme.matchedLip,
      font: Colors.white,
    );
  }
  return (
    top: theme.unmatchedTop(isDark),
    bottom: theme.unmatchedBottom(isDark),
    lip: theme.unmatchedLip(isDark),
    font: theme.unmatchedText(isDark),
  );
}

class _Chip {
  double x = 0;
  double y = 0;

  bool touched = false;
  bool isDragging = false;

  double scaleX = 1.0;
  double scaleY = 1.0;
  double opacity = 1.0;
  double wiggleOffsetX = 0.0;
  double glintProgress = 0.0;

  bool matched;

  Color topColor = Colors.white;
  Color bottomColor = Colors.white;
  Color lipColor = Colors.grey;
  Color fontColor = Colors.black;

  Map<String, AnimationController> animations = {};

  Point<int> currentPoint;

  _Chip(
    this.x,
    this.y,
    this.currentPoint, {
    required this.matched,
  });
}
