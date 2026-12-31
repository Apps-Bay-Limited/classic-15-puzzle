import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/shared/result_stat_item.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:flutter/material.dart';

/// Clean, encouraging summary shown when a challenge run ends (Out of Moves,
/// Time's Up, or Endless Marathon clock expiration).
class RunEndDialog extends StatelessWidget {
  final RunEndEvent event;
  final int bestMarathonRound;
  final VoidCallback onTryAgain;
  final VoidCallback onBackToClassic;

  const RunEndDialog({
    super.key,
    required this.event,
    this.bestMarathonRound = 0,
    required this.onTryAgain,
    required this.onBackToClassic,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isMarathon = event.reason == RunEndReason.marathonComplete;
    final accent = isMarathon
        ? AppColors.accentGold
        : (event.reason == RunEndReason.timeUp
            ? const Color(0xFFD94A38)
            : const Color(0xFFD96B27));
    final icon = switch (event.reason) {
      RunEndReason.outOfMoves => Icons.track_changes_rounded,
      RunEndReason.timeUp => Icons.timer_off_rounded,
      RunEndReason.marathonComplete => Icons.all_inclusive_rounded,
    };
    final title = switch (event.reason) {
      RunEndReason.outOfMoves => l10n.outOfMovesTitle,
      RunEndReason.timeUp => l10n.timeUpTitle,
      RunEndReason.marathonComplete => l10n.marathonOverTitle,
    };
    final description = switch (event.reason) {
      RunEndReason.outOfMoves =>
        l10n.outOfMovesDescription(event.matched, event.total),
      RunEndReason.timeUp =>
        l10n.timeUpDescription(event.matched, event.total),
      RunEndReason.marathonComplete => l10n.marathonOverDescription(
          event.marathonRoundsCleared,
          event.totalSteps,
        ),
    };

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: isDark ? 0.22 : 0.13),
                border: Border.all(
                  color: accent.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 34, color: accent),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.dialogTitle(context).copyWith(fontSize: 23),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: isMarathon
                  ? Row(
                      children: [
                        Expanded(
                          child: ResultStatItem(
                            label: l10n.marathonRoundsClearedLabel,
                            value: '${event.marathonRoundsCleared}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: ResultStatItem(
                            label: l10n.marathonBestRoundLabel,
                            value:
                                '${bestMarathonRound > event.marathonRoundsCleared ? bestMarathonRound : event.marathonRoundsCleared}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: ResultStatItem(
                            label: l10n.movesLabel,
                            value: '${event.totalSteps}',
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: ResultStatItem(
                            label: l10n.movesLabel,
                            value: '${event.totalSteps}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: ResultStatItem(
                            label: l10n.gamesSolvedLabel,
                            value: '${event.matched}/${event.total}',
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: Text(l10n.tryAgainButton),
                onPressed: () {
                  HapticsManager.medium(context);
                  Navigator.of(context).pop();
                  onTryAgain();
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () {
                    HapticsManager.selection(context);
                    Navigator.of(context).pop();
                    onBackToClassic();
                  },
                  child: Text(l10n.backToClassicButton),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
