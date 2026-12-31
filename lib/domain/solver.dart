import 'dart:collection';
import 'dart:math';

import 'package:classic_15_puzzle/data/board.dart';

/// Fast sliding-puzzle hint solver supporting 3x3, 4x4, and 5x5 boards.
///
/// - On 3x3 (and near-solved 4x4 / 5x5 endgames), IDA* with Manhattan +
///   Linear Conflict finds the exact optimal next move in a few milliseconds.
/// - On mid-game 4x4 and 5x5 boards where full-board IDA* would exceed a
///   mobile frame budget, a fringe-reduction solver finds the exact optimal
///   move for the next unsolved outer row or column (single-tile BFS for
///   prefix tiles, exact 2-tile + blank A* for the last two tiles of each
///   row/column) before delegating the final 3x3 core to IDA*.
class PuzzleSolver {
  static const int _found = -1;
  static const int _notFound = -2;

  static Point<int>? findNextMove(Board board) {
    if (board.isSolved()) return null;

    final size = board.size;
    final state = List<int>.filled(size * size, 0);
    for (final chip in board.chips) {
      state[chip.currentPoint.y * size + chip.currentPoint.x] = chip.number + 1;
    }
    final blankIdx = board.blank.y * size + board.blank.x;
    state[blankIdx] = 0;

    // 1. Try exact IDA* (full budget for 3x3, fast endgame budget for 4x4/5x5).
    final idaBudget = size <= 3 ? 100000 : 18000;
    final exactPath = _solveIdaStar(state, size, blankIdx, maxNodes: idaBudget);
    if (exactPath != null && exactPath.isNotEmpty) {
      return exactPath.first;
    }

    // 2. For 4x4 and 5x5, use fringe-reduction subgoal planning.
    if (size > 3) {
      return _findFringeMove(state, size, blankIdx);
    }

    return null;
  }

  /// Reduces the board layer-by-layer (top row, then left column) until only
  /// the bottom-right 3x3 subgrid remains, returning the first move toward
  /// completing the earliest unfinished subgoal.
  static Point<int>? _findFringeMove(List<int> state, int size, int blankIdx) {
    final locked = List<bool>.filled(size * size, false);

    for (var layer = 0; layer < size - 3; layer++) {
      // --- Top row of current layer: y = layer, x = layer .. size - 1 ---
      for (var x = layer; x < size - 2; x++) {
        final goalIdx = layer * size + x;
        final tileVal = goalIdx + 1;
        if (state[goalIdx] == tileVal) {
          locked[goalIdx] = true;
          continue;
        }
        return _bfsSingleTile(
          state: state,
          size: size,
          blankIdx: blankIdx,
          tileVal: tileVal,
          goalIdx: goalIdx,
          locked: locked,
        );
      }

      // Last two tiles of the top row solved together:
      // (size - 2, layer) and (size - 1, layer).
      final rowEndA = layer * size + (size - 2);
      final rowEndB = layer * size + (size - 1);
      final tileA = rowEndA + 1;
      final tileB = rowEndB + 1;
      if (state[rowEndA] == tileA && state[rowEndB] == tileB) {
        locked[rowEndA] = true;
        locked[rowEndB] = true;
      } else {
        return _astarPairTiles(
          state: state,
          size: size,
          blankIdx: blankIdx,
          tileA: tileA,
          goalA: rowEndA,
          tileB: tileB,
          goalB: rowEndB,
          locked: locked,
        );
      }

      // --- Left column of current layer: x = layer, y = layer + 1 .. size - 1 ---
      for (var y = layer + 1; y < size - 2; y++) {
        final goalIdx = y * size + layer;
        final tileVal = goalIdx + 1;
        if (state[goalIdx] == tileVal) {
          locked[goalIdx] = true;
          continue;
        }
        return _bfsSingleTile(
          state: state,
          size: size,
          blankIdx: blankIdx,
          tileVal: tileVal,
          goalIdx: goalIdx,
          locked: locked,
        );
      }

      // Last two tiles of the left column solved together:
      // (layer, size - 2) and (layer, size - 1).
      final colEndA = (size - 2) * size + layer;
      final colEndB = (size - 1) * size + layer;
      final colTileA = colEndA + 1;
      final colTileB = colEndB + 1;
      if (state[colEndA] == colTileA && state[colEndB] == colTileB) {
        locked[colEndA] = true;
        locked[colEndB] = true;
      } else {
        return _astarPairTiles(
          state: state,
          size: size,
          blankIdx: blankIdx,
          tileA: colTileA,
          goalA: colEndA,
          tileB: colTileB,
          goalB: colEndB,
          locked: locked,
        );
      }
    }

    // All outer layers are locked — extract the remaining bottom-right 3x3
    // subgrid and solve it optimally with IDA*.
    final offset = size - 3;
    final subState = List<int>.filled(9, 0);
    var subBlankIdx = 0;

    // Map each global tile number in the bottom-right 3x3 to 1..8.
    final valueToSub = <int, int>{};
    var nextSubVal = 1;
    for (var sy = 0; sy < 3; sy++) {
      for (var sx = 0; sx < 3; sx++) {
        final globalGoalVal = (offset + sy) * size + (offset + sx) + 1;
        if (sy == 2 && sx == 2) continue;
        valueToSub[globalGoalVal] = nextSubVal++;
      }
    }

    for (var sy = 0; sy < 3; sy++) {
      for (var sx = 0; sx < 3; sx++) {
        final globalVal = state[(offset + sy) * size + (offset + sx)];
        final subIdx = sy * 3 + sx;
        if (globalVal == 0) {
          subState[subIdx] = 0;
          subBlankIdx = subIdx;
        } else {
          final mapped = valueToSub[globalVal];
          if (mapped == null) return null;
          subState[subIdx] = mapped;
        }
      }
    }

    final subPath = _solveIdaStar(subState, 3, subBlankIdx, maxNodes: 100000);
    if (subPath != null && subPath.isNotEmpty) {
      final first = subPath.first;
      return Point<int>(first.x + offset, first.y + offset);
    }
    return null;
  }

