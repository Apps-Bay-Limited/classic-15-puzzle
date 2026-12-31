import 'dart:math';

import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/domain/game.dart';
import 'package:classic_15_puzzle/domain/solver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PuzzleSolver', () {
    for (final size in [3, 4, 5]) {
      test('solves multiple shuffled hardest ${size}x$size boards to completion',
          () {
        final game = Game.instance;
        final maxSteps = size == 3 ? 40 : (size == 4 ? 180 : 380);

        for (var seed = 1; seed <= 5; seed++) {
          final rng = Random(seed * 1000 + size);
          var board = game.shuffle(
            game.hardest(Board.createNormal(size), random: rng),
            amount: size * size * 2,
            random: rng,
          );
          if (board.isSolved()) continue;

          var steps = 0;
          while (!board.isSolved() && steps < maxSteps) {
            final move = PuzzleSolver.findNextMove(board);
            expect(move, isNotNull,
                reason:
                    'Solver returned null on ${size}x$size seed=$seed step=$steps');
            final next = game.tap(board, point: move!);
            expect(next, isNot(same(board)),
                reason: 'Suggested move $move was illegal');
            board = next;
            steps++;
          }

          expect(board.isSolved(), isTrue,
              reason:
                  'Failed to solve ${size}x$size seed=$seed within $maxSteps steps');
        }
      });
    }

    test('returns null for an already solved board', () {
      for (final size in [3, 4, 5]) {
        expect(PuzzleSolver.findNextMove(Board.createNormal(size)), isNull);
      }
    });
  });
}
