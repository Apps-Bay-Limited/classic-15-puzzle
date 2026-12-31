import 'package:classic_15_puzzle/widgets/game/game_feel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
}
