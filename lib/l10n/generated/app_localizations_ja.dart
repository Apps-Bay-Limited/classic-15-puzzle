// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'クラシック15パズル';

  @override
  String get close => '閉じる';

  @override
  String tileLabel(String number) {
    return 'タイル $number';
  }

  @override
  String get emptyTileLabel => '空きマス';

  @override
  String get hallOfFameTitle => '殿堂';

  @override
  String gridSizeLabel(String size) {
    return '${size}x$size';
  }

  @override
  String gridSizeSemanticsLabel(String size) {
    return '${size}x$size グリッド';
  }

  @override
  String gridSizeSelectedSemanticsLabel(String size) {
    return '${size}x$size グリッド、選択中';
  }

  @override
  String get noGamesYet => 'まだ記録がありません';

  @override
  String get solveToSeeRecords => 'パズルを解くとここに記録が表示されます';

  @override
  String get bestTimeLabel => 'ベストタイム';

  @override
  String get minMovesLabel => '最少手数';

  @override
  String get noDataPlaceholder => '--';

  @override
  String get recentLogLabel => '最近の記録';

  @override
  String recentLogTimestamp(
      String day, String month, String hour, String minute) {
    return '$day/$month $hour:$minute';
  }

  @override
  String movesCount(String steps) {
    return '$steps 手';
  }

  @override
  String get photoLoadFailedMessage => '保存された写真を読み込めませんでした。クラシックテーマに戻しました。';

  @override
  String get productNameRemoveAds => '広告を削除';

  @override
  String get productNameGeneric => 'その購入';

  @override
  String get storeUnavailableMessage =>
      'App Storeは現在利用できません。しばらくしてからもう一度お試しください。';

  @override
  String productUnavailableMessage(String productName) {
    return '$productNameは現在ご利用いただけません。しばらくしてからもう一度お試しください。';
  }

  @override
  String get purchasePendingMessage => '購入は承認待ちです。';

  @override
  String get purchaseCancelledMessage => '購入がキャンセルされました。';

  @override
  String get purchaseFailedMessage => '購入に失敗しました。もう一度お試しください。';

  @override
  String get removeAdsPurchaseSuccessMessage => '広告が削除されました。ご支援ありがとうございます！';

  @override
  String get rewardedAdUnavailableMessage =>
      '広告は現在利用できません。しばらくしてからもう一度お試しください。';

  @override
  String get rewardedAdDismissedMessage => 'テーマと写真モードを解除するには、広告を最後まで視聴してください。';

  @override
  String get themesUnlockedMessage => 'テーマと写真モードのロックが解除されました。お楽しみください！';

  @override
  String alreadyOwnedMessage(String productName) {
    return '$productNameはすでに購入済みです。';
  }

  @override
  String restoreSuccessMessage(String productName) {
    return '$productNameを復元しました。';
  }

  @override
  String get restoreEmptyMessage => '復元できる購入履歴が見つかりませんでした。';

  @override
  String get restoreFailedMessage => '復元に失敗しました。もう一度お試しください。';

  @override
  String get gameAppBarTitle => 'クラシック15';

  @override
  String get settingsTitle => '設定';

  @override
  String get timeLabel => 'タイム';

  @override
  String get movesLabel => '手数';

  @override
  String get noRecordYetLabel => '記録なし——クリアして記録を作ろう';

  @override
  String get dailyChallengeTitle => 'デイリーチャレンジ';

  @override
  String get dailyChallengeDoneToday => '本日クリア済み ✓';

  @override
  String get dailyChallengeStartButton => 'スタート';

  @override
  String get dailyChallengeReplayButton => 'もう一度プレイ';

  @override
  String dailyChallengeDescription(int size) {
    return '今日はすべてのプレイヤーが同じ${size}x$sizeの盤面に挑戦します。開始すると現在のゲームは置き換えられます。';
  }

  @override
  String dailyStreakLabel(int streak, int best) {
    return '連続：$streak日 · 最高：$best日';
  }

  @override
  String personalBestLabel(String time) {
    return '自己ベスト $time';
  }

  @override
  String aheadOfBestLabel(String time) {
    return '自己ベストより$time速い';
  }

  @override
  String behindBestLabel(String time) {
    return '自己ベストより$time遅い';
  }

  @override
  String get hintTooltip => 'ヒント';

  @override
  String get undoTooltip => '元に戻す';

  @override
  String get outOfHintsTitle => 'ヒントがありません';

  @override
  String get watchAdButton => '広告を見る';

  @override
  String outOfHintsMessage(int count) {
    return 'このパズルのヒントをすべて使いました。短い広告を見ると、あと$count回もらえます。';
  }

  @override
  String hintsRefilledMessage(int count) {
    return 'ヒントを$count回追加しました。';
  }

  @override
  String get pauseTooltip => '一時停止';

  @override
  String get resumeTooltip => '再開';

  @override
  String get pausedTapToResumeLabel => '一時停止中 — タップして再開';

  @override
  String get newGameTooltip => '新しいゲーム';

  @override
  String get settingsSubtitle => 'パズル体験をカスタマイズ';

  @override
  String get gridSizeSectionHeader => 'グリッドサイズ';

  @override
  String get darkModeLabel => 'ダークモード';

  @override
  String get speedRunModeLabel => 'スピードランモード';

  @override
  String get speedRunModeSubtitle => 'アニメーションが速くなり、タップのみで操作します';

  @override
  String get speedRunModeInfoTooltip => 'スピードランモードについて';

  @override
  String get speedRunModeExplanation =>
      'スピードランモードでは、どのタイルをタップしても空きマスの方向へスライドします。空きマスに隣接するタイルだけをタップする必要はありません。アニメーションも高速化されるので、できるだけ早くパズルを解くことができます。';

  @override
  String get soundEffectsLabel => '効果音';

  @override
  String get adsRemovedTitle => '広告が削除されました';

  @override
  String get adsRemovedSubtitle => 'アプリを応援していただきありがとうございます！';

  @override
  String get removeAdsTitle => '広告を削除';

  @override
  String get removeAdsSubtitle => 'このアプリから広告を完全に削除します。';

  @override
  String get restorePurchasesTitle => '購入を復元';

  @override
  String get unavailableLabel => '利用不可';

  @override
  String get privacyOptionsTitle => 'プライバシー設定';

  @override
  String get themesSectionHeader => 'テーマ';

  @override
  String get unlockThemesTitle => 'テーマのロックを解除';

  @override
  String get unlockThemesSubtitle => '追加のタイルテーマ＋写真パズルモード。';

  @override
  String get photoModeTitle => '写真モード';

  @override
  String get photoModeSubtitle => '写真をパズルにしましょう。';

  @override
  String themeSwatchLabel(String themeName) {
    return '$themeNameテーマ';
  }

  @override
  String themeSwatchLockedLabel(String themeName) {
    return '$themeNameテーマ（ロック中）';
  }

  @override
  String get themeNameClassic => 'クラシック';

  @override
  String get themeNameMidnight => 'ミッドナイト';

  @override
  String get themeNameSunset => 'サンセット';

  @override
  String get themeNameMint => 'ミント';

  @override
  String get tutorialStep1Title => 'スライドして解こう';

  @override
  String get tutorialStep1Description =>
      '空きマスの隣にあるタイルをタップしてスライドさせます。すべてのタイルを順番に並べればクリアです。';

  @override
  String get tutorialStep2Title => '行き詰まったらヒントを';

  @override
  String get tutorialStep2Description => 'ヒントボタンをタップすると、いつでも次の最適な一手を確認できます。';

  @override
  String get tutorialStep3Title => '自分好みにカスタマイズ';

  @override
  String get tutorialStep3Description => '設定を開いて、グリッドサイズ、テーマ、サウンドなどを変更できます。';

  @override
  String get skipButton => 'スキップ';

  @override
  String get nextButton => '次へ';

  @override
  String get getStartedButton => 'はじめる';

  @override
  String get shareButton => 'シェア';

  @override
  String shareText(String size, String time, String steps) {
    return 'クラシック15パズル ${size}x$size を$time、$steps手でクリアしました！';
  }

  @override
  String get rankingsButton => 'ランキング';

  @override
  String get victoryTitle => '見事です！';

  @override
  String victoryDescription(String size) {
    return '${size}x$sizeのパズルを記録的な速さでクリアしました。';
  }

  @override
  String get advertisementLabel => '広告';

  @override
  String get hapticFeedbackLabel => '触覚フィードバック';

  @override
  String get hapticFeedbackSubtitle => 'スライドや揃った時の繊細な振動';

  @override
  String get visualEffectsLabel => 'ビジュアルエフェクト';

  @override
  String get visualEffectsSubtitle => '光彩・振動・クリア演出';

  @override
  String get gameplaySectionHeader => 'ゲームプレイ＆操作感';

  @override
  String get accountSectionHeader => 'ストアとプライバシー';

  @override
  String progressLockedLabel(int matched, int total) {
    return '$matched/$total 揃い';
  }

  @override
  String get playAgainButton => 'もう一度遊ぶ';

  @override
  String get newRecordBadge => '新記録';

  @override
  String get speedTpsLabel => 'スピード';

  @override
  String tpsValue(String rate) {
    return '$rate/秒';
  }

  @override
  String get gamesSolvedLabel => 'クリア数';

  @override
  String get avgTimeLabel => '平均タイム';

  @override
  String get dailyBadgeLabel => 'デイリー';

  @override
  String get peekPhotoTooltip => '長押しで元画像を見る';

  @override
  String get showNumbersTooltip => '数字ラベルを切替';

  @override
  String get switchGridSizeTitle => '盤面サイズ';

  @override
  String get gridDifficulty3 => 'クイック · 8タイル';

  @override
  String get gridDifficulty4 => 'クラシック · 15タイル';

  @override
  String get gridDifficulty5 => 'マスター · 24タイル';

  @override
  String calloutRowLocked(int number) {
    return '第$number行クリア';
  }

  @override
  String calloutColLocked(int number) {
    return '第$number列クリア';
  }

  @override
  String calloutChain(int count) {
    return 'コンボ ×$count';
  }

  @override
  String get calloutFinalStretch => 'ラストスパート';

  @override
  String get appearanceLabel => '外観モード';

  @override
  String get themeModeSystem => 'システム';

  @override
  String get themeModeLight => 'ライト';

  @override
  String get themeModeDark => 'ダーク';

  @override
  String get streakCurrentLabel => '現在の連続';

  @override
  String get streakBestLabel => '最高連続';

  @override
  String streakDaysValue(int days) {
    return '$days日';
  }

  @override
  String starsEfficiencyLabel(int stars) {
    return '$stars / 3 つ星';
  }

  @override
  String get playModesSectionHeader => 'ゲームモード';

  @override
  String get modeClassicTitle => 'クラシック';

  @override
  String get modeClassicSubtitle => 'マイペースで楽しむ王道スライドパズル';

  @override
  String get modeMoveLimitTitle => '手数制限';

  @override
  String get modeMoveLimitSubtitle => '残り手数がゼロになる前にクリア';

  @override
  String get modeBlitzTitle => 'タイムブリッツ';

  @override
  String get modeBlitzSubtitle => '制限時間勝負——行や列が揃うと +5秒';

  @override
  String get modeMemoryTitle => 'メモリー';

  @override
  String get modeMemorySubtitle => '数字が消える前に配置を記憶しよう';

  @override
  String get modeMarathonTitle => 'マラソン';

  @override
  String get modeMarathonSubtitle => '共通タイマーで難度が上がる連続クリア';

  @override
  String modeUnlockProgressLabel(int remaining) {
    return 'あと$remaining回クリアで解放';
  }

  @override
  String get modeUnlockedBannerTitle => '新モード解放！';

  @override
  String tryModeButton(String mode) {
    return '$modeを遊ぶ';
  }

  @override
  String get movesLeftLabel => '残り手数';

  @override
  String get timeLeftLabel => '残り時間';

  @override
  String blitzBonusCallout(int seconds) {
    return '+$seconds秒 ボーナス';
  }

  @override
  String marathonRoundCallout(int round) {
    return 'ラウンド $round';
  }

  @override
  String marathonRoundBadge(int round) {
    return 'R$round';
  }

  @override
  String get memoryMemorizeCallout => '配置を記憶中…';

  @override
  String get memoryPeekButton => 'チラ見';

  @override
  String get outOfMovesTitle => '手数切れ';

  @override
  String outOfMovesDescription(int matched, int total) {
    return '手数がなくなりました（$matched/$total 揃い）。';
  }

  @override
  String get timeUpTitle => 'タイムアップ！';

  @override
  String timeUpDescription(int matched, int total) {
    return '時間切れです（$matched/$total 揃い）。';
  }

  @override
  String get marathonOverTitle => 'マラソン終了';

  @override
  String marathonOverDescription(int rounds, int steps) {
    return '合計$steps手で$roundsラウンドをクリア！';
  }

  @override
  String get marathonRoundsClearedLabel => 'クリア数';

  @override
  String get marathonBestRoundLabel => 'ベスト記録';

  @override
  String get tryAgainButton => 'もう一度挑戦';

  @override
  String get backToClassicButton => 'クラシック';

  @override
  String get recordsTabLabel => '記録';

  @override
  String get masteryTabLabel => 'チャレンジ';

  @override
  String masteryProgressLabel(int solves) {
    return '通算 $solves クリア';
  }

  @override
  String get rankApprentice => '見習い';

  @override
  String get rankTactician => '戦術家';

  @override
  String get rankSpeedster => 'スピードスター';

  @override
  String get rankGrandmaster => 'グランドマスター';

  @override
  String get rankLegend => 'パズルレジェンド';

  @override
  String get challengeFirstWin => '初クリア';

  @override
  String get challengeThreeStar => '3つ星パーフェクト';

  @override
  String get challengeNoHint => 'ヒントなしで3回クリア';

  @override
  String get challengeMoveLimit => '手数制限をクリア';

  @override
  String get challengeBlitz => 'タイムブリッツをクリア';

  @override
  String get challengeSpeed4x4 => '4×4を30秒未満でクリア';

  @override
  String get challengeMemory => 'メモリーモードをクリア';

  @override
  String get challengeMarathon5 => 'マラソン第5ラウンド到達';

  @override
  String get challengeDaily3 => 'デイリー3日連続クリア';

  @override
  String get firstMoveGuide => '空きマスの隣のタイルをタップしてスライド';
}
