import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
  ];

  /// The app's display name.
  ///
  /// In en, this message translates to:
  /// **'Classic 15 Puzzle'**
  String get appTitle;

  /// Button that closes a dialog.
  ///
  /// In en, this message translates to:
  /// **'CLOSE'**
  String get close;

  /// Accessibility label for a numbered puzzle tile.
  ///
  /// In en, this message translates to:
  /// **'Tile {number}'**
  String tileLabel(String number);

  /// No description provided for @emptyTileLabel.
  ///
  /// In en, this message translates to:
  /// **'Empty tile'**
  String get emptyTileLabel;

  /// Title of the Hall of Fame dialog, and the tooltip on the button that opens it.
  ///
  /// In en, this message translates to:
  /// **'Hall of Fame'**
  String get hallOfFameTitle;

  /// Compact grid-size label, e.g. 4x4.
  ///
  /// In en, this message translates to:
  /// **'{size}x{size}'**
  String gridSizeLabel(String size);

  /// Accessibility label for a grid-size selector tile.
  ///
  /// In en, this message translates to:
  /// **'{size}x{size} grid'**
  String gridSizeSemanticsLabel(String size);

  /// Accessibility label for the currently selected grid-size tile.
  ///
  /// In en, this message translates to:
  /// **'{size}x{size} grid, selected'**
  String gridSizeSelectedSemanticsLabel(String size);

  /// No description provided for @noGamesYet.
  ///
  /// In en, this message translates to:
  /// **'No games yet'**
  String get noGamesYet;

  /// No description provided for @solveToSeeRecords.
  ///
  /// In en, this message translates to:
  /// **'Solve a puzzle to see your records here'**
  String get solveToSeeRecords;

  /// No description provided for @bestTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'BEST TIME'**
  String get bestTimeLabel;

  /// No description provided for @minMovesLabel.
  ///
  /// In en, this message translates to:
  /// **'MIN MOVES'**
  String get minMovesLabel;

  /// No description provided for @noDataPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'--'**
  String get noDataPlaceholder;

  /// No description provided for @recentLogLabel.
  ///
  /// In en, this message translates to:
  /// **'RECENT LOG'**
  String get recentLogLabel;

  /// Compact date/time shown next to a recent result.
  ///
  /// In en, this message translates to:
  /// **'{day}/{month} {hour}:{minute}'**
  String recentLogTimestamp(
      String day, String month, String hour, String minute);

  /// Number of moves used to solve a puzzle.
  ///
  /// In en, this message translates to:
  /// **'{steps} moves'**
  String movesCount(String steps);

  /// No description provided for @photoLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'That saved photo couldn\'t be loaded. Switched back to Classic.'**
  String get photoLoadFailedMessage;

  /// No description provided for @productNameRemoveAds.
  ///
  /// In en, this message translates to:
  /// **'Remove Ads'**
  String get productNameRemoveAds;

  /// No description provided for @productNameGeneric.
  ///
  /// In en, this message translates to:
  /// **'That purchase'**
  String get productNameGeneric;

  /// No description provided for @storeUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'The App Store is unavailable right now. Please try again later.'**
  String get storeUnavailableMessage;

  /// No description provided for @productUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'{productName} is not available right now. Please try again later.'**
  String productUnavailableMessage(String productName);

  /// No description provided for @purchasePendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Your purchase is pending approval.'**
  String get purchasePendingMessage;

  /// No description provided for @purchaseCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled.'**
  String get purchaseCancelledMessage;

  /// No description provided for @purchaseFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. Please try again.'**
  String get purchaseFailedMessage;

  /// No description provided for @removeAdsPurchaseSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Ads removed. Thank you for your support!'**
  String get removeAdsPurchaseSuccessMessage;

  /// No description provided for @rewardedAdUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Ad not available right now. Please try again shortly.'**
  String get rewardedAdUnavailableMessage;

  /// No description provided for @rewardedAdDismissedMessage.
  ///
  /// In en, this message translates to:
  /// **'Watch the full ad to unlock themes and photo mode.'**
  String get rewardedAdDismissedMessage;

  /// No description provided for @themesUnlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Themes and photo mode unlocked. Enjoy!'**
  String get themesUnlockedMessage;

  /// No description provided for @alreadyOwnedMessage.
  ///
  /// In en, this message translates to:
  /// **'You already own {productName}.'**
  String alreadyOwnedMessage(String productName);

  /// No description provided for @restoreSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'{productName} restored.'**
  String restoreSuccessMessage(String productName);

  /// No description provided for @restoreEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No previous purchase found to restore.'**
  String get restoreEmptyMessage;

  /// No description provided for @restoreFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Restore failed. Please try again.'**
  String get restoreFailedMessage;

  /// No description provided for @gameAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Classic 15'**
  String get gameAppBarTitle;

  /// Title of the Settings sheet, and the tooltip on the button that opens it.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @timeLabel.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get timeLabel;

  /// No description provided for @movesLabel.
  ///
  /// In en, this message translates to:
  /// **'MOVES'**
  String get movesLabel;

  /// No description provided for @noRecordYetLabel.
  ///
  /// In en, this message translates to:
  /// **'No record yet — finish to set one'**
  String get noRecordYetLabel;

  /// No description provided for @dailyChallengeTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Challenge'**
  String get dailyChallengeTitle;

  /// No description provided for @dailyChallengeDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Solved today ✓'**
  String get dailyChallengeDoneToday;

  /// No description provided for @dailyChallengeStartButton.
  ///
  /// In en, this message translates to:
  /// **'START'**
  String get dailyChallengeStartButton;

  /// No description provided for @dailyChallengeReplayButton.
  ///
  /// In en, this message translates to:
  /// **'PLAY AGAIN'**
  String get dailyChallengeReplayButton;

  /// No description provided for @dailyChallengeDescription.
  ///
  /// In en, this message translates to:
  /// **'Every player gets the same {size}x{size} board today. Starting it replaces your current game.'**
  String dailyChallengeDescription(int size);

  /// No description provided for @dailyStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Streak: {streak} · Best: {best}'**
  String dailyStreakLabel(int streak, int best);

  /// Shows the personal best time to beat for this grid size.
  ///
  /// In en, this message translates to:
  /// **'Best {time}'**
  String personalBestLabel(String time);

  /// How much margin is left before the personal best is passed.
  ///
  /// In en, this message translates to:
  /// **'{time} ahead of best'**
  String aheadOfBestLabel(String time);

  /// How far past the personal best the current run is.
  ///
  /// In en, this message translates to:
  /// **'{time} behind best'**
  String behindBestLabel(String time);

  /// No description provided for @hintTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hintTooltip;

  /// No description provided for @undoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoTooltip;

  /// No description provided for @outOfHintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of hints'**
  String get outOfHintsTitle;

  /// No description provided for @watchAdButton.
  ///
  /// In en, this message translates to:
  /// **'WATCH AD'**
  String get watchAdButton;

  /// No description provided for @outOfHintsMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all your hints for this puzzle. Watch a short ad to get {count} more.'**
  String outOfHintsMessage(int count);

  /// No description provided for @hintsRefilledMessage.
  ///
  /// In en, this message translates to:
  /// **'{count} hints added.'**
  String hintsRefilledMessage(int count);

  /// No description provided for @pauseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseTooltip;

  /// No description provided for @resumeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeTooltip;

  /// No description provided for @pausedTapToResumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Paused — tap to resume'**
  String get pausedTapToResumeLabel;

  /// No description provided for @newGameTooltip.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGameTooltip;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize your puzzle experience'**
  String get settingsSubtitle;

  /// No description provided for @gridSizeSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'GRID SIZE'**
  String get gridSizeSectionHeader;

  /// No description provided for @darkModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkModeLabel;

  /// No description provided for @speedRunModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed run mode'**
  String get speedRunModeLabel;

  /// No description provided for @speedRunModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Faster animations, tap-only tiles'**
  String get speedRunModeSubtitle;

  /// No description provided for @speedRunModeInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'About Speed run mode'**
  String get speedRunModeInfoTooltip;

  /// No description provided for @speedRunModeExplanation.
  ///
  /// In en, this message translates to:
  /// **'In Speed Run Mode, tap any tile to slide it toward the empty space — you don\'t need to tap only tiles directly next to it. Animations are faster too, so you can solve puzzles as quickly as possible.'**
  String get speedRunModeExplanation;

  /// No description provided for @soundEffectsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get soundEffectsLabel;

  /// No description provided for @adsRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Ads removed'**
  String get adsRemovedTitle;

  /// No description provided for @adsRemovedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting the app!'**
  String get adsRemovedSubtitle;

  /// No description provided for @removeAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Ads'**
  String get removeAdsTitle;

  /// No description provided for @removeAdsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove ads permanently from this app.'**
  String get removeAdsSubtitle;

  /// No description provided for @restorePurchasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchasesTitle;

  /// No description provided for @unavailableLabel.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailableLabel;

  /// Settings row that reopens the ad-consent (UMP) privacy choices form. Only shown where a privacy-options entry point is required (e.g. EEA/UK).
  ///
  /// In en, this message translates to:
  /// **'Privacy Options'**
  String get privacyOptionsTitle;

  /// No description provided for @themesSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'THEMES'**
  String get themesSectionHeader;

  /// No description provided for @unlockThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Themes'**
  String get unlockThemesTitle;

  /// No description provided for @unlockThemesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Extra tile palettes + photo puzzle mode.'**
  String get unlockThemesSubtitle;

  /// No description provided for @photoModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Mode'**
  String get photoModeTitle;

  /// No description provided for @photoModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn a photo into your puzzle.'**
  String get photoModeSubtitle;

  /// No description provided for @themeSwatchLabel.
  ///
  /// In en, this message translates to:
  /// **'{themeName} theme'**
  String themeSwatchLabel(String themeName);

  /// No description provided for @themeSwatchLockedLabel.
  ///
  /// In en, this message translates to:
  /// **'{themeName} theme, locked'**
  String themeSwatchLockedLabel(String themeName);

  /// No description provided for @themeNameClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get themeNameClassic;

  /// No description provided for @themeNameMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get themeNameMidnight;

  /// No description provided for @themeNameSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get themeNameSunset;

  /// No description provided for @themeNameMint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get themeNameMint;

  /// No description provided for @tutorialStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Slide to solve'**
  String get tutorialStep1Title;

  /// No description provided for @tutorialStep1Description.
  ///
  /// In en, this message translates to:
  /// **'Tap a tile next to the empty space to slide it into place. Arrange every tile in order to win.'**
  String get tutorialStep1Description;

  /// No description provided for @tutorialStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Stuck? Get a hint'**
  String get tutorialStep2Title;

  /// No description provided for @tutorialStep2Description.
  ///
  /// In en, this message translates to:
  /// **'Tap the hint button anytime to see the best next move.'**
  String get tutorialStep2Description;

  /// No description provided for @tutorialStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get tutorialStep3Title;

  /// No description provided for @tutorialStep3Description.
  ///
  /// In en, this message translates to:
  /// **'Open Settings to change the grid size, tile themes, sound, and more.'**
  String get tutorialStep3Description;

  /// No description provided for @skipButton.
  ///
  /// In en, this message translates to:
  /// **'SKIP'**
  String get skipButton;

  /// No description provided for @nextButton.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get nextButton;

  /// No description provided for @getStartedButton.
  ///
  /// In en, this message translates to:
  /// **'GET STARTED'**
  String get getStartedButton;

  /// No description provided for @shareButton.
  ///
  /// In en, this message translates to:
  /// **'SHARE'**
  String get shareButton;

  /// Text shared to the OS share sheet after winning.
  ///
  /// In en, this message translates to:
  /// **'I solved the Classic 15 Puzzle {size}x{size} in {time} with {steps} moves!'**
  String shareText(String size, String time, String steps);

  /// No description provided for @rankingsButton.
  ///
  /// In en, this message translates to:
  /// **'RANKINGS'**
  String get rankingsButton;

  /// No description provided for @victoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Magnificent!'**
  String get victoryTitle;

  /// No description provided for @victoryDescription.
  ///
  /// In en, this message translates to:
  /// **'You completed the {size}x{size} puzzle in record time.'**
  String victoryDescription(String size);

  /// No description provided for @advertisementLabel.
  ///
  /// In en, this message translates to:
  /// **'ADVERTISEMENT'**
  String get advertisementLabel;

  /// No description provided for @hapticFeedbackLabel.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticFeedbackLabel;

  /// No description provided for @hapticFeedbackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tactile taps on slides and tile locks'**
  String get hapticFeedbackSubtitle;

  /// No description provided for @visualEffectsLabel.
  ///
  /// In en, this message translates to:
  /// **'Visual effects'**
  String get visualEffectsLabel;

  /// No description provided for @visualEffectsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sparkles, board impact, and celebrations'**
  String get visualEffectsSubtitle;

  /// No description provided for @gameplaySectionHeader.
  ///
  /// In en, this message translates to:
  /// **'GAMEPLAY & FEEL'**
  String get gameplaySectionHeader;

  /// No description provided for @accountSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'STORE & PRIVACY'**
  String get accountSectionHeader;

  /// No description provided for @progressLockedLabel.
  ///
  /// In en, this message translates to:
  /// **'{matched}/{total} in place'**
  String progressLockedLabel(int matched, int total);

  /// No description provided for @playAgainButton.
  ///
  /// In en, this message translates to:
  /// **'PLAY AGAIN'**
  String get playAgainButton;

  /// No description provided for @newRecordBadge.
  ///
  /// In en, this message translates to:
  /// **'NEW RECORD'**
  String get newRecordBadge;

  /// No description provided for @speedTpsLabel.
  ///
  /// In en, this message translates to:
  /// **'SPEED'**
  String get speedTpsLabel;

  /// No description provided for @tpsValue.
  ///
  /// In en, this message translates to:
  /// **'{rate}/s'**
  String tpsValue(String rate);

  /// No description provided for @gamesSolvedLabel.
  ///
  /// In en, this message translates to:
  /// **'SOLVED'**
  String get gamesSolvedLabel;

  /// No description provided for @avgTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'AVG TIME'**
  String get avgTimeLabel;

  /// No description provided for @dailyBadgeLabel.
  ///
  /// In en, this message translates to:
  /// **'DAILY'**
  String get dailyBadgeLabel;

  /// No description provided for @peekPhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hold to peek photo'**
  String get peekPhotoTooltip;

  /// No description provided for @showNumbersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle corner numbers'**
  String get showNumbersTooltip;

  /// No description provided for @switchGridSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Board Size'**
  String get switchGridSizeTitle;

  /// No description provided for @gridDifficulty3.
  ///
  /// In en, this message translates to:
  /// **'Quick · 8 tiles'**
  String get gridDifficulty3;

  /// No description provided for @gridDifficulty4.
  ///
  /// In en, this message translates to:
  /// **'Classic · 15 tiles'**
  String get gridDifficulty4;

  /// No description provided for @gridDifficulty5.
  ///
  /// In en, this message translates to:
  /// **'Master · 24 tiles'**
  String get gridDifficulty5;

  /// No description provided for @calloutRowLocked.
  ///
  /// In en, this message translates to:
  /// **'ROW {number} LOCKED'**
  String calloutRowLocked(int number);

  /// No description provided for @calloutColLocked.
  ///
  /// In en, this message translates to:
  /// **'COL {number} LOCKED'**
  String calloutColLocked(int number);

  /// No description provided for @calloutChain.
  ///
  /// In en, this message translates to:
  /// **'CHAIN ×{count}'**
  String calloutChain(int count);

  /// No description provided for @calloutFinalStretch.
  ///
  /// In en, this message translates to:
  /// **'FINAL STRETCH'**
  String get calloutFinalStretch;

  /// No description provided for @appearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceLabel;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @streakCurrentLabel.
  ///
  /// In en, this message translates to:
  /// **'CURRENT STREAK'**
  String get streakCurrentLabel;

  /// No description provided for @streakBestLabel.
  ///
  /// In en, this message translates to:
  /// **'BEST STREAK'**
  String get streakBestLabel;

  /// No description provided for @streakDaysValue.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String streakDaysValue(int days);

  /// No description provided for @starsEfficiencyLabel.
  ///
  /// In en, this message translates to:
  /// **'{stars} / 3 Stars'**
  String starsEfficiencyLabel(int stars);

  /// No description provided for @playModesSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'PLAY MODES'**
  String get playModesSectionHeader;

  /// No description provided for @modeClassicTitle.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get modeClassicTitle;

  /// No description provided for @modeClassicSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Timeless sliding puzzle at your own pace'**
  String get modeClassicSubtitle;

  /// No description provided for @modeMoveLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Move Limit'**
  String get modeMoveLimitTitle;

  /// No description provided for @modeMoveLimitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Solve before your move budget runs out'**
  String get modeMoveLimitSubtitle;

  /// No description provided for @modeBlitzTitle.
  ///
  /// In en, this message translates to:
  /// **'Time Blitz'**
  String get modeBlitzTitle;

  /// No description provided for @modeBlitzSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Beat the clock — lock a row or column for +5s'**
  String get modeBlitzSubtitle;

  /// No description provided for @modeMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get modeMemoryTitle;

  /// No description provided for @modeMemorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Memorize the board before numbers vanish'**
  String get modeMemorySubtitle;

  /// No description provided for @modeMarathonTitle.
  ///
  /// In en, this message translates to:
  /// **'Marathon'**
  String get modeMarathonTitle;

  /// No description provided for @modeMarathonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Endless escalating boards on a shared clock'**
  String get modeMarathonSubtitle;

  /// No description provided for @modeUnlockProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Solve {remaining} more to unlock'**
  String modeUnlockProgressLabel(int remaining);

  /// No description provided for @modeUnlockedBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'NEW MODE UNLOCKED'**
  String get modeUnlockedBannerTitle;

  /// No description provided for @tryModeButton.
  ///
  /// In en, this message translates to:
  /// **'TRY {mode}'**
  String tryModeButton(String mode);

  /// No description provided for @movesLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'MOVES LEFT'**
  String get movesLeftLabel;

  /// No description provided for @timeLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'TIME LEFT'**
  String get timeLeftLabel;

  /// No description provided for @blitzBonusCallout.
  ///
  /// In en, this message translates to:
  /// **'+{seconds}s BONUS'**
  String blitzBonusCallout(int seconds);

  /// No description provided for @marathonRoundCallout.
  ///
  /// In en, this message translates to:
  /// **'ROUND {round}'**
  String marathonRoundCallout(int round);

  /// No description provided for @marathonRoundBadge.
  ///
  /// In en, this message translates to:
  /// **'R{round}'**
  String marathonRoundBadge(int round);

  /// No description provided for @memoryMemorizeCallout.
  ///
  /// In en, this message translates to:
  /// **'MEMORIZE...'**
  String get memoryMemorizeCallout;

  /// No description provided for @memoryPeekButton.
  ///
  /// In en, this message translates to:
  /// **'Peek'**
  String get memoryPeekButton;

  /// No description provided for @outOfMovesTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of Moves'**
  String get outOfMovesTitle;

  /// No description provided for @outOfMovesDescription.
  ///
  /// In en, this message translates to:
  /// **'You ran out of moves with {matched}/{total} tiles in place.'**
  String outOfMovesDescription(int matched, int total);

  /// No description provided for @timeUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Time\'s Up!'**
  String get timeUpTitle;

  /// No description provided for @timeUpDescription.
  ///
  /// In en, this message translates to:
  /// **'The clock ran out with {matched}/{total} tiles in place.'**
  String timeUpDescription(int matched, int total);

  /// No description provided for @marathonOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Marathon Complete'**
  String get marathonOverTitle;

  /// No description provided for @marathonOverDescription.
  ///
  /// In en, this message translates to:
  /// **'You cleared {rounds} rounds in {steps} total moves!'**
  String marathonOverDescription(int rounds, int steps);

  /// No description provided for @marathonRoundsClearedLabel.
  ///
  /// In en, this message translates to:
  /// **'ROUNDS'**
  String get marathonRoundsClearedLabel;

  /// No description provided for @marathonBestRoundLabel.
  ///
  /// In en, this message translates to:
  /// **'BEST RUN'**
  String get marathonBestRoundLabel;

  /// No description provided for @tryAgainButton.
  ///
  /// In en, this message translates to:
  /// **'TRY AGAIN'**
  String get tryAgainButton;

  /// No description provided for @backToClassicButton.
  ///
  /// In en, this message translates to:
  /// **'CLASSIC'**
  String get backToClassicButton;

  /// No description provided for @recordsTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recordsTabLabel;

  /// No description provided for @masteryTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get masteryTabLabel;

  /// No description provided for @masteryProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{solves} total solves'**
  String masteryProgressLabel(int solves);

  /// No description provided for @rankApprentice.
  ///
  /// In en, this message translates to:
  /// **'Apprentice'**
  String get rankApprentice;

  /// No description provided for @rankTactician.
  ///
  /// In en, this message translates to:
  /// **'Tactician'**
  String get rankTactician;

  /// No description provided for @rankSpeedster.
  ///
  /// In en, this message translates to:
  /// **'Speedster'**
  String get rankSpeedster;

  /// No description provided for @rankGrandmaster.
  ///
  /// In en, this message translates to:
  /// **'Grandmaster'**
  String get rankGrandmaster;

  /// No description provided for @rankLegend.
  ///
  /// In en, this message translates to:
  /// **'Puzzle Legend'**
  String get rankLegend;

  /// No description provided for @challengeFirstWin.
  ///
  /// In en, this message translates to:
  /// **'First Victory'**
  String get challengeFirstWin;

  /// No description provided for @challengeThreeStar.
  ///
  /// In en, this message translates to:
  /// **'3-Star Perfection'**
  String get challengeThreeStar;

  /// No description provided for @challengeNoHint.
  ///
  /// In en, this message translates to:
  /// **'Unaided Solver (3×)'**
  String get challengeNoHint;

  /// No description provided for @challengeMoveLimit.
  ///
  /// In en, this message translates to:
  /// **'Clear Move Limit'**
  String get challengeMoveLimit;

  /// No description provided for @challengeBlitz.
  ///
  /// In en, this message translates to:
  /// **'Beat Time Blitz'**
  String get challengeBlitz;

  /// No description provided for @challengeSpeed4x4.
  ///
  /// In en, this message translates to:
  /// **'Sub-30s Classic 4×4'**
  String get challengeSpeed4x4;

  /// No description provided for @challengeMemory.
  ///
  /// In en, this message translates to:
  /// **'Conquer Memory Mode'**
  String get challengeMemory;

  /// No description provided for @challengeMarathon5.
  ///
  /// In en, this message translates to:
  /// **'Reach Marathon Round 5'**
  String get challengeMarathon5;

  /// No description provided for @challengeDaily3.
  ///
  /// In en, this message translates to:
  /// **'3-Day Daily Streak'**
  String get challengeDaily3;

  /// No description provided for @firstMoveGuide.
  ///
  /// In en, this message translates to:
  /// **'Tap a tile next to the empty space to slide'**
  String get firstMoveGuide;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
