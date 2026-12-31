import 'package:classic_15_puzzle/data/history.dart';
import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/widgets/game/format.dart';
import 'package:classic_15_puzzle/widgets/shared/accent_stat_card.dart';
import 'package:flutter/material.dart';

class HallOfFameDialog extends StatelessWidget {
  final GameHistory history;

  /// Grid size tab to open by default (defaults to 4x4).
  final int initialSize;

  const HallOfFameDialog({
    super.key,
    required this.history,
    this.initialSize = 4,
  });

  int get _initialIndex {
    if (initialSize == 3) return 0;
    if (initialSize == 5) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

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
        title: Row(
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
                style: AppTypography.dialogTitle(context),
              ),
            ),
          ],
        ),
        contentPadding: EdgeInsets.zero,
        content: SizedBox(
          width: double.maxFinite,
          height: AppSpacing.dialogContentHeight + 52,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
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
                    _SizeStats(size: 3, history: history),
                    _SizeStats(size: 4, history: history),
                    _SizeStats(size: 5, history: history),
                  ],
                ),
              ),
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

    final avgMs = recent.fold<int>(0, (sum, r) => sum + r.time) ~/ recent.length;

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