  /// Exact BFS on (tilePos, blankPos) — at most 600 states on a 5x5 board —
  /// to find the shortest legal move sequence bringing [tileVal] to [goalIdx]
  /// without entering any [locked] cell. Returns the first move's coordinate.
  static Point<int>? _bfsSingleTile({
    required List<int> state,
    required int size,
    required int blankIdx,
    required int tileVal,
    required int goalIdx,
    required List<bool> locked,
  }) {
    final total = size * size;
    final startTile = state.indexOf(tileVal);
    if (startTile == -1 || startTile == goalIdx) return null;

    int encode(int tilePos, int blankPos) => tilePos * total + blankPos;

    final startKey = encode(startTile, blankIdx);
    final visited = List<bool>.filled(total * total, false);
    final firstMoveOf = List<int>.filled(total * total, -1);
    final queue = Queue<int>();

    visited[startKey] = true;
    queue.add(startKey);

    const dx = [0, 0, 1, -1];
    const dy = [1, -1, 0, 0];

    while (queue.isNotEmpty) {
      final key = queue.removeFirst();
      final tilePos = key ~/ total;
      final bPos = key % total;

      if (tilePos == goalIdx) {
        final first = firstMoveOf[key];
        if (first >= 0) {
          return Point<int>(first % size, first ~/ size);
        }
        return null;
      }

      final bx = bPos % size;
      final by = bPos ~/ size;

      for (var d = 0; d < 4; d++) {
        final nx = bx + dx[d];
        final ny = by + dy[d];
        if (nx < 0 || nx >= size || ny < 0 || ny >= size) continue;
        final nIdx = ny * size + nx;
        if (locked[nIdx]) continue;

        final nextTile = (nIdx == tilePos) ? bPos : tilePos;
        final nextKey = encode(nextTile, nIdx);
        if (visited[nextKey]) continue;

        visited[nextKey] = true;
        firstMoveOf[nextKey] = firstMoveOf[key] == -1 ? nIdx : firstMoveOf[key];
        queue.add(nextKey);
      }
    }

    return null;
  }

