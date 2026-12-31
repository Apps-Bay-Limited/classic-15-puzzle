import 'package:flutter/material.dart';

/// Semantic color tokens for Classic 15 Puzzle.
///
/// Built around a cohesive warm-stone neutral family and a single burnished
/// caramel-amber brand accent matching the physical walnut/ceramic app icon.
abstract final class AppColors {
  static const seed = Color(0xFFC56A24);

  // Warm alabaster light palette
  static const lightSurface = Color(0xFFFAF6F1);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightCardMuted = Color(0xFFF2EBE2);
  static const lightBorder = Color(0xFFE6DDD2);

  // Warm espresso-obsidian dark palette
  static const darkSurface = Color(0xFF151210);
  static const darkCard = Color(0xFF211C19);
  static const darkCardMuted = Color(0xFF2A2420);
  static const darkBorder = Color(0xFF3A312B);

  static const splash = Color(0xFFFAF6F1);

  /// Primary burnished caramel-amber tile fill (matches the hero "15" tile).
  static const tileFill = Color(0xFFC56A24);

  /// Warm celebratory gold for records, streaks, and victory accents.
  static const accentGold = Color(0xFFE09F24);

  /// Muted bronze-slate for secondary telemetry metrics.
  static const accentSlate = Color(0xFF5D768A);

  /// Positive pace / completion emerald.
  static const accentSuccess = Color(0xFF2E8560);
}
