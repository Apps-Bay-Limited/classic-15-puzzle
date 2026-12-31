import 'dart:math';

import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/domain/rating.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/widgets/game/board.dart';
import 'package:classic_15_puzzle/widgets/game/game_feel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PuzzleRating', () {
    test('awards 3, 2, or 1 stars monotonically by grid size and moves', () {
      expect(PuzzleRating.starsFor(size: 3, steps: 20), 3);
      expect(PuzzleRating.starsFor(size: 3, steps: 32), 2);
      expect(PuzzleRating.starsFor(size: 3, steps: 55), 1);

      expect(PuzzleRating.starsFor(size: 4, steps: 52), 3);
      expect(PuzzleRating.starsFor(size: 4, steps: 88), 2);
      expect(PuzzleRating.starsFor(size: 4, steps: 140), 1);

      expect(PuzzleRating.starsFor(size: 5, steps: 150), 3);
      expect(PuzzleRating.starsFor(size: 5, steps: 210), 2);
      expect(PuzzleRating.starsFor(size: 5, steps: 320), 1);
    });
  });

  group('TraumaShakeController', () {
    test('overlapping trauma hits accumulate and strictly decay to zero', () {
      final controller = TraumaShakeController(decayRate: 2.0);

      controller.addTrauma(0.4);
      controller.step(0.03); // 30ms later
      controller.addTrauma(0.5);

      expect(controller.trauma, greaterThan(0.7));
      expect(controller.isActive, isTrue);

      // Step through slightly more than 1 / decayRate seconds in 16ms frames.
      for (var i = 0; i < 45; i++) {
        controller.step(0.016);
      }

      expect(controller.trauma, 0.0);
      expect(controller.isActive, isFalse);
      expect(controller.offset, Offset.zero);
      expect(controller.rotation, 0.0);
    });

    test('setting strength to zero immediately resets and suppresses trauma',
        () {
      final controller = TraumaShakeController();
      controller.addTrauma(0.8);
      expect(controller.isActive, isTrue);

      controller.strength = 0.0;
      expect(controller.trauma, 0.0);
      expect(controller.offset, Offset.zero);
      expect(controller.rotation, 0.0);

      controller.addTrauma(0.9);
      expect(controller.trauma, 0.0);
      expect(controller.isActive, isFalse);
    });
  });

  group('BoardEffectsController', () {
    test('tile lock, line complete, and victory bursts finish cleanly', () {
      final controller = BoardEffectsController();

      controller.emitTileLock(
        center: const Offset(50, 50),
        tileSize: 64,
        accentColor: Colors.amber,
      );
      expect(controller.hasActive, isTrue);

      controller.emitLineComplete(
        tileCenters: const [Offset(32, 32), Offset(96, 32), Offset(160, 32)],
        tileSize: 64,
        accentColor: Colors.amber,
      );
      controller.emitVictoryBurst(
        areaSize: const Size(300, 300),
        primaryAccent: Colors.amber,
      );

      // Advance ~2.0 seconds in 20ms steps — every particle must expire.
      for (var i = 0; i < 110; i++) {
        controller.step(0.02);
      }

      expect(controller.hasActive, isFalse);
    });
  });

  group('BoardWidget + TraumaShakeHost integration', () {
    testWidgets(
      'locking a tile emits trauma safely post-frame without build-phase setState',
      (tester) async {
        final shakeController = TraumaShakeController();
        addTearDown(shakeController.dispose);

        final solved = Board.createNormal(3);
        // Move tile 8 left -> one move away from locking back into place.
        final oneAway = Game.instance.tap(solved, point: const Point(1, 2));

        Widget buildTree(Board b) => MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: TraumaShakeHost(
                    controller: shakeController,
                    child: BoardWidget(
                      board: b,
                      size: 280,
                      onTap: (_) {},
                      onTrauma: shakeController.addTrauma,
                    ),
                  ),
                ),
              ),
            );

        await tester.pumpWidget(buildTree(oneAway));
        await tester.pump();

        // Transitioning back to solved locks tile 8 and completes row 3!
        await tester.pumpWidget(buildTree(solved));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(shakeController.trauma, greaterThan(0.0));

        // Let trauma and particles decay cleanly to rest.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(shakeController.trauma, 0.0);
        expect(shakeController.offset, Offset.zero);
      },
    );
  });
}
