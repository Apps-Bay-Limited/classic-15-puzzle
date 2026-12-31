/// Computes a fair 1–3 star efficiency rating for a completed puzzle based on
/// grid size and total moves taken.
abstract final class PuzzleRating {
  /// Returns `3`, `2`, or `1` stars.
  ///
  /// Thresholds reflect solid human solving benchmarks:
  /// - 3x3 (8-puzzle, God's number 31): <= 26 (3★), <= 40 (2★)
  /// - 4x4 (15-puzzle, avg optimal ~53): <= 68 (3★), <= 105 (2★)
  /// - 5x5 (24-puzzle): <= 165 (3★), <= 240 (2★)
  static int starsFor({required int size, required int steps}) {
    final (threeStarMax, twoStarMax) = switch (size) {
      3 => (26, 40),
      4 => (68, 105),
      5 => (165, 240),
      _ => (size * size * 5, size * size * 8),
    };

    if (steps <= threeStarMax) return 3;
    if (steps <= twoStarMax) return 2;
    return 1;
  }
}
