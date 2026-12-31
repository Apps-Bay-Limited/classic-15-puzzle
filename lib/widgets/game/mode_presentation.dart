import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Shared display metadata (localized names, subtitles, icons, accent tints)
/// for [GameMode], [MasteryRankId], and [MasteryChallengeId].
abstract final class ModePresentation {
  static String title(AppLocalizations l10n, GameMode mode) => switch (mode) {
        GameMode.classic => l10n.modeClassicTitle,
        GameMode.moveLimit => l10n.modeMoveLimitTitle,
        GameMode.blitz => l10n.modeBlitzTitle,
        GameMode.memory => l10n.modeMemoryTitle,
        GameMode.marathon => l10n.modeMarathonTitle,
      };

  static String subtitle(AppLocalizations l10n, GameMode mode) =>
      switch (mode) {
        GameMode.classic => l10n.modeClassicSubtitle,
        GameMode.moveLimit => l10n.modeMoveLimitSubtitle,
        GameMode.blitz => l10n.modeBlitzSubtitle,
        GameMode.memory => l10n.modeMemorySubtitle,
        GameMode.marathon => l10n.modeMarathonSubtitle,
      };

  static IconData icon(GameMode mode) => switch (mode) {
        GameMode.classic => Icons.grid_view_rounded,
        GameMode.moveLimit => Icons.track_changes_rounded,
        GameMode.blitz => Icons.bolt_rounded,
        GameMode.memory => Icons.visibility_off_rounded,
        GameMode.marathon => Icons.all_inclusive_rounded,
      };

  static Color accent(
    GameMode mode,
    Color fallbackPrimary, {
    bool isDark = false,
  }) =>
      switch (mode) {
        GameMode.classic => fallbackPrimary,
        GameMode.moveLimit =>
            isDark ? const Color(0xFFF0914E) : const Color(0xFFD96B27),
        GameMode.blitz =>
            isDark ? const Color(0xFFFF7A68) : const Color(0xFFD94A38),
        GameMode.memory =>
            isDark ? const Color(0xFF84B4FF) : const Color(0xFF4263A8),
        GameMode.marathon => AppColors.accentGold,
      };

  static String rankName(AppLocalizations l10n, MasteryRankId rank) =>
      switch (rank) {
        MasteryRankId.apprentice => l10n.rankApprentice,
        MasteryRankId.tactician => l10n.rankTactician,
        MasteryRankId.speedster => l10n.rankSpeedster,
        MasteryRankId.grandmaster => l10n.rankGrandmaster,
        MasteryRankId.legend => l10n.rankLegend,
      };

  static IconData rankIcon(MasteryRankId rank) => switch (rank) {
        MasteryRankId.apprentice => Icons.explore_rounded,
        MasteryRankId.tactician => Icons.extension_rounded,
        MasteryRankId.speedster => Icons.bolt_rounded,
        MasteryRankId.grandmaster => Icons.workspace_premium_rounded,
        MasteryRankId.legend => Icons.military_tech_rounded,
      };

  static String challengeTitle(
    AppLocalizations l10n,
    MasteryChallengeId id,
  ) =>
      switch (id) {
        MasteryChallengeId.firstWin => l10n.challengeFirstWin,
        MasteryChallengeId.threeStarClear => l10n.challengeThreeStar,
        MasteryChallengeId.noHintMaster => l10n.challengeNoHint,
        MasteryChallengeId.moveLimitClear => l10n.challengeMoveLimit,
        MasteryChallengeId.blitzClear => l10n.challengeBlitz,
        MasteryChallengeId.speedDemon4x4 => l10n.challengeSpeed4x4,
        MasteryChallengeId.memoryClear => l10n.challengeMemory,
        MasteryChallengeId.marathonRound5 => l10n.challengeMarathon5,
        MasteryChallengeId.dailyStreak3 => l10n.challengeDaily3,
      };

  static IconData challengeIcon(MasteryChallengeId id) => switch (id) {
        MasteryChallengeId.firstWin => Icons.flag_rounded,
        MasteryChallengeId.threeStarClear => Icons.star_rounded,
        MasteryChallengeId.noHintMaster => Icons.psychology_rounded,
        MasteryChallengeId.moveLimitClear => Icons.track_changes_rounded,
        MasteryChallengeId.blitzClear => Icons.bolt_rounded,
        MasteryChallengeId.speedDemon4x4 => Icons.speed_rounded,
        MasteryChallengeId.memoryClear => Icons.visibility_off_rounded,
        MasteryChallengeId.marathonRound5 => Icons.all_inclusive_rounded,
        MasteryChallengeId.dailyStreak3 => Icons.local_fire_department_rounded,
      };
}
