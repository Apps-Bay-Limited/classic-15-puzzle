import 'dart:math';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/widgets/game/material/page.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/onboarding/tutorial_dialog.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/progression_container.dart';
import 'package:classic_15_puzzle/widgets/util/purchase_container.dart';
import 'package:classic_15_puzzle/widgets/util/theme_unlock_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_purchase_service.dart';
import 'fakes/fake_rewarded_ad_source.dart';

void main() {
  group('GameModeRules progressive unlock curve', () {
    test('introduces modes gradually one threshold at a time', () {
      // At 0 solves: only Classic is unlocked; only Move Limit is teased.
      expect(GameModeRules.unlockedModes(0), [GameMode.classic]);
      expect(
        GameModeRules.visibleModes(0),
        [GameMode.classic, GameMode.moveLimit],
      );

      // 1 solve unlocks Move Limit and reveals Blitz as the sole next teaser.
      expect(
        GameModeRules.newlyUnlockedMode(previousSolves: 0, newSolves: 1),
        GameMode.moveLimit,
      );
      expect(
        GameModeRules.visibleModes(1),
        [GameMode.classic, GameMode.moveLimit, GameMode.blitz],
      );

      // 2 solves unlocks nothing new yet.
      expect(
        GameModeRules.newlyUnlockedMode(previousSolves: 1, newSolves: 2),
        isNull,
      );

      // 3 solves unlocks Blitz and teases Memory (Marathon still hidden!).
      expect(
        GameModeRules.newlyUnlockedMode(previousSolves: 2, newSolves: 3),
        GameMode.blitz,
      );
      expect(
        GameModeRules.visibleModes(3),
        [GameMode.classic, GameMode.moveLimit, GameMode.blitz, GameMode.memory],
      );

      // 6 solves unlocks Memory and teases Marathon.
      expect(
        GameModeRules.newlyUnlockedMode(previousSolves: 5, newSolves: 6),
        GameMode.memory,
      );
      expect(GameModeRules.nextLockedMode(6), GameMode.marathon);

      // 10 solves unlocks Marathon — all modes unlocked.
      expect(
        GameModeRules.newlyUnlockedMode(previousSolves: 9, newSolves: 10),
        GameMode.marathon,
      );
      expect(GameModeRules.nextLockedMode(10), isNull);
      expect(GameModeRules.unlockedModes(10), GameMode.values);
    });

    test('computes fair move limits and escalating marathon configs', () {
      final board4 = Game.instance.hardest(Board.createNormal(4), random: Random(7));
      final limit = GameModeRules.moveLimitForBoard(board4);
      expect(limit, greaterThanOrEqualTo(68));

      expect(GameModeRules.marathonRoundConfig(1).boardSize, 3);
      expect(GameModeRules.marathonRoundConfig(2).boardSize, 3);
      expect(GameModeRules.marathonRoundConfig(3).boardSize, 4);
      expect(GameModeRules.marathonRoundConfig(6).boardSize, 5);
    });
  });

  group('ProgressionContainer persistence and progressive challenges', () {
    testWidgets('records solves, unlocks modes, and caps active challenges',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      late ProgressionContainerState prog;

      await tester.pumpWidget(
        ProgressionContainer(
          child: Builder(
            builder: (context) {
              prog = ProgressionContainer.of(context)!;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(prog.totalSolves, 0);
      expect(prog.hasAnyExtraModeUnlocked, isFalse);
      expect(prog.showModeSwitcher, isFalse);
      expect(prog.showHallOfFame, isFalse);
      expect(prog.showDailyChallenge, isFalse);

      // First solve unlocks Move Limit + Mode Switcher + Hall of Fame, while
      // Daily Challenge waits until solve #2.
      final unlocked1 = prog.recordSolve(
        result: const Result(steps: 50, time: 25000, size: 4, timestamp: 1),
        mode: GameMode.classic,
        usedHints: false,
      );
      await tester.pump();

      expect(unlocked1, GameMode.moveLimit);
      expect(prog.totalSolves, 1);
      expect(prog.hasAnyExtraModeUnlocked, isTrue);
      expect(prog.showModeSwitcher, isTrue);
      expect(prog.showHallOfFame, isTrue);
      expect(prog.showDailyChallenge, isFalse);
      expect(prog.hasSub30On4x4, isTrue);

      // Second solve unlocks Daily Challenge in the AppBar.
      prog.recordSolve(
        result: const Result(steps: 60, time: 35000, size: 4, timestamp: 2),
        mode: GameMode.classic,
        usedHints: false,
      );
      await tester.pump();
      expect(prog.showDailyChallenge, isTrue);

      // Visible challenges show completed milestones + at most 2 active goals.
      final visible = prog.visibleChallenges();
      final uncompletedCount = visible.where((c) => !c.isCompleted).length;
      expect(uncompletedCount, lessThanOrEqualTo(2));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('prog::total_solves'), 2);
    });
  });

  group('GamePresenterWidget new mode mechanics', () {
    Future<GamePresenterWidgetState> pumpPresenter(
      WidgetTester tester, {
      void Function(RunEndEvent)? onRunEnd,
    }) async {
      SharedPreferences.setMockInitialValues({});
      late GamePresenterWidgetState presenter;
      late ConfigUiContainerState config;

      await tester.pumpWidget(
        PurchaseContainer(
          service: FakePurchaseService(isAdsRemoved: true),
          child: ConfigUiContainer(
            child: MaterialApp(
              home: GamePresenterWidget(
                onRunEnd: onRunEnd,
                child: Builder(
                  builder: (context) {
                    presenter = GamePresenterWidget.of(context);
                    config = ConfigUiContainer.of(context)!;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      config.setSoundEnabled(false, save: false);
      await tester.pump();
      return presenter;
    }

    testWidgets('Move Limit initializes move budget and counts down per move',
        (tester) async {
      final presenter = await pumpPresenter(tester);
      presenter.playMode(GameMode.moveLimit, boardSize: 3, playSound: false);
      await tester.pump();

      expect(presenter.mode, GameMode.moveLimit);
      final initialLimit = presenter.moveLimit!;
      expect(presenter.movesRemaining, initialLimit);

      final blank = presenter.board.blank;
      final adjacent = blank.x > 0
          ? Point<int>(blank.x - 1, blank.y)
          : Point<int>(blank.x + 1, blank.y);
      presenter.tap(point: adjacent);
      await tester.pump();

      expect(presenter.movesRemaining, initialLimit - 1);
    });

    testWidgets('Memory mode conceals numbers after preview and Peek reveals',
        (tester) async {
      final presenter = await pumpPresenter(tester);
      presenter.playMode(GameMode.memory, boardSize: 3, playSound: false);
      await tester.pump();

      // Initially visible during memorize countdown
      expect(presenter.isMemoryConcealed, isFalse);
      expect(presenter.memoryPeeksRemaining, GameModeRules.memoryPeeksPerGame);

      // After 3 seconds, unmatched numbers conceal
      await tester.pump(GameModeRules.memoryInitialRevealDuration);
      expect(presenter.isMemoryConcealed, isTrue);
      expect(presenter.canUseMemoryPeek, isTrue);

      // Spending a Peek reveals numbers temporarily then re-conceals
      presenter.triggerMemoryPeek();
      await tester.pump();
      expect(presenter.isMemoryConcealed, isFalse);
      expect(
        presenter.memoryPeeksRemaining,
        GameModeRules.memoryPeeksPerGame - 1,
      );

      await tester.pump(GameModeRules.memoryPeekDuration);
      expect(presenter.isMemoryConcealed, isTrue);
    });

    testWidgets('Blitz mode initializes countdown and Marathon starts Round 1',
        (tester) async {
      final presenter = await pumpPresenter(tester);
      presenter.playMode(GameMode.blitz, boardSize: 4, playSound: false);
      await tester.pump();

      expect(presenter.hasCountdown, isTrue);
      expect(presenter.remainingTimeMs, GameModeRules.blitzInitialTimeMs(4));

      presenter.playMode(GameMode.marathon, playSound: false);
      await tester.pump();

      expect(presenter.mode, GameMode.marathon);
      expect(presenter.marathonRound, 1);
      expect(presenter.board.size, 3);
      expect(presenter.hasCountdown, isTrue);
    });

    testWidgets('playWarmup deals a friendly non-solved 4x4 board',
        (tester) async {
      final presenter = await pumpPresenter(tester);
      presenter.playWarmup(random: Random(42));
      await tester.pump();

      expect(presenter.isGameActive, isTrue);
      expect(presenter.board.size, 4);
      expect(presenter.board.isSolved(), isFalse);
      // Row 1 (1-4) and Col 1 (5, 9, 13) stay locked so newcomers grasp the goal
      // immediately and earn an encouraging first solve.
      expect(presenter.matchedCount, greaterThanOrEqualTo(7));
    });
  });

  group('Progressive UI chrome disclosure on GameMaterialPage', () {
    Future<void> pumpGamePage(
      WidgetTester tester, {
      required int initialSolves,
      bool hasSeenTutorial = false,
    }) async {
      SharedPreferences.setMockInitialValues({
        'prog::total_solves': initialSolves,
        'ui::has_seen_tutorial': hasSeenTutorial,
        'ui::sound_enabled': false,
        'ui::haptics_enabled': false,
      });

      await tester.pumpWidget(
        PurchaseContainer(
          service: FakePurchaseService(isAdsRemoved: true),
          child: ThemeUnlockContainer(
            adSource: FakeRewardedAdSource(),
            child: DailyChallengeContainer(
              child: ProgressionContainer(
                child: ConfigUiContainer(
                  child: MaterialApp(
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    home: const GamePresenterWidget(
                      child: GameMaterialPage(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Let first-frame warm-up / play timer complete cleanly.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }

    testWidgets('Stage 0 hides clutter, skips modal, and shows inline guide',
        (tester) async {
      await pumpGamePage(tester, initialSolves: 0, hasSeenTutorial: false);

      // No blocking tutorial dialog on first launch.
      expect(find.byType(TutorialDialog), findsNothing);

      // Top bar has Settings only — no Hall of Fame, no Daily, no 4x4 pill.
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
      expect(find.byIcon(Icons.calendar_today_rounded), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);

      // Inline beginner guide is visible before move 1.
      expect(find.byIcon(Icons.touch_app_rounded), findsOneWidget);

      // Minimal 2-button dock before first move (Hint + New game only).
      expect(find.byIcon(Icons.lightbulb_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(find.byIcon(Icons.undo_rounded), findsNothing);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);
    });

    testWidgets('Stage 1 reveals Mode/Size pill, Hall of Fame, and Pause',
        (tester) async {
      await pumpGamePage(tester, initialSolves: 1, hasSeenTutorial: true);

      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsNothing);
      expect(find.byIcon(Icons.touch_app_rounded), findsNothing);
      expect(find.byIcon(Icons.undo_rounded), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    });

    testWidgets('Stage 2 adds Daily Challenge to the AppBar', (tester) async {
      await pumpGamePage(tester, initialSolves: 2, hasSeenTutorial: true);

      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
    });
  });
}
