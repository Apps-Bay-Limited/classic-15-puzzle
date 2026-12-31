import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/theme/tile_theme.dart';
import 'package:classic_15_puzzle/widgets/game/board.dart';
import 'package:classic_15_puzzle/widgets/game/game_feel.dart';
import 'package:classic_15_puzzle/widgets/game/hall_of_fame.dart';
import 'package:classic_15_puzzle/widgets/game/material/sheets.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/onboarding/tutorial_dialog.dart';
import 'package:classic_15_puzzle/widgets/shared/action_button.dart';
import 'package:classic_15_puzzle/widgets/shared/ad_banner_slot.dart';
import 'package:classic_15_puzzle/widgets/shared/live_timer_text.dart';
import 'package:classic_15_puzzle/widgets/shared/pb_pace_text.dart';
import 'package:classic_15_puzzle/widgets/shared/stat_card.dart';
import 'package:classic_15_puzzle/widgets/util/ads_manager.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:classic_15_puzzle/widgets/util/photo_theme_manager.dart';
import 'package:classic_15_puzzle/widgets/util/purchase_container.dart';
import 'package:classic_15_puzzle/widgets/util/purchase_service.dart';
import 'package:classic_15_puzzle/widgets/util/theme_unlock_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class GameMaterialPage extends StatefulWidget {
  const GameMaterialPage({super.key});

  @override
  GameMaterialPageState createState() => GameMaterialPageState();
}

class GameMaterialPageState extends State<GameMaterialPage> {
  final FocusNode _boardFocus = FocusNode();
  final TraumaShakeController _shakeController = TraumaShakeController();

  BannerAd? _ad;
  bool _isAdLoaded = false;
  bool _adLoadFailed = false;
  bool _firstTime = true;

  bool? _lastKnownAdsRemoved;
  bool _isAdsRemoved = false;
  AppLifecycleReactor? _appLifecycleReactor;
  AppOpenAdManager? _appOpenAdManager;
  StreamSubscription<PurchaseFeedback>? _purchaseFeedbackSubscription;
  StreamSubscription<ThemeUnlockFeedback>? _themeUnlockFeedbackSubscription;

  ui.Image? _photoImage;
  String? _decodedPhotoFilename;
  bool _isPeekingPhoto = false;
  bool _showPhotoNumbers = true;

  /// Rewarded ad backing the "out of hints" refill. Separate from the one
  /// [ThemeUnlockContainer] owns — both are opt-in, so both are offered
  /// regardless of the Remove Ads entitlement.
  final RewardedAdSource _hintAdSource = RewardedAdManager();
  bool _isShowingHintAd = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final purchase = PurchaseContainer.of(context);
    final isAdsRemoved = purchase?.isAdsRemoved ?? false;

    _purchaseFeedbackSubscription ??=
        purchase?.feedback.listen(_showPurchaseFeedback);

    final themeUnlock = ThemeUnlockContainer.of(context);
    _themeUnlockFeedbackSubscription ??=
        themeUnlock?.feedback.listen(_showThemeUnlockFeedback);

    if (_lastKnownAdsRemoved != isAdsRemoved) {
      _lastKnownAdsRemoved = isAdsRemoved;
      _isAdsRemoved = isAdsRemoved;

      if (isAdsRemoved) {
        _disposeAds();
      } else {
        _initAds();
      }
    }

    final config = ConfigUiContainer.of(context);
    final isThemeUnlocked = themeUnlock?.isUnlocked ?? false;
    final wantsPhoto = isThemeUnlocked && (config?.isPhotoModeEnabled ?? false);
    _ensurePhotoDecoded(wantsPhoto ? config?.photoFilename : null);

