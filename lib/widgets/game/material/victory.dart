import 'package:classic_15_puzzle/data/result.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
import 'package:classic_15_puzzle/domain/rating.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/play_games.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/widgets/game/format.dart';
import 'package:classic_15_puzzle/widgets/game/mode_presentation.dart';
import 'package:classic_15_puzzle/widgets/shared/result_stat_item.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class GameVictoryDialog extends StatefulWidget {
  final Result result;
  final String Function(int) timeFormatter;
  final bool isNewBestTime;
  final bool isNewBestMoves;
  final bool wasDailyChallenge;
  final GameMode? newlyUnlockedMode;
  final VoidCallback? onTryUnlockedMode;
  final VoidCallback? onPlayAgain;

  const GameVictoryDialog({
    super.key,
    required this.result,
    this.timeFormatter = formatElapsedTime,
    this.isNewBestTime = false,
    this.isNewBestMoves = false,
    this.wasDailyChallenge = false,
    this.newlyUnlockedMode,
    this.onTryUnlockedMode,
    this.onPlayAgain,
  });

  @override
  State<GameVictoryDialog> createState() => _GameVictoryDialogState();
}

class _GameVictoryDialogState extends State<GameVictoryDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _iconScale;
  late final List<Animation<double>> _starScales;
  late final Animation<double> _statsIn;
  bool _hasStartedEntranceAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
    _iconScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.48, curve: Curves.elasticOut),
    );
    _starScales = [
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.62, curve: Curves.elasticOut),
      ),
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.74, curve: Curves.elasticOut),
      ),
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.42, 0.86, curve: Curves.elasticOut),
      ),
    ];
    _statsIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.42, 1.0, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStartedEntranceAnimation) return;
    _hasStartedEntranceAnimation = true;
    HapticsManager.victory(context);
    if (AppMotion.disableAnimations(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatTps(AppLocalizations l10n) {
    if (widget.result.time <= 0) return l10n.noDataPlaceholder;
    final seconds = widget.result.time / 1000.0;
    final tps = widget.result.steps / seconds;
    return l10n.tpsValue(tps.toStringAsFixed(1));
  }

  @override
  Widget build(BuildContext context) {
    final timeFormatted = widget.timeFormatter(widget.result.time);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final daily = DailyChallengeContainer.of(context);
    final isNewRecord = widget.isNewBestTime || widget.isNewBestMoves;
    final stars = PuzzleRating.starsFor(
      size: widget.result.size,
      steps: widget.result.steps,
    );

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
            ScaleTransition(
              scale: _iconScale,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.accentGold
                          .withValues(alpha: isDark ? 0.28 : 0.20),
                      colorScheme.primary
                          .withValues(alpha: isDark ? 0.24 : 0.14),
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.accentGold.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 36,
                  color: AppColors.accentGold,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Staggered 3-Star Efficiency Rating
            Semantics(
              label: l10n.starsEfficiencyLabel(stars),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final earned = index < stars;
                  final isCenter = index == 1;
                  return Padding(
                    padding: EdgeInsets.only(
                      left: 4,
                      right: 4,
                      bottom: isCenter ? 6 : 0,
                    ),
                    child: ScaleTransition(
                      scale: _starScales[index],
                      child: Icon(
                        earned ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: isCenter ? 34 : 26,
                        color: earned
                            ? AppColors.accentGold
                            : colorScheme.outlineVariant,
                        shadows: earned
                            ? [
                                Shadow(
                                  color: AppColors.accentGold
                                      .withValues(alpha: 0.42),
                                  blurRadius: 10,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            if (isNewRecord || widget.wasDailyChallenge) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  if (isNewRecord)
                    _VictoryBadge(
                      icon: Icons.auto_awesome_rounded,
                      label: l10n.newRecordBadge,
                      color: AppColors.accentGold,
                    ),
                  if (widget.wasDailyChallenge)
                    _VictoryBadge(
                      icon: Icons.local_fire_department_rounded,
                      label: daily != null && daily.streak > 0
                          ? l10n.dailyStreakLabel(
                              daily.streak,
                              daily.bestStreak,
                            )
                          : l10n.dailyChallengeDoneToday,
                      color: colorScheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              l10n.victoryTitle,
              textAlign: TextAlign.center,
              style: AppTypography.dialogTitle(context).copyWith(fontSize: 24),
            ),
            const SizedBox(height: 5),
            Text(
              l10n.victoryDescription('${widget.result.size}'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FadeTransition(
              opacity: _statsIn,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.14),
                  end: Offset.zero,
                ).animate(_statsIn),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ResultStatItem(
                          label: l10n.timeLabel,
                          value: timeFormatted,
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
                          value: '${widget.result.steps}',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 34,
                        color: colorScheme.outlineVariant,
                      ),
                      Expanded(
                        child: ResultStatItem(
                          label: l10n.speedTpsLabel,
                          value: _formatTps(l10n),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Celebratory progressive-unlock reveal card when this victory
            // unlocks the player's next mode!
            if (widget.newlyUnlockedMode != null) ...[
              _ModeUnlockRevealCard(
                mode: widget.newlyUnlockedMode!,
                onTryNow: widget.onTryUnlockedMode == null
                    ? null
                    : () {
                        HapticsManager.medium(context);
                        Navigator.of(context).pop();
                        widget.onTryUnlockedMode!.call();
                      },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (widget.onPlayAgain != null) ...[
              SizedBox(
                width: double.infinity,
                child: widget.newlyUnlockedMode != null
                    ? OutlinedButton.icon(
                        icon: const Icon(Icons.replay_rounded, size: 19),
                        label: Text(l10n.playAgainButton),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                        ),
                        onPressed: () {
                          HapticsManager.medium(context);
                          Navigator.of(context).pop();
                          widget.onPlayAgain!.call();
                        },
                      )
                    : FilledButton.icon(
                        icon: const Icon(Icons.replay_rounded, size: 20),
                        label: Text(l10n.playAgainButton),
                        onPressed: () {
                          HapticsManager.medium(context);
                          Navigator.of(context).pop();
                          widget.onPlayAgain!.call();
                        },
                      ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (PlayGamesContainer.of(context)?.isSupported == true)
                  TextButton.icon(
                    icon: const Icon(Icons.leaderboard_rounded, size: 18),
                    label: Text(l10n.rankingsButton),
                    onPressed: () {
                      final playGames = PlayGamesContainer.of(context);
                      playGames?.showLeaderboard(
                        key: PlayGames.getLeaderboardOfSize(widget.result.size),
                      );
                    },
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(l10n.shareButton),
                  onPressed: () {
                    final starBar = '${'★' * stars}${'☆' * (3 - stars)}';
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            '$starBar ${l10n.shareText('${widget.result.size}', timeFormatted, '${widget.result.steps}')}',
                      ),
                    );
                  },
                ),
                const Spacer(),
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

class _ModeUnlockRevealCard extends StatelessWidget {
  final GameMode mode;
  final VoidCallback? onTryNow;

  const _ModeUnlockRevealCard({
    required this.mode,
    this.onTryNow,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ModePresentation.accent(mode, colorScheme.primary);
    final modeTitle = ModePresentation.title(l10n, mode);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.22 : 0.13),
            AppColors.accentGold.withValues(alpha: isDark ? 0.12 : 0.07),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: accent.withValues(alpha: 0.42),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_open_rounded, size: 14, color: accent),
              const SizedBox(width: 5),
              Text(
                l10n.modeUnlockedBannerTitle,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.24 : 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(ModePresentation.icon(mode), size: 21, color: accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modeTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      ModePresentation.subtitle(l10n, mode),
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onTryNow != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: onTryNow,
                child: Text(l10n.tryModeButton(modeTitle).toUpperCase()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VictoryBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _VictoryBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
