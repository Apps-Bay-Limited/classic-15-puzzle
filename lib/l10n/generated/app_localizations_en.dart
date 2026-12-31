// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Classic 15 Puzzle';

  @override
  String get close => 'CLOSE';

  @override
  String tileLabel(String number) {
    return 'Tile $number';
  }

  @override
  String get emptyTileLabel => 'Empty tile';

  @override
  String get hallOfFameTitle => 'Hall of Fame';

  @override
  String gridSizeLabel(String size) {
    return '${size}x$size';
  }

  @override
  String gridSizeSemanticsLabel(String size) {
    return '${size}x$size grid';
  }

  @override
  String gridSizeSelectedSemanticsLabel(String size) {
    return '${size}x$size grid, selected';
  }

  @override
  String get noGamesYet => 'No games yet';

  @override
  String get solveToSeeRecords => 'Solve a puzzle to see your records here';

  @override
  String get bestTimeLabel => 'BEST TIME';

  @override
  String get minMovesLabel => 'MIN MOVES';

  @override
  String get noDataPlaceholder => '--';

  @override
  String get recentLogLabel => 'RECENT LOG';

  @override
  String recentLogTimestamp(
      String day, String month, String hour, String minute) {
    return '$day/$month $hour:$minute';
  }

  @override
  String movesCount(String steps) {
    return '$steps moves';
  }

  @override
  String get photoLoadFailedMessage =>
      'That saved photo couldn\'t be loaded. Switched back to Classic.';

  @override
  String get productNameRemoveAds => 'Remove Ads';

  @override
  String get productNameGeneric => 'That purchase';

  @override
  String get storeUnavailableMessage =>
      'The App Store is unavailable right now. Please try again later.';

  @override
  String productUnavailableMessage(String productName) {
    return '$productName is not available right now. Please try again later.';
  }

  @override
  String get purchasePendingMessage => 'Your purchase is pending approval.';

  @override
  String get purchaseCancelledMessage => 'Purchase cancelled.';

  @override
  String get purchaseFailedMessage => 'Purchase failed. Please try again.';

  @override
  String get removeAdsPurchaseSuccessMessage =>
      'Ads removed. Thank you for your support!';

  @override
  String get rewardedAdUnavailableMessage =>
      'Ad not available right now. Please try again shortly.';

  @override
  String get rewardedAdDismissedMessage =>
      'Watch the full ad to unlock themes and photo mode.';

  @override
  String get themesUnlockedMessage => 'Themes and photo mode unlocked. Enjoy!';

  @override
  String alreadyOwnedMessage(String productName) {
    return 'You already own $productName.';
  }

  @override
  String restoreSuccessMessage(String productName) {
    return '$productName restored.';
  }

  @override
  String get restoreEmptyMessage => 'No previous purchase found to restore.';

  @override
  String get restoreFailedMessage => 'Restore failed. Please try again.';

  @override
  String get gameAppBarTitle => 'Classic 15';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get timeLabel => 'TIME';

  @override
  String get movesLabel => 'MOVES';

  @override
  String get noRecordYetLabel => 'No record yet — finish to set one';

  @override
  String get dailyChallengeTitle => 'Daily Challenge';

  @override
  String get dailyChallengeDoneToday => 'Solved today ✓';

  @override
  String get dailyChallengeStartButton => 'START';

  @override
  String get dailyChallengeReplayButton => 'PLAY AGAIN';

  @override
  String dailyChallengeDescription(int size) {
    return 'Every player gets the same ${size}x$size board today. Starting it replaces your current game.';
  }

  @override
  String dailyStreakLabel(int streak, int best) {
    return 'Streak: $streak · Best: $best';
  }

  @override
  String personalBestLabel(String time) {
    return 'Best $time';
  }

  @override
  String aheadOfBestLabel(String time) {
    return '$time ahead of best';
  }

  @override
  String behindBestLabel(String time) {
    return '$time behind best';
  }

  @override
  String get hintTooltip => 'Hint';

  @override
  String get undoTooltip => 'Undo';

  @override
  String get outOfHintsTitle => 'Out of hints';

  @override
  String get watchAdButton => 'WATCH AD';

  @override
  String outOfHintsMessage(int count) {
    return 'You\'ve used all your hints for this puzzle. Watch a short ad to get $count more.';
  }

  @override
  String hintsRefilledMessage(int count) {
    return '$count hints added.';
  }

  @override
  String get pauseTooltip => 'Pause';

  @override
  String get resumeTooltip => 'Resume';

  @override
  String get pausedTapToResumeLabel => 'Paused — tap to resume';

  @override
  String get newGameTooltip => 'New game';

  @override
  String get settingsSubtitle => 'Customize your puzzle experience';

  @override
  String get gridSizeSectionHeader => 'GRID SIZE';

  @override
  String get darkModeLabel => 'Dark mode';

  @override
  String get speedRunModeLabel => 'Speed run mode';

  @override
  String get speedRunModeSubtitle => 'Faster animations, tap-only tiles';

  @override
  String get speedRunModeInfoTooltip => 'About Speed run mode';

  @override
  String get speedRunModeExplanation =>
      'In Speed Run Mode, tap any tile to slide it toward the empty space — you don\'t need to tap only tiles directly next to it. Animations are faster too, so you can solve puzzles as quickly as possible.';

  @override
  String get soundEffectsLabel => 'Sound effects';

  @override
  String get adsRemovedTitle => 'Ads removed';

  @override
  String get adsRemovedSubtitle => 'Thank you for supporting the app!';

  @override
  String get removeAdsTitle => 'Remove Ads';

  @override
  String get removeAdsSubtitle => 'Remove ads permanently from this app.';

  @override
  String get restorePurchasesTitle => 'Restore Purchases';

  @override
  String get unavailableLabel => 'Unavailable';

  @override
  String get privacyOptionsTitle => 'Privacy Options';

  @override
  String get themesSectionHeader => 'THEMES';

  @override
  String get unlockThemesTitle => 'Unlock Themes';

  @override
  String get unlockThemesSubtitle => 'Extra tile palettes + photo puzzle mode.';

  @override
  String get photoModeTitle => 'Photo Mode';

  @override
  String get photoModeSubtitle => 'Turn a photo into your puzzle.';

  @override
  String themeSwatchLabel(String themeName) {
    return '$themeName theme';
  }

  @override
  String themeSwatchLockedLabel(String themeName) {
    return '$themeName theme, locked';
  }

  @override
  String get themeNameClassic => 'Classic';

  @override
  String get themeNameMidnight => 'Midnight';

  @override
  String get themeNameSunset => 'Sunset';

  @override
  String get themeNameMint => 'Mint';

  @override
  String get tutorialStep1Title => 'Slide to solve';

  @override
  String get tutorialStep1Description =>
      'Tap a tile next to the empty space to slide it into place. Arrange every tile in order to win.';

  @override
  String get tutorialStep2Title => 'Stuck? Get a hint';

  @override
  String get tutorialStep2Description =>
      'Tap the hint button anytime to see the best next move.';

  @override
  String get tutorialStep3Title => 'Make it yours';

  @override
  String get tutorialStep3Description =>
      'Open Settings to change the grid size, tile themes, sound, and more.';

  @override
  String get skipButton => 'SKIP';

  @override
  String get nextButton => 'NEXT';

  @override
  String get getStartedButton => 'GET STARTED';

  @override
  String get shareButton => 'SHARE';

  @override
  String shareText(String size, String time, String steps) {
    return 'I solved the Classic 15 Puzzle ${size}x$size in $time with $steps moves!';
  }

  @override
  String get rankingsButton => 'RANKINGS';

  @override
  String get victoryTitle => 'Magnificent!';

  @override
  String victoryDescription(String size) {
    return 'You completed the ${size}x$size puzzle in record time.';
  }

  @override
  String get advertisementLabel => 'ADVERTISEMENT';

  @override
  String get hapticFeedbackLabel => 'Haptic feedback';

  @override
  String get hapticFeedbackSubtitle => 'Tactile taps on slides and tile locks';

  @override
  String get visualEffectsLabel => 'Visual effects';

  @override
  String get visualEffectsSubtitle =>
      'Sparkles, board impact, and celebrations';

  @override
  String get gameplaySectionHeader => 'GAMEPLAY & FEEL';

  @override
  String get accountSectionHeader => 'STORE & PRIVACY';

  @override
  String progressLockedLabel(int matched, int total) {
    return '$matched/$total in place';
  }

  @override
  String get playAgainButton => 'PLAY AGAIN';

  @override
  String get newRecordBadge => 'NEW RECORD';

  @override
  String get speedTpsLabel => 'SPEED';

  @override
  String tpsValue(String rate) {
    return '$rate/s';
  }

  @override
  String get gamesSolvedLabel => 'SOLVED';

  @override
  String get avgTimeLabel => 'AVG TIME';

  @override
  String get dailyBadgeLabel => 'DAILY';

  @override
  String get peekPhotoTooltip => 'Hold to peek photo';

  @override
  String get showNumbersTooltip => 'Toggle corner numbers';

  @override
  String get switchGridSizeTitle => 'Board Size';

  @override
  String get gridDifficulty3 => 'Quick · 8 tiles';

  @override
  String get gridDifficulty4 => 'Classic · 15 tiles';

  @override
  String get gridDifficulty5 => 'Master · 24 tiles';

  @override
  String calloutRowLocked(int number) {
    return 'ROW $number LOCKED';
  }

  @override
  String calloutColLocked(int number) {
    return 'COL $number LOCKED';
  }

  @override
  String calloutChain(int count) {
    return 'CHAIN ×$count';
  }

  @override
  String get calloutFinalStretch => 'FINAL STRETCH';

  @override
  String get appearanceLabel => 'Appearance';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get streakCurrentLabel => 'CURRENT STREAK';

  @override
  String get streakBestLabel => 'BEST STREAK';

  @override
  String streakDaysValue(int days) {
    return '${days}d';
  }

  @override
  String starsEfficiencyLabel(int stars) {
    return '$stars / 3 Stars';
  }

  @override
  String get playModesSectionHeader => 'PLAY MODES';

  @override
  String get modeClassicTitle => 'Classic';

  @override
  String get modeClassicSubtitle => 'Timeless sliding puzzle at your own pace';

  @override
  String get modeMoveLimitTitle => 'Move Limit';

  @override
  String get modeMoveLimitSubtitle => 'Solve before your move budget runs out';

  @override
  String get modeBlitzTitle => 'Time Blitz';

  @override
  String get modeBlitzSubtitle =>
      'Beat the clock — lock a row or column for +5s';

  @override
  String get modeMemoryTitle => 'Memory';

  @override
  String get modeMemorySubtitle => 'Memorize the board before numbers vanish';

  @override
  String get modeMarathonTitle => 'Marathon';

  @override
  String get modeMarathonSubtitle =>
      'Endless escalating boards on a shared clock';

  @override
  String modeUnlockProgressLabel(int remaining) {
    return 'Solve $remaining more to unlock';
  }

  @override
  String get modeUnlockedBannerTitle => 'NEW MODE UNLOCKED';

  @override
  String tryModeButton(String mode) {
    return 'TRY $mode';
  }

  @override
  String get movesLeftLabel => 'MOVES LEFT';

  @override
  String get timeLeftLabel => 'TIME LEFT';

  @override
  String blitzBonusCallout(int seconds) {
    return '+${seconds}s BONUS';
  }

  @override
  String marathonRoundCallout(int round) {
    return 'ROUND $round';
  }

  @override
  String marathonRoundBadge(int round) {
    return 'R$round';
  }

  @override
  String get memoryMemorizeCallout => 'MEMORIZE...';

  @override
  String get memoryPeekButton => 'Peek';

  @override
  String get outOfMovesTitle => 'Out of Moves';

  @override
  String outOfMovesDescription(int matched, int total) {
    return 'You ran out of moves with $matched/$total tiles in place.';
  }

  @override
  String get timeUpTitle => 'Time\'s Up!';

  @override
  String timeUpDescription(int matched, int total) {
    return 'The clock ran out with $matched/$total tiles in place.';
  }

  @override
  String get marathonOverTitle => 'Marathon Complete';

  @override
  String marathonOverDescription(int rounds, int steps) {
    return 'You cleared $rounds rounds in $steps total moves!';
  }

  @override
  String get marathonRoundsClearedLabel => 'ROUNDS';

  @override
  String get marathonBestRoundLabel => 'BEST RUN';

  @override
  String get tryAgainButton => 'TRY AGAIN';

  @override
  String get backToClassicButton => 'CLASSIC';

  @override
  String get recordsTabLabel => 'Records';

  @override
  String get masteryTabLabel => 'Challenges';

  @override
  String masteryProgressLabel(int solves) {
    return '$solves total solves';
  }

  @override
  String get rankApprentice => 'Apprentice';

  @override
  String get rankTactician => 'Tactician';

  @override
  String get rankSpeedster => 'Speedster';

  @override
  String get rankGrandmaster => 'Grandmaster';

  @override
  String get rankLegend => 'Puzzle Legend';

  @override
  String get challengeFirstWin => 'First Victory';

  @override
  String get challengeThreeStar => '3-Star Perfection';

  @override
  String get challengeNoHint => 'Unaided Solver (3×)';

  @override
  String get challengeMoveLimit => 'Clear Move Limit';

  @override
  String get challengeBlitz => 'Beat Time Blitz';

  @override
  String get challengeSpeed4x4 => 'Sub-30s Classic 4×4';

  @override
  String get challengeMemory => 'Conquer Memory Mode';

  @override
  String get challengeMarathon5 => 'Reach Marathon Round 5';

  @override
  String get challengeDaily3 => '3-Day Daily Streak';

  @override
  String get firstMoveGuide => 'Tap a tile next to the empty space to slide';
}
