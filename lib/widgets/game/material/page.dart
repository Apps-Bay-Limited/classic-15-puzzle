import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/domain/game_mode.dart';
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
import 'package:classic_15_puzzle/widgets/game/mode_presentation.dart';
import 'package:classic_15_puzzle/widgets/game/presenter/main.dart';
import 'package:classic_15_puzzle/widgets/shared/ad_banner_slot.dart';
import 'package:classic_15_puzzle/widgets/shared/live_timer_text.dart';
import 'package:classic_15_puzzle/widgets/shared/pb_pace_text.dart';
import 'package:classic_15_puzzle/widgets/util/ads_manager.dart';
import 'package:classic_15_puzzle/widgets/util/daily_challenge_container.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:classic_15_puzzle/widgets/util/photo_theme_manager.dart';
import 'package:classic_15_puzzle/widgets/util/progression_container.dart';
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
  bool _syncedHistoricalSolves = false;
  bool _isFirstSessionWarmup = false;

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
    final progression = ProgressionContainer.of(context);
    final showModes = progression != null && progression.hasAnyExtraModeUnlocked;
    final currentSize = presenter.board.size;
    final currentMode = presenter.mode;

    HapticsManager.selection(context);
    final picked = await showModalBottomSheet<({GameMode mode, int size})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (sheetContext) {
        var selectedSize = currentSize;
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final items = [
              (3, l10n.gridSizeLabel('3'), l10n.gridDifficulty3),
              (4, l10n.gridSizeLabel('4'), l10n.gridDifficulty4),
              (5, l10n.gridSizeLabel('5'), l10n.gridDifficulty5),
            ];

            if (!showModes) {
              // Brand-new players (0 solves) see only the clean Board Size picker.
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
                          isSelected:
                              !presenter.isDailyChallenge && size == currentSize,
                          onTap: () => Navigator.of(sheetContext)
                              .pop((mode: GameMode.classic, size: size)),
                        ),
                        if (size != 5) const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  ),
                ),
              );
            }

            // Players who have unlocked 1+ modes see compact board size chips
            // plus all unlocked modes AND only the single next teaser mode.
            final visibleModes = progression.visibleModes;
            final totalSolves = progression.totalSolves;

            return SafeArea(
              top: false,
              child: SingleChildScrollView(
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
                      style: AppTypography.sectionHeader(sheetContext),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        for (final (size, title, _) in items) ...[
                          Expanded(
                            child: _CompactSizeChip(
                              label: title,
                              selected: selectedSize == size,
                              onTap: () {
                                HapticsManager.selection(sheetContext);
                                setSheetState(() => selectedSize = size);
                              },
                            ),
                          ),
                          if (size != 5) const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.playModesSectionHeader,
                      style: AppTypography.sectionHeader(sheetContext),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    for (final mode in visibleModes) ...[
                      _PlayModeTile(
                        mode: mode,
                        isUnlocked: progression.isModeUnlocked(mode),
                        isSelected: !presenter.isDailyChallenge &&
                            mode == currentMode &&
                            (mode == GameMode.marathon ||
                                selectedSize == currentSize),
                        totalSolves: totalSolves,
                        bestMarathonRound: progression.bestMarathonRound,
                        onTap: () => Navigator.of(sheetContext)
                            .pop((mode: mode, size: selectedSize)),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked == null || !mounted) return;
    HapticsManager.medium(context);
    presenter.playMode(picked.mode, boardSize: picked.size);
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

    // Credit returning players' existing Hall of Fame solves into Progression.
    final progression = ProgressionContainer.of(context);
    if (!_syncedHistoricalSolves &&
        progression != null &&
        progression.isLoaded &&
        presenter.history.log.isNotEmpty) {
      _syncedHistoricalSolves = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        progression.syncHistoricalSolves(
          presenter.history.log.length,
          dailyBestStreak: DailyChallengeContainer.of(context)?.bestStreak ?? 0,
        );
      });
    }

    return _buildScaffold(context, presenter, isIOS);
  }

  /// Prepares the initial board cleanly without interrupting newcomers with a
  /// blocking modal. Brand-new players (0 solves) start with a friendly
  /// warm-up board and gentle inline guidance; returning players resume any
  /// in-progress board or deal a fresh puzzle.
  Future<void> _handleFirstFrame(GamePresenterWidgetState presenter) async {
    final config = ConfigUiContainer.of(context);
    final progression = ProgressionContainer.of(context);
    await Future.wait([
      if (config != null) config.loaded,
      if (progression != null) progression.loaded,
      presenter.loaded,
    ]);
    if (!mounted) return;

    // Preserve an active game restored from persistence.
    if (presenter.isGameActive && !presenter.board.isSolved()) {
      return;
    }

    final isBrandNewPlayer = (progression?.totalSolves ?? 0) == 0 &&
        presenter.history.log.isEmpty;

    if (isBrandNewPlayer && !(config?.hasSeenTutorial ?? false)) {
      _isFirstSessionWarmup = true;
    }

    await Future<void>.delayed(const Duration(milliseconds: 340));
    if (!mounted) return;

    if (isBrandNewPlayer) {
      presenter.playWarmup();
    } else {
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
    final config = ConfigUiContainer.of(context);
    final progression = ProgressionContainer.of(context);
    final effectiveTheme = _effectiveTileTheme(context);
    final uiAccent = isDark ? effectiveTheme.sparkColor : effectiveTheme.color;
    final isPhotoActive = _isPhotoActive(context);

    final totalSolves = progression?.totalSolves ?? 0;
    final hasSeenTutorial = config?.hasSeenTutorial ?? false;
    final showModeSwitcher = (progression?.showModeSwitcher ?? false) ||
        presenter.mode != GameMode.classic ||
        presenter.isDailyChallenge;
    final showHallOfFame = (progression?.showHallOfFame ?? false) ||
        presenter.history.log.isNotEmpty;
    final showDailyChallenge = (progression?.showDailyChallenge ?? false) ||
        presenter.isDailyChallenge;

    final isBeginnerGuidanceActive =
        (_isFirstSessionWarmup || (!hasSeenTutorial && totalSolves == 0)) &&
            presenter.isGameActive &&
            !presenter.isManuallyPaused;
    final showInlineGuide = isBeginnerGuidanceActive && presenter.steps == 0;
    final highlightNeighbors = isBeginnerGuidanceActive && presenter.steps < 2;

    final appBar = AppBar(
      titleSpacing: AppSpacing.lg,
      title: (presenter.mode == GameMode.classic && !presenter.isDailyChallenge)
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    l10n.gameAppBarTitle,
                    style: AppTypography.appBarTitle(context),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (showModeSwitcher) ...[
                  const SizedBox(width: AppSpacing.xs),
                  _BoardModePill(
                    gridSize: presenter.board.size,
                    mode: presenter.mode,
                    marathonRound: presenter.marathonRound,
                    isDaily: presenter.isDailyChallenge,
                    accentColor: uiAccent,
                    onTap: () => _showQuickGridSizePicker(presenter),
                  ),
                ],
              ],
            )
          : _BoardModePill(
              gridSize: presenter.board.size,
              mode: presenter.mode,
              marathonRound: presenter.marathonRound,
              isDaily: presenter.isDailyChallenge,
              accentColor: uiAccent,
              prominent: true,
              onTap: () => _showQuickGridSizePicker(presenter),
            ),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      systemOverlayStyle:
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      actions: [
        if (showDailyChallenge)
          _DailyChallengeAction(
            onStart: () => _startDailyChallenge(presenter),
          ),
        if (showHallOfFame)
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
        (config?.isVisualEffectsEnabled ?? true) &&
            !AppMotion.disableAnimations(context);
    final personalBestMs = presenter.history.bestTime[presenter.board.size]?.time;
    final showProgressMeta = personalBestMs != null || presenter.steps > 0;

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
        BoardCalloutType.blitzBonus => (
            text: l10n.blitzBonusCallout(callout.value),
            icon: Icons.add_alarm_rounded,
            color: AppColors.accentSuccess,
          ),
        BoardCalloutType.marathonRound => (
            text: l10n.marathonRoundCallout(callout.value),
            icon: Icons.all_inclusive_rounded,
            color: AppColors.accentGold,
          ),
        BoardCalloutType.memorize => (
            text: l10n.memoryMemorizeCallout,
            icon: Icons.visibility_rounded,
            color: uiAccent,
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
              const SizedBox(height: 2),
              // --- Minimal Unified Telemetry Strip ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMinimalTelemetryBar(
                      context,
                      presenter: presenter,
                      l10n: l10n,
                      uiAccent: uiAccent,
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: SizedBox(
                        height: 3.5,
                        width: double.infinity,
                        child: Stack(
                          children: [
                            Container(
                              color: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: isDark ? 0.85 : 0.75),
                            ),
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
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: AppMotion.duration(context, 200),
                      curve: Curves.easeOutCubic,
                      child: showProgressMeta
                          ? Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Row(
                                children: [
                                  Text(
                                    l10n.progressLockedLabel(matched, total),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: AppTypography.tabular,
                                          color: progress >= 0.75
                                              ? uiAccent
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  if (personalBestMs != null)
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: PbPaceText(
                                          personalBestMs: personalBestMs,
                                          getElapsedMs: () =>
                                              presenter.elapsedMs,
                                          isRunning: presenter.isTimerTicking,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),

              // --- Hero Recessed Puzzle Board + Floating Micro-Callout ---
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _buildBoardArea(
                      context,
                      presenter,
                      effectiveTheme,
                      l10n,
                      highlightMovableNeighbors: highlightNeighbors,
                    ),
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

              // --- Gentle Beginner Inline Guide (fades out after move 1) ---
              AnimatedSize(
                duration: AppMotion.duration(context, 240),
                curve: Curves.easeOutCubic,
                child: showInlineGuide
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: _BeginnerGuidePill(
                          text: l10n.firstMoveGuide,
                          accentColor: uiAccent,
                        ),
                      )
                    : const SizedBox.shrink(),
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
                          setState(
                            () => _showPhotoNumbers = !_showPhotoNumbers,
                          );
                        },
                      ),
                    ],
                  ),
                ),

              // --- Streamlined Progressive Bottom Pill Dock ---
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: _buildUnifiedActionDock(
                  context,
                  presenter: presenter,
                  l10n: l10n,
                  uiAccent: uiAccent,
                  totalSolves: totalSolves,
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
    AppLocalizations l10n, {
    required bool highlightMovableNeighbors,
  }) {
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

                          final tapPoint =
                              presenter.board.blank + Point(dx, dy);
                          if (tapPoint.x >= 0 &&
                              tapPoint.x < presenter.board.size &&
                              tapPoint.y >= 0 &&
                              tapPoint.y < presenter.board.size) {
                            presenter.tap(point: tapPoint);
                            if (config != null && !config.hasSeenTutorial) {
                              config.setHasSeenTutorial(true, save: true);
                            }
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
                          hideUnmatchedNumbers: presenter.isMemoryConcealed,
                          highlightMovableNeighbors: highlightMovableNeighbors,
                          onTrauma: (amount) =>
                              _shakeController.addTrauma(amount),
                          onTap: (point) {
                            presenter.tap(point: point);
                            if (config != null && !config.hasSeenTutorial) {
                              config.setHasSeenTutorial(true, save: true);
                            }
                          },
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

  Widget _buildMinimalTelemetryBar(
    BuildContext context, {
    required GamePresenterWidgetState presenter,
    required AppLocalizations l10n,
    required Color uiAccent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animate = !AppMotion.disableAnimations(context);

    // Timer metric
    final isCountdown = presenter.hasCountdown;
    final rem = presenter.remainingTimeMs;
    final timerCritical = isCountdown && rem != null && rem <= 5000;
    final timerWarning = isCountdown && rem != null && rem <= 15000;
    final timerAccent = timerCritical
        ? colorScheme.error
        : (timerWarning ? AppColors.accentGold : uiAccent);

    // Secondary metric (Moves / Moves Left / Marathon Round)
    final String secondaryLabel;
    final IconData secondaryIcon;
    final int secondaryValue;
    final Color secondaryAccent;
    var secondaryCritical = false;

    if (presenter.mode == GameMode.moveLimit &&
        presenter.movesRemaining != null) {
      final left = presenter.movesRemaining!;
      secondaryCritical = left <= 3;
      final warning = left <= 10;
      secondaryLabel = l10n.movesLeftLabel;
      secondaryIcon = Icons.track_changes_rounded;
      secondaryValue = left;
      secondaryAccent = secondaryCritical
          ? colorScheme.error
          : (warning ? AppColors.accentGold : uiAccent);
    } else if (presenter.mode == GameMode.marathon) {
      secondaryLabel = l10n.marathonRoundsClearedLabel;
      secondaryIcon = Icons.all_inclusive_rounded;
      secondaryValue = presenter.marathonRound;
      secondaryAccent = AppColors.accentGold;
    } else {
      secondaryLabel = l10n.movesLabel;
      secondaryIcon = Icons.swipe_rounded;
      secondaryValue = presenter.steps;
      secondaryAccent = uiAccent;
    }

    final anyCritical = timerCritical || secondaryCritical;
    final anyWarning = timerWarning || secondaryAccent == AppColors.accentGold;
    final borderColor = anyCritical
        ? colorScheme.error.withValues(alpha: 0.55)
        : (anyWarning && (isCountdown || presenter.mode == GameMode.moveLimit)
            ? AppColors.accentGold.withValues(alpha: 0.45)
            : colorScheme.outlineVariant.withValues(alpha: isDark ? 0.58 : 0.72));

    final valueStyle = AppTypography.statValue(context).copyWith(fontSize: 19);

    return AnimatedContainer(
      duration: AppMotion.duration(context, 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer.withValues(alpha: isDark ? 0.85 : 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _TelemetryCell(
              icon: isCountdown
                  ? Icons.hourglass_bottom_rounded
                  : Icons.timer_rounded,
              iconColor: timerAccent,
              label: isCountdown ? l10n.timeLeftLabel : l10n.timeLabel,
              valueChild: LiveTimerText(
                getElapsedMs: () => presenter.displayTimeMs,
                isRunning: presenter.isTimerTicking,
                style: valueStyle.copyWith(
                  color: timerCritical ? colorScheme.error : null,
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: 26,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
          Expanded(
            child: _TelemetryCell(
              icon: secondaryIcon,
              iconColor: secondaryAccent,
              label: secondaryLabel,
              valueChild: RollingCounterText(
                value: secondaryValue,
                style: valueStyle.copyWith(
                  color: secondaryCritical ? colorScheme.error : null,
                ),
                animate: animate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedActionDock(
    BuildContext context, {
    required GamePresenterWidgetState presenter,
    required AppLocalizations l10n,
    required Color uiAccent,
    required int totalSolves,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Progressive dock controls: newcomers begin with just Hint + New game;
    // Undo glides in once a move is made, and Pause joins after the first win
    // (or immediately in timed challenge modes).
    final showUndo = presenter.canUndo || totalSolves >= 1 || presenter.steps > 0;
    final showPause = totalSolves >= 1 ||
        presenter.hasCountdown ||
        presenter.isManuallyPaused;

    return Center(
      child: AnimatedSize(
        duration: AppMotion.duration(context, 240),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(
                alpha: isDark ? 0.65 : 0.85,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (presenter.mode == GameMode.memory)
                _DockActionItem(
                  icon: Icons.visibility_rounded,
                  label: l10n.memoryPeekButton,
                  tooltip: l10n.memoryPeekButton,
                  activeColor: uiAccent,
                  isActive:
                      presenter.isGameActive && !presenter.isMemoryConcealed,
                  badge: '${presenter.memoryPeeksRemaining}',
                  isBadgeDepleted: presenter.memoryPeeksRemaining == 0,
                  onPressed: presenter.canUseMemoryPeek
                      ? () {
                          HapticsManager.light(context);
                          presenter.triggerMemoryPeek();
                        }
                      : null,
                )
              else
                _DockActionItem(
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
              if (showUndo)
                _DockActionItem(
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
              if (showPause)
                _DockActionItem(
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
              _DockActionItem(
                icon: Icons.refresh_rounded,
                label: l10n.newGameTooltip,
                tooltip: l10n.newGameTooltip,
                activeColor: uiAccent,
                onPressed: presenter.isManuallyPaused
                    ? null
                    : () {
                        HapticsManager.medium(context);
                        _isFirstSessionWarmup = false;
                        presenter.play();
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Widget valueChild;

  const _TelemetryCell({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.valueChild,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: iconColor.withValues(alpha: 0.9)),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              const SizedBox(height: 1),
              valueChild,
            ],
          ),
        ),
      ],
    );
  }
}

class _BeginnerGuidePill extends StatelessWidget {
  final String text;
  final Color accentColor;

  const _BeginnerGuidePill({
    required this.text,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.30 : 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_rounded,
            size: 15,
            color: accentColor,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface.withValues(alpha: 0.86),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockActionItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color activeColor;
  final bool isLoading;
  final bool isActive;
  final String? badge;
  final bool isBadgeDepleted;

  const _DockActionItem({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    required this.activeColor,
    this.isLoading = false,
    this.isActive = false,
    this.badge,
    this.isBadgeDepleted = false,
  });

  @override
  State<_DockActionItem> createState() => _DockActionItemState();
}

class _DockActionItemState extends State<_DockActionItem> {
  bool _pressed = false;

  bool get _enabled => widget.isLoading || widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = _enabled;
    final fgColor = !enabled
        ? colorScheme.onSurface.withValues(alpha: 0.28)
        : (widget.isActive ? widget.activeColor : colorScheme.onSurface);
    final labelColor = !enabled
        ? colorScheme.onSurface.withValues(alpha: 0.28)
        : (widget.isActive
            ? widget.activeColor
            : colorScheme.onSurfaceVariant);

    Widget iconGraphic = Container(
      width: 38,
      height: 28,
      decoration: BoxDecoration(
        color: widget.isActive
            ? widget.activeColor.withValues(alpha: isDark ? 0.22 : 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: widget.isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                valueColor: AlwaysStoppedAnimation<Color>(widget.activeColor),
              ),
            )
          : Icon(widget.icon, size: 21, color: fgColor),
    );

    final badge = widget.badge;
    if (badge != null && !widget.isLoading) {
      final badgeBg =
          widget.isBadgeDepleted ? colorScheme.error : widget.activeColor;
      final badgeFg = widget.isBadgeDepleted
          ? colorScheme.onError
          : (ThemeData.estimateBrightnessForColor(badgeBg) == Brightness.light
              ? const Color(0xFF1C140F)
              : Colors.white);
      iconGraphic = Stack(
        clipBehavior: Clip.none,
        children: [
          iconGraphic,
          Positioned(
            top: -3,
            right: -3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 0.5),
              constraints: const BoxConstraints(minWidth: 16),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: colorScheme.surfaceContainer,
                  width: 1.5,
                ),
              ),
              child: Text(
                badge,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: badgeFg,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: widget.isLoading ? null : widget.onPressed,
          child: AnimatedScale(
            scale:
                _pressed && !AppMotion.disableAnimations(context) ? 0.90 : 1.0,
            duration: AppMotion.duration(context, 90),
            curve: Curves.easeOutCubic,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 68,
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    iconGraphic,
                    const SizedBox(height: 3),
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: labelColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardModePill extends StatelessWidget {
  final int gridSize;
  final GameMode mode;
  final int marathonRound;
  final bool isDaily;
  final Color accentColor;
  final bool prominent;
  final VoidCallback onTap;

  const _BoardModePill({
    required this.gridSize,
    required this.mode,
    required this.marathonRound,
    required this.isDaily,
    required this.accentColor,
    this.prominent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSpecialMode = isDaily || mode != GameMode.classic;
    final pillAccent = isDaily
        ? AppColors.accentGold
        : (mode != GameMode.classic
            ? ModePresentation.accent(mode, accentColor, isDark: isDark)
            : accentColor);

    final String labelText;
    if (isDaily) {
      labelText = '${l10n.dailyBadgeLabel} · ${l10n.gridSizeLabel('$gridSize')}';
    } else if (mode == GameMode.marathon) {
      labelText =
          '${ModePresentation.title(l10n, mode)} · ${l10n.marathonRoundBadge(marathonRound)}';
    } else if (mode != GameMode.classic) {
      labelText =
          '${ModePresentation.title(l10n, mode)} · ${l10n.gridSizeLabel('$gridSize')}';
    } else {
      labelText = l10n.gridSizeLabel('$gridSize');
    }

    return Material(
      color: pillAccent.withValues(alpha: isDark ? 0.18 : 0.13),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: prominent ? 12 : 10,
            vertical: prominent ? 6 : 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: pillAccent.withValues(alpha: isDark ? 0.45 : 0.34),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDaily) ...[
                Icon(Icons.local_fire_department_rounded,
                    size: prominent ? 15 : 13, color: pillAccent),
                const SizedBox(width: 5),
              ] else if (mode != GameMode.classic) ...[
                Icon(ModePresentation.icon(mode),
                    size: prominent ? 15 : 13, color: pillAccent),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  labelText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: prominent ? 13.5 : 12,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTypography.tabular,
                    color: isSpecialMode ? pillAccent : colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: prominent ? 18 : 16,
                color: isSpecialMode
                    ? pillAccent
                    : colorScheme.onSurfaceVariant,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: colorScheme.surfaceContainer.withValues(alpha: isDark ? 0.85 : 0.9),
          shape: CircleBorder(
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.65),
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

class _CompactSizeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CompactSizeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primary
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              fontFeatures: AppTypography.tabular,
              color: selected ? Colors.white : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayModeTile extends StatelessWidget {
  final GameMode mode;
  final bool isUnlocked;
  final bool isSelected;
  final int totalSolves;
  final int bestMarathonRound;
  final VoidCallback onTap;

  const _PlayModeTile({
    required this.mode,
    required this.isUnlocked,
    required this.isSelected,
    required this.totalSolves,
    required this.bestMarathonRound,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ModePresentation.accent(mode, colorScheme.primary);
    final req = GameModeRules.unlockSolvesRequired(mode);
    final remaining = max(0, req - totalSolves);

    if (!isUnlocked) {
      final frac = req <= 0 ? 0.0 : (totalSolves / req).clamp(0.0, 1.0);
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.lock_rounded,
                size: 19,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        ModePresentation.title(l10n, mode),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: colorScheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$totalSolves/$req',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTypography.tabular,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.modeUnlockProgressLabel(remaining),
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: frac,
                      minHeight: 4,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: isSelected
          ? accent.withValues(alpha: isDark ? 0.18 : 0.11)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              color: isSelected
                  ? accent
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
                      ? accent
                      : accent.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  ModePresentation.icon(mode),
                  size: 20,
                  color: isSelected ? Colors.white : accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          ModePresentation.title(l10n, mode),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        if (mode == GameMode.marathon &&
                            bestMarathonRound > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentGold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.marathonRoundBadge(bestMarathonRound),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accentGold,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                          ),
                        ],
                      ],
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
              if (isSelected)
                Icon(Icons.check_circle_rounded, color: accent)
              else
                Icon(
                  Icons.play_arrow_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
