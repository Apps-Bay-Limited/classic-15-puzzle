import 'package:classic_15_puzzle/data/history.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/widgets/game/format.dart';
import 'package:classic_15_puzzle/widgets/game/mode_presentation.dart';
import 'package:classic_15_puzzle/widgets/shared/accent_stat_card.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/progression_container.dart';
import 'package:flutter/material.dart';

class HallOfFameDialog extends StatefulWidget {
  final GameHistory history;

  /// Grid size tab to open by default (defaults to 4x4).
  final int initialSize;

  /// Optionally opens straight onto the Mastery Challenges view.
  final bool initialShowChallenges;

  const HallOfFameDialog({
    super.key,
    required this.history,
    this.initialSize = 4,
    this.initialShowChallenges = false,
  });

  @override
  State<HallOfFameDialog> createState() => _HallOfFameDialogState();
}

class _HallOfFameDialogState extends State<HallOfFameDialog> {
  late bool _showChallenges = widget.initialShowChallenges;

  int get _initialIndex {
    if (widget.initialSize == 3) return 0;
    if (widget.initialSize == 5) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final progression = ProgressionContainer.of(context);
    final hasProgression =
        progression != null && progression.totalSolves >= 1;

    return DefaultTabController(
      length: 3,
      initialIndex: _initialIndex,
      child: AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    size: 20,
                    color: AppColors.accentGold,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.hallOfFameTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.dialogTitle(context),
                  ),
                ),
              ],
            ),
            if (hasProgression) ...[
              const SizedBox(height: AppSpacing.sm),
              _ViewModeChip(
                showChallenges: _showChallenges,
                recordsLabel: l10n.recordsTabLabel,
                challengesLabel: l10n.masteryTabLabel,
                onChanged: (v) => setState(() => _showChallenges = v),
              ),
            ],
          ],
        ),
        contentPadding: EdgeInsets.zero,
        content: SizedBox(
          width: double.maxFinite,
          height: AppSpacing.dialogContentHeight + 52,
          child: Column(
            children: [
              if (hasProgression && _showChallenges)
                Expanded(
                  child: _ChallengesView(progression: progression),
                )
              else ...[
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: TabBar(
                      tabs: [
                        Tab(height: 34, child: Text(l10n.gridSizeLabel('3'))),
                        Tab(height: 34, child: Text(l10n.gridSizeLabel('4'))),
                        Tab(height: 34, child: Text(l10n.gridSizeLabel('5'))),
                      ],
                      labelColor: colorScheme.onSurface,
                      unselectedLabelColor: colorScheme.onSurfaceVariant,
                      labelStyle: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      dividerColor: Colors.transparent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Expanded(
                  child: TabBarView(
                    children: [
                      _SizeStats(size: 3, history: widget.history),
                      _SizeStats(size: 4, history: widget.history),
                      _SizeStats(size: 5, history: widget.history),
                    ],
                  ),
                ),
              ],
              Divider(
                height: 1,
                thickness: 0.8,
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }
}

class _ViewModeChip extends StatelessWidget {
  final bool showChallenges;
  final String recordsLabel;
  final String challengesLabel;
  final ValueChanged<bool> onChanged;

  const _ViewModeChip({
    required this.showChallenges,
    required this.recordsLabel,
    required this.challengesLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MiniTogglePill(
              label: recordsLabel,
              active: !showChallenges,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _MiniTogglePill(
              label: challengesLabel,
              active: showChallenges,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTogglePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MiniTogglePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: active
            ? BoxDecoration(
                color: colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(9.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              )
            : null,
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color:
                active ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ChallengesView extends StatelessWidget {
  final ProgressionContainerState progression;

  const _ChallengesView({required this.progression});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dailyBest = DailyChallengeContainer.of(context)?.bestStreak ?? 0;
    final challenges =
        progression.visibleChallenges(dailyBestStreak: dailyBest);
    final nextMode = progression.nextLockedMode;
    final rank = progression.rank;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Mastery Rank Banner + Next Unlock Progress
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
                AppColors.accentGold.withValues(alpha: isDark ? 0.14 : 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: colorScheme.primary.withValues(alpha: 0.30),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accentGold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      ModePresentation.rankIcon(rank),
                      color: AppColors.accentGold,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ModePresentation.rankName(l10n, rank),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          l10n.masteryProgressLabel(progression.totalSolves),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (nextMode != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Builder(
                  builder: (context) {
                    final req = GameModeRules.unlockSolvesRequired(nextMode);
                    final rem = (req - progression.totalSolves).clamp(0, req);
                    final frac =
                        req <= 0 ? 1.0 : (progression.totalSolves / req).clamp(0.0, 1.0);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${ModePresentation.title(l10n, nextMode)} · ${l10n.modeUnlockProgressLabel(rem)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${progression.totalSolves}/$req',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 5,
                            backgroundColor:
                                colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final c in challenges) ...[
          _ChallengeRow(progress: c),
          const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  final MasteryChallengeProgress progress;

  const _ChallengeRow({required this.progress});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final done = progress.isCompleted;
    final accent = done ? AppColors.accentSuccess : colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: done
            ? AppColors.accentSuccess.withValues(alpha: 0.08)
            : colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(
          color: done
              ? AppColors.accentSuccess.withValues(alpha: 0.28)
              : colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              done
                  ? Icons.check_rounded
                  : ModePresentation.challengeIcon(progress.id),
              size: 18,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ModePresentation.challengeTitle(l10n, progress.id),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: done
                        ? colorScheme.onSurface
                        : colorScheme.onSurface,
                  ),
                ),
                if (!done && progress.target > 1) ...[
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress.fraction,
                      minHeight: 4,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '${progress.current}/${progress.target}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTypography.tabular,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeStats extends StatelessWidget {
  final int size;
  final GameHistory history;

  const _SizeStats({required this.size, required this.history});

  @override
  Widget build(BuildContext context) {
    final bestTime = history.bestTime[size];
    final bestMoves = history.bestMoves[size];
    final recent = history.log.where((r) => r.size == size).toList();
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    if (recent.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.emoji_events_outlined,
                  size: 30,
                  color: colorScheme.outline,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.noGamesYet,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                l10n.solveToSeeRecords,
                textAlign: TextAlign.center,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    final avgMs =
        recent.fold<int>(0, (sum, r) => sum + r.time) ~/ recent.length;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            Expanded(
              child: AccentStatCard.gold(
                label: l10n.bestTimeLabel,
                value: bestTime != null
                    ? formatElapsedTime(bestTime.time)
                    : l10n.noDataPlaceholder,
                icon: Icons.timer_rounded,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AccentStatCard.slate(
                label: l10n.minMovesLabel,
                value: bestMoves != null
                    ? '${bestMoves.steps}'
                    : l10n.noDataPlaceholder,
                icon: Icons.bolt_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: AccentStatCard(
                label: l10n.gamesSolvedLabel,
                value: '${recent.length}',
                icon: Icons.check_circle_outline_rounded,
                accentColor: AppColors.accentSuccess,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AccentStatCard(
                label: l10n.avgTimeLabel,
                value: formatElapsedTime(avgMs),
                icon: Icons.insights_rounded,
                accentColor: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.recentLogLabel, style: AppTypography.sectionHeader(context)),
        const SizedBox(height: AppSpacing.xs),
        ...recent.map(
          (result) => _LogItem(
            result: result,
            isBestTime: bestTime != null && result.time == bestTime.time,
            isBestMoves: bestMoves != null && result.steps == bestMoves.steps,
          ),
        ),
      ],
    );
  }
}

class _LogItem extends StatelessWidget {
  final Result result;
  final bool isBestTime;
  final bool isBestMoves;

  const _LogItem({
    required this.result,
    required this.isBestTime,
    required this.isBestMoves,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final date = DateTime.fromMillisecondsSinceEpoch(result.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.recentLogTimestamp(
                  '${date.day}',
                  '${date.month}',
                  '${date.hour}',
                  date.minute.toString().padLeft(2, '0'),
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  Text(
                    l10n.movesCount('${result.steps}'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                  if (isBestMoves) ...[
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.bolt_rounded,
                      size: 14,
                      color: AppColors.accentSlate,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Spacer(),
          if (isBestTime) ...[
            const Icon(
              Icons.emoji_events_rounded,
              size: 15,
              color: AppColors.accentGold,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            formatElapsedTime(result.time),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              fontFeatures: AppTypography.tabular,
              color: isBestTime ? AppColors.accentGold : colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