  /// Exact A* on (posA, posB, blankPos) — at most ~9,000 states on a 5x5 board
  /// — to place the final pair of a row or column simultaneously without ever
  /// deadlocking or disturbing [locked] cells.
  static Point<int>? _astarPairTiles({
    required List<int> state,
    required int size,
    required int blankIdx,
    required int tileA,
    required int goalA,
    required int tileB,
    required int goalB,
    required List<bool> locked,
  }) {
    final total = size * size;
    final startA = state.indexOf(tileA);
    final startB = state.indexOf(tileB);
    if (startA == -1 || startB == -1) return null;

    int encode(int a, int b, int blank) => (a * total + b) * total + blank;

    int manhattan(int from, int to) =>
        (from % size - to % size).abs() + (from ~/ size - to ~/ size).abs();

    int heuristic(int a, int b, int blank) {
      final da = manhattan(a, goalA);
      final db = manhattan(b, goalB);
      // Slight tie-breaker toward keeping blank close to whichever tile still
      // needs to move.
      var blankPull = 0;
      if (da > 0 && db > 0) {
        blankPull = min(manhattan(blank, a), manhattan(blank, b)) - 1;
      } else if (da > 0) {
        blankPull = manhattan(blank, a) - 1;
      } else if (db > 0) {
        blankPull = manhattan(blank, b) - 1;
      }
      return da + db + max(0, blankPull);
    }

    final stateSpace = total * total * total;
    final gScore = List<int>.filled(stateSpace, 1 << 20);
    final firstMoveOf = List<int>.filled(stateSpace, -1);

    // Bucketed priority queue (f <= 200) for O(1) push/pop without extra deps.
    const maxF = 256;
    final buckets = List<List<int>>.generate(maxF, (_) => <int>[]);

    final startKey = encode(startA, startB, blankIdx);
    gScore[startKey] = 0;
    final startF = min(maxF - 1, heuristic(startA, startB, blankIdx));
    buckets[startF].add(startKey);
    var minBucket = startF;

    const dx = [0, 0, 1, -1];
    const dy = [1, -1, 0, 0];

    while (minBucket < maxF) {
      while (minBucket < maxF && buckets[minBucket].isEmpty) {
        minBucket++;
      }
      if (minBucket >= maxF) break;

      final key = buckets[minBucket].removeLast();
      final currentG = gScore[key];

      final bPos = key % total;
      final rem = key ~/ total;
      final posB = rem % total;
      final posA = rem ~/ total;

      // Skip stale entries whose f exceeded the bucket we popped from.
      final expectedF = min(maxF - 1, currentG + heuristic(posA, posB, bPos));
      if (expectedF > minBucket) continue;

      if (posA == goalA && posB == goalB) {
        final first = firstMoveOf[key];
        if (first >= 0) {
          return Point<int>(first % size, first ~/ size);
        }
        return null;
      }

      final bx = bPos % size;
      final by = bPos ~/ size;
      final nextG = currentG + 1;

      for (var d = 0; d < 4; d++) {
        final nx = bx + dx[d];
        final ny = by + dy[d];
        if (nx < 0 || nx >= size || ny < 0 || ny >= size) continue;
        final nIdx = ny * size + nx;
        if (locked[nIdx]) continue;

        final nextA = (nIdx == posA) ? bPos : posA;
        final nextB = (nIdx == posB) ? bPos : posB;
        final nextKey = encode(nextA, nextB, nIdx);

        if (nextG < gScore[nextKey]) {
          gScore[nextKey] = nextG;
          firstMoveOf[nextKey] =
              firstMoveOf[key] == -1 ? nIdx : firstMoveOf[key];
          final f = min(maxF - 1, nextG + heuristic(nextA, nextB, nIdx));
          buckets[f].add(nextKey);
          if (f < minBucket) minBucket = f;
        }
      }
    }

    return null;
  }