    final allowEffects = (config?.isVisualEffectsEnabled ?? true) &&
        !AppMotion.disableAnimations(context);
    _shakeController.strength = allowEffects ? 1.0 : 0.0;
  }

  /// Decodes the saved photo-mode image once per distinct filename, so it
  /// isn't re-decoded on every rebuild. Falls back to Classic (with a
  /// one-shot message) if the saved file is missing or corrupt.
  void _ensurePhotoDecoded(String? filename) {
    if (filename == null) {
      if (_photoImage != null || _decodedPhotoFilename != null) {
        setState(() {
          _photoImage = null;
          _decodedPhotoFilename = null;
          _isPeekingPhoto = false;
        });
      }
      return;
    }
    if (_decodedPhotoFilename == filename) return;
    _decodedPhotoFilename = filename;

    PhotoThemeManager.decodeSavedPhoto(filename).then((image) {
      if (!mounted || _decodedPhotoFilename != filename) return;
      if (image == null) {
        _decodedPhotoFilename = null;
        ConfigUiContainer.of(context)?.setPhotoMode(false, save: true);
        _showSnackBarMessage(
          AppLocalizations.of(context)!.photoLoadFailedMessage,
        );
        return;
      }
      setState(() {
        _photoImage = image;
      });
    });
  }

  void _showSnackBarMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showPurchaseFeedback(PurchaseFeedback feedback) {
    if (!mounted) return;
    _showSnackBarMessage(_purchaseFeedbackMessage(feedback));
  }

  String _purchaseFeedbackMessage(PurchaseFeedback feedback) {
    final l10n = AppLocalizations.of(context)!;
    final productName = l10n.productNameRemoveAds;

    switch (feedback) {
      case PurchaseFeedback.storeUnavailable:
        return l10n.storeUnavailableMessage;
      case PurchaseFeedback.productUnavailable:
        return l10n.productUnavailableMessage(productName);
      case PurchaseFeedback.purchasePending:
        return l10n.purchasePendingMessage;
      case PurchaseFeedback.purchaseCancelled:
        // Kept for compatibility; buy cancels are intentionally quiet so
        // App Review does not see a failure-style snackbar on sheet dismiss.
        return l10n.purchaseCancelledMessage;
      case PurchaseFeedback.purchaseFailed:
        return l10n.purchaseFailedMessage;
      case PurchaseFeedback.purchaseSuccess:
        return l10n.removeAdsPurchaseSuccessMessage;
      case PurchaseFeedback.alreadyOwned:
        return l10n.alreadyOwnedMessage(productName);
      case PurchaseFeedback.restoreSuccess:
        return l10n.restoreSuccessMessage(productName);
      case PurchaseFeedback.restoreEmpty:
        return l10n.restoreEmptyMessage;
      case PurchaseFeedback.restoreFailed:
        return l10n.restoreFailedMessage;
    }
  }

  void _showThemeUnlockFeedback(ThemeUnlockFeedback feedback) {
    if (!mounted) return;
    _showSnackBarMessage(_themeUnlockFeedbackMessage(feedback));
  }

  String _themeUnlockFeedbackMessage(ThemeUnlockFeedback feedback) {
    final l10n = AppLocalizations.of(context)!;
    switch (feedback) {
      case ThemeUnlockFeedback.adUnavailable:
        return l10n.rewardedAdUnavailableMessage;
      case ThemeUnlockFeedback.adDismissedWithoutReward:
        return l10n.rewardedAdDismissedMessage;
      case ThemeUnlockFeedback.unlocked:
        return l10n.themesUnlockedMessage;
    }
  }

  Future<void> _showQuickGridSizePicker(
      GamePresenterWidgetState presenter) async {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final currentSize = presenter.board.size;

    HapticsManager.selection(context);
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (sheetContext) {
        final items = [
          (3, l10n.gridSizeLabel('3'), l10n.gridDifficulty3),
          (4, l10n.gridSizeLabel('4'), l10n.gridDifficulty4),
          (5, l10n.gridSizeLabel('5'), l10n.gridDifficulty5),
        ];

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.switchGridSizeTitle,
                  style: AppTypography.dialogTitle(sheetContext),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (size, title, subtitle) in items) ...[
                  _GridOptionTile(
                    size: size,
                    title: title,
                    subtitle: subtitle,
                    isSelected: !presenter.isDailyChallenge && size == currentSize,
                    onTap: () => Navigator.of(sheetContext).pop(size),
                  ),
                  if (size != 5) const SizedBox(height: AppSpacing.xs),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;
    if (selected == presenter.board.size && !presenter.isDailyChallenge) return;
    HapticsManager.medium(context);
    presenter.resize(selected);
    presenter.play();
  }

  /// Confirms before starting today's challenge, since doing so replaces any
  /// game currently in progress.
  Future<void> _startDailyChallenge(
      GamePresenterWidgetState presenter) async {
    final l10n = AppLocalizations.of(context)!;
    final daily = DailyChallengeContainer.of(context);
    if (daily == null) return;

    final nowUtc = DateTime.now().toUtc();
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    final dateLabel = '${months[nowUtc.month - 1]} ${nowUtc.day}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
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
                // Date + Grid badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold
                        .withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.accentGold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        size: 14,
                        color: AppColors.accentGold,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$dateLabel · ${l10n.gridSizeLabel('$dailyChallengeBoardSize')}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: AppColors.accentGold,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.dailyChallengeTitle,
                  style: AppTypography.dialogTitle(dialogContext)
                      .copyWith(fontSize: 22),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.dailyChallengeDescription(dailyChallengeBoardSize),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (daily.isCompletedToday) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSuccess.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accentSuccess.withValues(alpha: 0.32),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.accentSuccess,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.dailyChallengeDoneToday
                              .replaceAll('✓', '')
                              .trim(),
                          style: const TextStyle(
                            color: AppColors.accentSuccess,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                // Twin streak metric cards
                Row(
                  children: [
                    Expanded(
                      child: _DailyStreakCard(
                        label: l10n.streakCurrentLabel,
                        value: l10n.streakDaysValue(daily.streak),
                        icon: Icons.local_fire_department_rounded,
                        accent: AppColors.accentGold,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _DailyStreakCard(
                        label: l10n.streakBestLabel,
                        value: l10n.streakDaysValue(daily.bestStreak),
                        icon: Icons.emoji_events_rounded,
                        accent: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: Icon(
                      daily.isCompletedToday
                          ? Icons.replay_rounded
                          : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: Text(
                      daily.isCompletedToday
                          ? l10n.dailyChallengeReplayButton
                          : l10n.dailyChallengeStartButton,
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
                const SizedBox(height: 2),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.close),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    HapticsManager.medium(context);
    presenter.playDaily(
      seed: daily.todaySeed,
      size: dailyChallengeBoardSize,
    );
  }

  /// Offers a rewarded ad when the hint budget runs out. Declining just
  /// closes the dialog — the player can keep solving unaided.
  Future<void> _promptHintRefill(GamePresenterWidgetState presenter) async {
    final l10n = AppLocalizations.of(context)!;
    if (_isShowingHintAd) return;

    if (!_hintAdSource.isAdAvailable) {
      _hintAdSource.loadAd();
      _showSnackBarMessage(l10n.rewardedAdUnavailableMessage);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.outOfHintsTitle),
        content:
            Text(l10n.outOfHintsMessage(GamePresenterWidgetState.hintsPerGame)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.watchAdButton),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isShowingHintAd = true);
    var earnedReward = false;

    _hintAdSource.showAdIfAvailable(
      onUserEarnedReward: () {
        earnedReward = true;
      },
      onAdClosed: () {
        if (!mounted) return;
        setState(() => _isShowingHintAd = false);
        if (earnedReward) {
          presenter.grantHints(GamePresenterWidgetState.hintsPerGame);
          _showSnackBarMessage(
            l10n.hintsRefilledMessage(GamePresenterWidgetState.hintsPerGame),
          );
        } else {
          _showSnackBarMessage(l10n.rewardedAdDismissedMessage);
        }
      },
    );
  }

  void _initAds() {
    _ad = BannerAd(
      adUnitId: AdsManager.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() {
              _isAdLoaded = true;
              _adLoadFailed = false;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint(
              'Ad load failed (code=${error.code} message=${error.message})');
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
              _adLoadFailed = true;
            });
          }
        },
      ),
    );

    _ad?.load();

    final appOpenAdManager = AppOpenAdManager()..loadAd();
    _appOpenAdManager = appOpenAdManager;
    final reactor = AppLifecycleReactor(
      appOpenAdManager: appOpenAdManager,
      isPurchaseInProgress: () =>
          PurchaseContainer.of(context)?.isPurchasePending ?? false,
    );
    _appLifecycleReactor = reactor;
    WidgetsBinding.instance.addObserver(reactor);
  }

  void _disposeAds() {
    if (_appLifecycleReactor != null) {
      WidgetsBinding.instance.removeObserver(_appLifecycleReactor!);
      _appLifecycleReactor = null;
    }
    _appOpenAdManager?.dispose();
    _appOpenAdManager = null;
    _ad?.dispose();
    _ad = null;
    _isAdLoaded = false;
    _adLoadFailed = false;
  }

  @override
  void initState() {
    super.initState();
    _hintAdSource.loadAd();
  }

  @override
  void dispose() {
    _hintAdSource.dispose();
    _themeUnlockFeedbackSubscription?.cancel();
    _purchaseFeedbackSubscription?.cancel();
    if (_appLifecycleReactor != null) {
      WidgetsBinding.instance.removeObserver(_appLifecycleReactor!);
    }
    _appOpenAdManager?.dispose();
    _ad?.dispose();
    _photoImage?.dispose();
    _boardFocus.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  TileTheme _effectiveTileTheme(BuildContext context) {
    final config = ConfigUiContainer.of(context);
    final isThemeUnlocked =
        ThemeUnlockContainer.of(context)?.isUnlocked ?? false;
    return isThemeUnlocked
        ? TileTheme.byId(config?.selectedTileThemeId ?? TileThemeId.classic)
        : TileTheme.classic;
  }

  bool _isPhotoActive(BuildContext context) {
    final config = ConfigUiContainer.of(context);
    final isThemeUnlocked =
        ThemeUnlockContainer.of(context)?.isUnlocked ?? false;
    return isThemeUnlocked &&
        (config?.isPhotoModeEnabled ?? false) &&
        _photoImage != null;
  }

  @override
  Widget build(BuildContext context) {
    final presenter = GamePresenterWidget.of(context);
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    if (_firstTime) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleFirstFrame(presenter);
      });
      _firstTime = false;
    }

    return _buildScaffold(context, presenter, isIOS);
  }

  /// Shows the first-run tutorial once (persisted, not per-instance), then
  /// falls into the existing delayed auto-play behavior either way.
  Future<void> _handleFirstFrame(GamePresenterWidgetState presenter) async {
    final config = ConfigUiContainer.of(context);
    if (config != null) {
      await config.loaded;
    }
    if (!mounted) return;
    if (config != null && !config.hasSeenTutorial) {
      await showDialog<void>(
        context: context,
        builder: (context) => const TutorialDialog(),
      );
      if (mounted) {
        ConfigUiContainer.of(context)?.setHasSeenTutorial(true, save: true);
      }
    }

    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) {
      presenter.play(playSound: false);
    }
  }

  Widget _buildScaffold(
    BuildContext context,
    GamePresenterWidgetState presenter,
    bool isIOS,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveTheme = _effectiveTileTheme(context);
    final uiAccent = isDark ? effectiveTheme.sparkColor : effectiveTheme.color;
    final isPhotoActive = _isPhotoActive(context);

    final appBar = AppBar(
      titleSpacing: AppSpacing.lg,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              l10n.gameAppBarTitle,
              style: AppTypography.appBarTitle(context),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          _BoardModePill(
            gridSize: presenter.board.size,
            isDaily: presenter.isDailyChallenge,
            accentColor: uiAccent,
            onTap: () => _showQuickGridSizePicker(presenter),
          ),
        ],
      ),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      systemOverlayStyle:
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      actions: [
        _DailyChallengeAction(
          onStart: () => _startDailyChallenge(presenter),
        ),
        _HeaderIconButton(
          tooltip: l10n.hallOfFameTitle,
          icon: Icons.emoji_events_rounded,
          iconColor: AppColors.accentGold,
          onPressed: () {
            HapticsManager.selection(context);
            showDialog<void>(
              context: context,
              builder: (context) => HallOfFameDialog(
                history: presenter.history,
                initialSize: presenter.board.size,
              ),
            );
          },
        ),
        _HeaderIconButton(
          tooltip: l10n.settingsTitle,
          icon: Icons.tune_rounded,
          onPressed: () {
            HapticsManager.selection(context);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => SettingsPage(
                  currentGridSize: presenter.board.size,
                  onGridSizeSelected: (size) {
                    presenter.resize(size);
                    presenter.play();
                  },
                ),
              ),
            );
          },
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );

    final matched = presenter.matchedCount;
    final total = presenter.totalChips;
    final progress = presenter.solveProgress;
    final enableVisualEffects =
        (ConfigUiContainer.of(context)?.isVisualEffectsEnabled ?? true) &&
            !AppMotion.disableAnimations(context);

    final callout = presenter.lastCallout;
    final ({String text, IconData icon, Color color})? calloutPresentation;
    if (callout != null) {
      calloutPresentation = switch (callout.type) {
        BoardCalloutType.rowLocked => (
            text: l10n.calloutRowLocked(callout.value),
            icon: Icons.view_stream_rounded,
            color: uiAccent,
          ),
        BoardCalloutType.colLocked => (
            text: l10n.calloutColLocked(callout.value),
            icon: Icons.view_column_rounded,
            color: uiAccent,
          ),
        BoardCalloutType.chain => (
            text: l10n.calloutChain(callout.value),
            icon: Icons.bolt_rounded,
            color: AppColors.accentGold,
          ),
        BoardCalloutType.finalStretch => (
            text: l10n.calloutFinalStretch,
            icon: Icons.local_fire_department_rounded,
            color: AppColors.accentGold,
          ),
      };
    } else {
      calloutPresentation = null;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.15),
          radius: 1.15,
          colors: isDark
              ? const [Color(0xFF1C1714), Color(0xFF13100E)]
              : const [Color(0xFFFDFBF7), Color(0xFFF4EDE4)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xs),
              // --- Precision Telemetry Header ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: l10n.timeLabel,
                            icon: Icons.timer_rounded,
                            accentColor: uiAccent,
                            valueChild: LiveTimerText(
                              getElapsedMs: () => presenter.elapsedMs,
                              isRunning: presenter.isTimerTicking,
                              style: AppTypography.statValue(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: StatCard(
                            label: l10n.movesLabel,
                            icon: Icons.swipe_rounded,
                            accentColor: uiAccent,
                            valueChild: RollingCounterText(
                              value: presenter.steps,
                              style: AppTypography.statValue(context),
                              animate: !AppMotion.disableAnimations(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // --- Live Progress & PB Pace Strip ---
                    Row(
                      children: [
                        Text(
                          l10n.progressLockedLabel(matched, total),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTypography.tabular,
                                    color: progress >= 0.75
                                        ? uiAccent
                                        : colorScheme.onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: PbPaceText(
                              personalBestMs: presenter
                                  .history.bestTime[presenter.board.size]?.time,
                              getElapsedMs: () => presenter.elapsedMs,
                              isRunning: presenter.isTimerTicking,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 4.5,
                        width: double.infinity,
                        child: Stack(
                          children: [
                            Container(
                                color: colorScheme.surfaceContainerHighest),
                            AnimatedFractionallySizedBox(
                              duration: AppMotion.duration(context, 220),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.centerLeft,
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      effectiveTheme.matchedBottom,
                                      effectiveTheme.matchedTop,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // --- Hero Recessed Puzzle Board + Floating Micro-Callout ---
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _buildBoardArea(context, presenter, effectiveTheme, l10n),
                    Positioned(
                      top: 6,
                      child: BoardCalloutBanner(
                        calloutId: callout?.id,
                        text: calloutPresentation?.text,
                        icon: calloutPresentation?.icon ??
                            Icons.auto_awesome_rounded,
                        accentColor: calloutPresentation?.color ?? uiAccent,
                        enabled: enableVisualEffects,
                      ),
                    ),
                  ],
                ),
              ),

            // --- Photo Mode Quick Tools (Peek & Corner Numbers) ---
            if (isPhotoActive)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _PhotoToolChip(
                      icon: Icons.visibility_rounded,
                      label: l10n.peekPhotoTooltip,
                      isActive: _isPeekingPhoto,
                      accentColor: effectiveTheme.color,
                      onHoldStart: () {
                        HapticsManager.selection(context);
                        setState(() => _isPeekingPhoto = true);
                      },
                      onHoldEnd: () {
                        setState(() => _isPeekingPhoto = false);
                      },
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _PhotoToolChip(
                      icon: Icons.pin_rounded,
                      label: l10n.showNumbersTooltip,
                      isActive: _showPhotoNumbers,
                      accentColor: effectiveTheme.color,
                      onTap: () {
                        HapticsManager.selection(context);
                        setState(() => _showPhotoNumbers = !_showPhotoNumbers);
                      },
                    ),
                  ],
                ),
              ),

            // --- Ergonomic Bottom Action Dock ---
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  GameActionButton(
                    icon: Icons.lightbulb_outline_rounded,
                    label: l10n.hintTooltip,
                    tooltip: presenter.hintsRemaining > 0
                        ? l10n.hintTooltip
                        : l10n.outOfHintsTitle,
                    isLoading: presenter.isSolving,
                    activeColor: uiAccent,
                    badge: '${presenter.hintsRemaining}',
                    isBadgeDepleted: presenter.hintsRemaining == 0,
                    onPressed:
                        !presenter.isGameActive || presenter.isManuallyPaused
                            ? null
                            : () {
                                HapticsManager.light(context);
                                if (presenter.canUseHint) {
                                  presenter.hint();
                                } else if (presenter.hintsRemaining == 0) {
                                  _promptHintRefill(presenter);
                                }
                              },
                  ),
                  GameActionButton(
                    icon: Icons.undo_rounded,
                    label: l10n.undoTooltip,
                    tooltip: l10n.undoTooltip,
                    activeColor: uiAccent,
                    onPressed: presenter.canUndo
                        ? () {
                            HapticsManager.light(context);
                            presenter.undo();
                          }
                        : null,
                  ),
                  GameActionButton(
                    icon: presenter.isManuallyPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    label: presenter.isManuallyPaused
                        ? l10n.resumeTooltip
                        : l10n.pauseTooltip,
                    tooltip: presenter.isManuallyPaused
                        ? l10n.resumeTooltip
                        : l10n.pauseTooltip,
                    isActive: presenter.isManuallyPaused,
                    activeColor: uiAccent,
                    onPressed: presenter.isGameActive
                        ? () {
                            HapticsManager.selection(context);
                            presenter.togglePause();
                          }
                        : null,
                  ),
                  GameActionButton(
                    icon: Icons.refresh_rounded,
                    label: l10n.newGameTooltip,
                    tooltip: l10n.newGameTooltip,
                    activeColor: uiAccent,
                    onPressed: presenter.isManuallyPaused
                        ? null
                        : () {
                            HapticsManager.medium(context);
                            presenter.play();
                          },
                  ),
                ],
              ),
            ),

            if (!_isAdsRemoved)
              AdBannerSlot(
                isLoaded: _isAdLoaded,
                hasFailed: _adLoadFailed,
                adWidget: _ad != null ? AdWidget(ad: _ad!) : null,
              ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildBoardArea(
    BuildContext context,
    GamePresenterWidgetState presenter,
    TileTheme effectiveTheme,
    AppLocalizations l10n,
  ) {
    final config = ConfigUiContainer.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPhotoActive = _isPhotoActive(context);
    final enableVisualEffects = config?.isVisualEffectsEnabled ?? true;

    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const outerMargin = 18.0;
          const trayPadding = 12.0;
          final available = min(
            constraints.maxWidth - outerMargin * 2,
            constraints.maxHeight - outerMargin * 2,
          );
          final boardInnerSize = max(
            180.0,
            min(
              available - trayPadding * 2,
              AppSpacing.maxBoardSize - (outerMargin + trayPadding) * 2,
            ),
          );
          final trayOuterSize = boardInnerSize + trayPadding * 2;

          return TraumaShakeHost(
            controller: _shakeController,
            child: EndgameRimGlow(
              active: presenter.isFinalStretch &&
                  enableVisualEffects &&
                  !AppMotion.disableAnimations(context),
              color: effectiveTheme.sparkColor,
              borderRadius: AppRadii.lg,
              child: SizedBox(
                width: trayOuterSize,
                height: trayOuterSize,
                child: Stack(
                alignment: Alignment.center,
                children: [
                  // Crafted physical recessed board tray matching the app icon.
                  AnimatedContainer(
                    duration: AppMotion.duration(context, 280),
                    curve: Curves.easeInOut,
                    width: trayOuterSize,
                    height: trayOuterSize,
                    padding: const EdgeInsets.all(trayPadding),
                    decoration: BoxDecoration(
                      color: effectiveTheme.trayColor(isDark),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(
                        color: effectiveTheme.trayRimColor(isDark),
                        width: 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.55 : 0.20),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.35 : 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: KeyboardListener(
                      autofocus: true,
                      focusNode: _boardFocus,
                      onKeyEvent: (event) {
                        if (event is! KeyDownEvent) return;
                        int dy = 0, dx = 0;
                        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                          dy = 1;
                        } else if (event.logicalKey ==
                            LogicalKeyboardKey.arrowDown) {
                          dy = -1;
                        } else if (event.logicalKey ==
                            LogicalKeyboardKey.arrowLeft) {
                          dx = 1;
                        } else if (event.logicalKey ==
                            LogicalKeyboardKey.arrowRight) {
                          dx = -1;
                        } else {
                          return;
                        }

                        final tapPoint = presenter.board.blank + Point(dx, dy);
                        if (tapPoint.x >= 0 &&
                            tapPoint.x < presenter.board.size &&
                            tapPoint.y >= 0 &&
                            tapPoint.y < presenter.board.size) {
                          presenter.tap(point: tapPoint);
                        }
                      },
                      child: BoardWidget(
                        isSpeedRunModeEnabled:
                            config?.isSpeedRunModeEnabled ?? false,
                        board: presenter.board,
                        size: boardInnerSize,
                        theme: effectiveTheme,
                        photoImage: isPhotoActive ? _photoImage : null,
                        highlightedHintPoint: presenter.highlightedHintPoint,
                        shuffleGeneration: presenter.shuffleGeneration,
                        victoryGeneration: presenter.victoryGeneration,
                        enableVisualEffects: enableVisualEffects,
                        isPeekingPhoto: _isPeekingPhoto,
                        showPhotoNumbers: _showPhotoNumbers,
                        onTrauma: (amount) =>
                            _shakeController.addTrauma(amount),
                        onTap: (point) => presenter.tap(point: point),
                      ),
                    ),
                  ),

                  // Frosted Pause veil cleanly fitted to the board tray
                  if (presenter.isManuallyPaused)
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () {
                          HapticsManager.selection(context);
                          presenter.togglePause();
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          child: BackdropFilter(
                            filter:
                                ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              color: effectiveTheme
                                  .trayColor(isDark)
                                  .withValues(alpha: 0.72),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: effectiveTheme.color,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.3),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 40,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    l10n.pausedTapToResumeLabel,
                                    style: AppTypography.dialogTitle(context)
                                        .copyWith(
                                      color: Colors.white,
                                      fontSize: 17,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ),
          );
        },
      ),
    );
  }
}

class _BoardModePill extends StatelessWidget {
  final int gridSize;
  final bool isDaily;
  final Color accentColor;
  final VoidCallback onTap;

  const _BoardModePill({
    required this.gridSize,
    required this.isDaily,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final pillAccent = isDaily ? AppColors.accentGold : accentColor;

    return Material(
      color: pillAccent.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: pillAccent.withValues(alpha: 0.32),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDaily) ...[
                Icon(Icons.local_fire_department_rounded,
                    size: 13, color: pillAccent),
                const SizedBox(width: 3),
                Text(
                  '${l10n.dailyBadgeLabel} · ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pillAccent,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
              Text(
                l10n.gridSizeLabel('$gridSize'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabular,
                  color: isDaily ? pillAccent : colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: isDaily ? pillAccent : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: colorScheme.surfaceContainer,
          shape: CircleBorder(
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                icon,
                size: 20,
                color: iconColor ?? colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calendar action opening the daily challenge. Shows a subtle dot until
/// today's board has been solved, or a warm flame streak badge once the player
/// has an active multi-day streak.
class _DailyChallengeAction extends StatelessWidget {
  final VoidCallback onStart;

  const _DailyChallengeAction({required this.onStart});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final daily = DailyChallengeContainer.of(context);
    if (daily == null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final needsAttention = daily.isLoaded && !daily.isCompletedToday;
    final showStreakChip = daily.isLoaded && daily.streak > 0;

    if (showStreakChip) {
      return Tooltip(
        message: l10n.dailyChallengeTitle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: colorScheme.surfaceContainer,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: daily.isCompletedToday
                        ? AppColors.accentSuccess.withValues(alpha: 0.45)
                        : AppColors.accentGold.withValues(alpha: 0.45),
                  ),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () {
                    HapticsManager.selection(context);
                    onStart();
                  },
                  child: SizedBox(
                    height: 38,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            daily.isCompletedToday
                                ? Icons.event_available_rounded
                                : Icons.local_fire_department_rounded,
                            size: 17,
                            color: daily.isCompletedToday
                                ? AppColors.accentSuccess
                                : AppColors.accentGold,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${daily.streak}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTypography.tabular,
                              color: daily.isCompletedToday
                                  ? AppColors.accentSuccess
                                  : AppColors.accentGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (needsAttention)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: colorScheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colorScheme.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        _HeaderIconButton(
          tooltip: l10n.dailyChallengeTitle,
          icon: daily.isCompletedToday
              ? Icons.event_available_rounded
              : Icons.calendar_today_rounded,
          iconColor: daily.isCompletedToday
              ? AppColors.accentSuccess
              : colorScheme.primary,
          onPressed: () {
            HapticsManager.selection(context);
            onStart();
          },
        ),
        if (needsAttention)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: colorScheme.error,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.surface,
                  width: 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DailyStreakCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _DailyStreakCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.28 : 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 4),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: AppTypography.accentLabel(context, accent),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.statValue(context).copyWith(fontSize: 19),
          ),
        ],
      ),
    );
  }
}

class _PhotoToolChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color accentColor;
  final VoidCallback? onTap;
  final VoidCallback? onHoldStart;
  final VoidCallback? onHoldEnd;

  const _PhotoToolChip({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.accentColor,
    this.onTap,
    this.onHoldStart,
    this.onHoldEnd,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      onTapDown: onHoldStart != null ? (_) => onHoldStart!() : null,
      onTapUp: onHoldEnd != null ? (_) => onHoldEnd!() : null,
      onTapCancel: onHoldEnd,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? accentColor.withValues(alpha: 0.16)
              : colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? accentColor.withValues(alpha: 0.5)
                : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? accentColor : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isActive ? accentColor : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridOptionTile extends StatelessWidget {
  final int size;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _GridOptionTile({
    required this.size,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: isSelected
          ? colorScheme.primary.withValues(alpha: 0.12)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.7),
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    fontFeatures: AppTypography.tabular,
                    color: isSelected ? Colors.white : colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
