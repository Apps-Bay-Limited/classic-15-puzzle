import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/theme/tile_theme.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:flutter/material.dart';

/// A short first-run walkthrough featuring a live animated 2x2 sliding puzzle
/// demo echoing the sculpted walnut/ivory/amber app icon.
class TutorialDialog extends StatefulWidget {
  const TutorialDialog({super.key});

  @override
  State<TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<TutorialDialog> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next(int stepCount) {
    HapticsManager.selection(context);
    if (_page < stepCount - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final steps = [
      _TutorialStep(
        customGraphic: const _MiniSlideDemo(),
        title: l10n.tutorialStep1Title,
        description: l10n.tutorialStep1Description,
      ),
      _TutorialStep(
        icon: Icons.lightbulb_outline_rounded,
        title: l10n.tutorialStep2Title,
        description: l10n.tutorialStep2Description,
      ),
      _TutorialStep(
        icon: Icons.palette_rounded,
        title: l10n.tutorialStep3Title,
        description: l10n.tutorialStep3Description,
      ),
    ];
    final isLastPage = _page == steps.length - 1;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 245,
              child: PageView.builder(
                controller: _controller,
                itemCount: steps.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) =>
                    _TutorialPage(step: steps[index]),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < steps.length; i++)
                  _PageDot(isActive: i == _page),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                isLastPage
                    ? const SizedBox(width: 64)
                    : TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.skipButton),
                      ),
                FilledButton(
                  onPressed: () => _next(steps.length),
                  child: Text(
                    isLastPage ? l10n.getStartedButton : l10n.nextButton,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialStep {
  final IconData? icon;
  final Widget? customGraphic;
  final String title;
  final String description;

  const _TutorialStep({
    this.icon,
    this.customGraphic,
    required this.title,
    required this.description,
  });
}

class _TutorialPage extends StatelessWidget {
  final _TutorialStep step;

  const _TutorialPage({required this.step});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (step.customGraphic != null)
          step.customGraphic!
        else
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(step.icon, size: 38, color: colorScheme.primary),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          step.title,
          style: AppTypography.dialogTitle(context),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          step.description,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Live miniature 2x2 sliding puzzle preview showing tile "15" sliding into
/// its locked home position in a smooth loop, mirroring the app icon.
class _MiniSlideDemo extends StatefulWidget {
  const _MiniSlideDemo();

  @override
  State<_MiniSlideDemo> createState() => _MiniSlideDemoState();
}

class _MiniSlideDemoState extends State<_MiniSlideDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.disableAnimations(context)) {
      _loop.stop();
      _loop.value = 0.0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const theme = TileTheme.classic;
    const cell = 44.0;
    const gap = 5.0;
    const inner = cell * 2 + gap;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.trayColor(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.trayRimColor(isDark), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        width: inner,
        height: inner,
        child: AnimatedBuilder(
          animation: _loop,
          builder: (context, _) {
            // Smooth cycle: 0..0.28 slide right -> 0.28..0.55 hold locked ->
            // 0.55..0.82 slide back left -> 0.82..1.0 pause.
            final t = _loop.value;
            final double slide;
            if (t < 0.26) {
              slide = Curves.easeOutCubic.transform(t / 0.26);
            } else if (t < 0.56) {
              slide = 1.0;
            } else if (t < 0.82) {
              slide = 1.0 - Curves.easeInOutCubic.transform((t - 0.56) / 0.26);
            } else {
              slide = 0.0;
            }
            final isLocked = slide > 0.85;

            return Stack(
              children: [
                // 4 carved recessed pockets
                for (var r = 0; r < 2; r++)
                  for (var c = 0; c < 2; c++)
                    Positioned(
                      left: c * (cell + gap),
                      top: r * (cell + gap),
                      width: cell,
                      height: cell,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.traySlotColor(isDark),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                // Tile 11
                Positioned(
                  left: 0,
                  top: 0,
                  width: cell,
                  height: cell,
                  child: _miniTile(
                    label: '11',
                    top: theme.unmatchedTop(isDark),
                    bottom: theme.unmatchedBottom(isDark),
                    lip: theme.unmatchedLip(isDark),
                    text: theme.unmatchedText(isDark),
                  ),
                ),
                // Tile 12
                Positioned(
                  left: cell + gap,
                  top: 0,
                  width: cell,
                  height: cell,
                  child: _miniTile(
                    label: '12',
                    top: theme.unmatchedTop(isDark),
                    bottom: theme.unmatchedBottom(isDark),
                    lip: theme.unmatchedLip(isDark),
                    text: theme.unmatchedText(isDark),
                  ),
                ),
                // Sliding Hero Tile 15
                Positioned(
                  left: slide * (cell + gap),
                  top: cell + gap,
                  width: cell,
                  height: cell,
                  child: _miniTile(
                    label: '15',
                    top: theme.matchedTop,
                    bottom: theme.matchedBottom,
                    lip: theme.matchedLip,
                    text: Colors.white,
                    showLockDot: isLocked,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _miniTile({
    required String label,
    required Color top,
    required Color bottom,
    required Color lip,
    required Color text,
    bool showLockDot = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: lip,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 3,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2.5),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
            borderRadius: BorderRadius.circular(9.5),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 0.8,
            ),
          ),
          child: Stack(
            children: [
              if (showLockDot)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: text,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  final bool isActive;

  const _PageDot({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 22 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