  static List<Point<int>>? _solveIdaStar(
    List<int> initialState,
    int size,
    int blankIndex, {
    required int maxNodes,
  }) {
    final state = List<int>.of(initialState);
    final targetState =
        List<int>.generate(size * size - 1, (i) => i + 1)..add(0);

    var threshold = _calculateHeuristic(state, size);
    final path = <Point<int>>[];

    var totalNodesEvaluated = 0;

    const dx = [0, 0, 1, -1];
    const dy = [1, -1, 0, 0];

    int search(
      int blankIdx,
      int prevBlankIdx,
      int g,
      int thresh,
    ) {
      totalNodesEvaluated++;
      if (totalNodesEvaluated > maxNodes) {
        return _notFound;
      }

      final h = _calculateHeuristic(state, size);
      final f = g + h;
      if (f > thresh) {
        return f;
      }
      if (h == 0 && _isGoal(state, targetState)) {
        return _found;
      }

      var minVal = 999999;

      final x = blankIdx % size;
      final y = blankIdx ~/ size;

      for (var d = 0; d < 4; d++) {
        final nx = x + dx[d];
        final ny = y + dy[d];

        if (nx < 0 || nx >= size || ny < 0 || ny >= size) continue;
        final newBlankIdx = ny * size + nx;
        // Never immediately undo the move that brought us here.
        if (newBlankIdx == prevBlankIdx) continue;

        final temp = state[blankIdx];
        state[blankIdx] = state[newBlankIdx];
        state[newBlankIdx] = temp;

        path.add(Point<int>(nx, ny));
        final t = search(newBlankIdx, blankIdx, g + 1, thresh);
        if (t == _found) {
          return _found;
        }
        if (t == _notFound) {
          return _notFound;
        }
        if (t < minVal) {
          minVal = t;
        }
        path.removeLast();

        state[newBlankIdx] = state[blankIdx];
        state[blankIdx] = temp;
      }

      return minVal;
    }

    while (totalNodesEvaluated <= maxNodes) {
      final res = search(blankIndex, -1, 0, threshold);
      if (res == _found) {
        return path;
      }
      if (res == _notFound || res >= 999999) {
        break;
      }
      threshold = res;
    }

    return null;
  }

  static bool _isGoal(List<int> state, List<int> target) {
    for (var i = 0; i < state.length; i++) {
      if (state[i] != target[i]) return false;
    }
    return true;
  }

  static int _calculateHeuristic(List<int> state, int size) {
    var distance = 0;

    // Manhattan distance
    for (var i = 0; i < state.length; i++) {
      final value = state[i];
      if (value == 0) continue;

      final targetX = (value - 1) % size;
      final targetY = (value - 1) ~/ size;
      final currentX = i % size;
      final currentY = i ~/ size;

      distance += (targetX - currentX).abs() + (targetY - currentY).abs();
    }

    // Linear conflict - rows
    for (var r = 0; r < size; r++) {
      for (var i = 0; i < size; i++) {
        final v1 = state[r * size + i];
        if (v1 == 0) continue;

        final targetRow1 = (v1 - 1) ~/ size;
        if (targetRow1 != r) continue;

        for (var j = i + 1; j < size; j++) {
          final v2 = state[r * size + j];
          if (v2 == 0) continue;

          final targetRow2 = (v2 - 1) ~/ size;
          if (targetRow2 != r) continue;

          if ((v1 - 1) % size > (v2 - 1) % size) {
            distance += 2;
          }
        }
      }
    }

    // Linear conflict - columns
    for (var c = 0; c < size; c++) {
      for (var i = 0; i < size; i++) {
        final v1 = state[i * size + c];
        if (v1 == 0) continue;

        final targetCol1 = (v1 - 1) % size;
        if (targetCol1 != c) continue;

        for (var j = i + 1; j < size; j++) {
          final v2 = state[j * size + c];
          if (v2 == 0) continue;

          final targetCol2 = (v2 - 1) % size;
          if (targetCol2 != c) continue;

          if ((v1 - 1) ~/ size > (v2 - 1) ~/ size) {
            distance += 2;
          }
        }
      }
    }

    return distance;
  }
}
